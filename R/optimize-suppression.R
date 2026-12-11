#' Minimize suppression to meet a minimum group size
#'
#' Replace selected values with `NA` so that every released combination has at
#' least `k` individuals. Each original group is recoded as a unit.
#'
#' @param groups A data frame with one row per individual or one row per
#'   original combination of the variables named in `weights`. Include all
#'   observed combinations, including groups that already meet the minimum
#'   size. Grouping columns must be atomic vectors that support missing values.
#' @param weights A named numeric vector of positive suppression costs, one
#'   for each variable used to define groups. Use equal weights to minimize
#'   the number of values suppressed, or larger weights for variables you want
#'   to prioritize retaining.
#' @param k A positive whole number giving the minimum released group size.
#' @param count_col The name of the count column for grouped input. Counts
#'   must be positive whole numbers. By default, a column named `n` is used
#'   if present. Set `count_col = NULL` to treat each row as one individual
#'   when the input has an unrelated column named `n`.
#'
#' @details
#' The solver considers up to `2^p` possible suppression patterns per original
#' group, where `p` is the number of variables in `weights`. It uses integer
#' programming to find a minimum-cost assignment of original groups to
#' released combinations. Suppressing a known value costs the variable's
#' weight times the number of individuals in the original group. Existing
#' missing values incur no additional cost. Multiple assignments can have
#' the same minimum cost.
#'
#' @return A list with three components:
#'   - `recode`: A data frame in the original row order. For individual input,
#'     the variables named in `weights` contain the released values. For grouped
#'     input, the original columns are kept and a `_release` column is added
#'     for each variable in `weights`.
#'   - `released_groups`: A data frame with one row per released combination
#'     and its count in `n`.
#'   - `loss`: The total weighted cost of the suppressed values.
#' @export
#'
#' @examples
#' groups <- data.frame(
#'   region = c("North", "North", "South"),
#'   program = c("A", "B", "A"),
#'   n = c(4, 6, 20)
#' )
#' result <- optimize_suppression(groups, c(region = 1, program = 1))
#' result$released_groups
#'
#' individuals <- groups[
#'   rep(seq_len(nrow(groups)), groups$n),
#'   c("region", "program")
#' ]
#' individuals$id <- seq_len(nrow(individuals))
#' result <- optimize_suppression(individuals, c(region = 1, program = 1))
#' head(result$recode)
optimize_suppression <- function(
  groups,
  weights,
  k = 10L,
  count_col = if ("n" %in% names(groups)) "n" else NULL
) {
  check_data_frame(groups)
  check_number_whole(k, min = 1)
  check_string(count_col, allow_null = TRUE)

  fields <- names(weights)
  if (
    !is.numeric(weights) ||
      !is.null(dim(weights)) ||
      length(weights) == 0L ||
      !is_named(weights) ||
      anyDuplicated(fields) ||
      any(!is.finite(weights) | weights <= 0)
  ) {
    cli::cli_abort("{.arg weights} must be a named vector of positive costs.")
  }
  if (
    anyDuplicated(names(groups)) ||
      "n" %in% fields ||
      !all(fields %in% names(groups))
  ) {
    cli::cli_abort(
      "{.arg groups} must have uniquely named columns for the variables in
      {.arg weights}, and {.var n} is reserved for counts."
    )
  }
  groups <- as.data.frame(groups)
  demographics <- groups[fields]
  valid_columns <- vapply(
    demographics,
    \(x) is.atomic(x) && !is.raw(x) && is.null(dim(x)),
    logical(1)
  )
  if (!all(valid_columns)) {
    cli::cli_abort(
      "Columns named in {.arg weights} must be atomic vectors that support
      missing values."
    )
  }
  if (is.null(count_col)) {
    row_groups <- dplyr::group_indices(
      dplyr::group_by(demographics, dplyr::across(dplyr::all_of(fields)))
    )
    first <- !duplicated(row_groups)
    counts <- as.double(tabulate(row_groups))[row_groups[first]]
    row_groups <- match(row_groups, row_groups[first])
    demographics <- demographics[first, , drop = FALSE]
  } else {
    if (!count_col %in% names(groups) || count_col %in% fields) {
      cli::cli_abort(
        "{.arg count_col} must name a column outside the grouping variables."
      )
    }
    counts <- groups[[count_col]]
    if (
      !is.numeric(counts) ||
        !is.null(dim(counts)) ||
        any(!is.finite(counts) | counts < 1 | counts != floor(counts))
    ) {
      cli::cli_abort("{.var {count_col}} must contain positive whole numbers.")
    }
    counts <- as.double(counts)
    if (anyDuplicated(demographics)) {
      cli::cli_abort(
        "{.arg groups} must have one row per combination of the variables in
        {.arg weights} when a count column is supplied."
      )
    }
    release_fields <- paste0(fields, "_release")
    if (any(release_fields %in% names(groups))) {
      cli::cli_abort(
        "Columns in {.arg groups} must leave the generated release names available."
      )
    }
  }
  if (sum(counts) < k) {
    cli::cli_abort("{.arg groups} must contain at least {k} individuals.")
  }

  masks <- as.matrix(expand.grid(rep(list(c(FALSE, TRUE)), length(fields))))
  patterns <- dplyr::bind_rows(lapply(seq_len(nrow(masks)), function(i) {
    pattern <- demographics
    for (field in fields[masks[i, ]]) {
      pattern[[field]][] <- NA
    }
    pattern
  }))
  target <- dplyr::group_indices(
    dplyr::group_by(patterns, dplyr::across(dplyr::all_of(fields)))
  )
  n_sources <- nrow(demographics)
  source <- rep(seq_len(n_sources), times = nrow(masks))
  known <- !is.na(demographics)
  loss <- as.vector(known %*% (weights * t(masks))) * counts

  # Existing missing values can make multiple masks produce the same pattern.
  unique_assignment <- !duplicated(data.frame(source, target))
  capacity <- rowsum(
    counts[source[unique_assignment]],
    target[unique_assignment]
  )
  candidates <- which(unique_assignment & capacity[target, 1] >= k)
  target_ids <- unique(target[candidates])
  target_index <- match(target[candidates], target_ids)

  # Each original group is assigned once. An assignment requires an open
  # target, and each open target must receive at least k individuals.
  n_targets <- length(target_ids)
  n_assignments <- length(candidates)
  assignment_cols <- seq_len(n_assignments)
  open_cols <- n_assignments + seq_len(n_targets)
  minimum_rows <- n_sources + seq_len(n_targets)
  link_rows <- n_sources + n_targets + assignment_cols
  constraints <- rbind(
    cbind(source[candidates], assignment_cols, 1),
    cbind(
      minimum_rows[target_index],
      assignment_cols,
      pmin(counts[source[candidates]], k)
    ),
    cbind(minimum_rows, open_cols, -k),
    cbind(link_rows, assignment_cols, 1),
    cbind(link_rows, open_cols[target_index], -1)
  )
  fit <- lpSolve::lp(
    direction = "min",
    objective.in = c(loss[candidates], rep(0, n_targets)),
    dense.const = constraints,
    const.dir = rep(c("=", ">=", "<="), c(n_sources, n_targets, n_assignments)),
    const.rhs = c(rep(1, n_sources), rep(0, n_targets + n_assignments)),
    all.bin = TRUE
  )
  if (fit$status != 0L) {
    cli::cli_abort("The solver did not find an optimum (status {fit$status}).")
  }

  chosen <- candidates[fit$solution[assignment_cols] > 0.5]
  chosen <- chosen[order(source[chosen])]
  released_groups <- patterns[
    chosen[!duplicated(target[chosen])],
    ,
    drop = FALSE
  ]
  released_groups$n <- as.vector(rowsum(
    counts[source[chosen]],
    target[chosen],
    reorder = FALSE
  ))
  if (
    !identical(source[chosen], seq_len(n_sources)) ||
      any(released_groups$n < k)
  ) {
    cli::cli_abort("The solver returned an invalid assignment.")
  }

  if (is.null(count_col)) {
    groups[fields] <- patterns[chosen[row_groups], , drop = FALSE]
  } else {
    groups[release_fields] <- patterns[chosen, , drop = FALSE]
  }
  rownames(released_groups) <- NULL
  list(
    recode = groups,
    released_groups = released_groups,
    loss = sum(loss[chosen])
  )
}
