# suppression rejects invalid grouping variables

    Code
      optimize_suppression(groups, c(region = 0))
    Condition
      Error in `optimize_suppression()`:
      ! `weights` must be a named vector of positive costs.

---

    Code
      optimize_suppression(groups, c(program = 1))
    Condition
      Error in `optimize_suppression()`:
      ! `groups` must have uniquely named columns for the variables in `weights`, and `n` is reserved for counts.

---

    Code
      optimize_suppression(groups, c(region = 1))
    Condition
      Error in `optimize_suppression()`:
      ! Columns named in `weights` must be atomic vectors that support missing values.

# suppression rejects invalid grouped counts

    Code
      optimize_suppression(groups, weights, count_col = "missing")
    Condition
      Error in `optimize_suppression()`:
      ! `count_col` must name a column outside the grouping variables.

---

    Code
      optimize_suppression(transform(groups, n = 10.5), weights)
    Condition
      Error in `optimize_suppression()`:
      ! `n` must contain positive whole numbers.

---

    Code
      optimize_suppression(rbind(groups, groups), weights)
    Condition
      Error in `optimize_suppression()`:
      ! `groups` must have one row per combination of the variables in `weights` when a count column is supplied.

# suppression rejects an unattainable minimum group size

    Code
      optimize_suppression(groups, c(region = 1))
    Condition
      Error in `optimize_suppression()`:
      ! `groups` must contain at least 10 individuals.

