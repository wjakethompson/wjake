test_that("suppression can combine a small group with an eligible larger group", {
  groups <- data.frame(
    region = c("North", "North", "South"),
    program = factor(c("A", "B", "A")),
    n = c(2L, 10L, 30L)
  )
  result <- optimize_suppression(groups, c(region = 1, program = 1))

  expect_equal(result$loss, 12)
  expect_equal(
    result$released_groups,
    data.frame(
      region = c("North", "South"),
      program = factor(c(NA, "A"), levels = c("A", "B")),
      n = c(12, 30)
    )
  )
  expect_identical(
    result$recode,
    transform(groups, program = factor(c(NA, NA, "A"), levels = c("A", "B")))
  )
})

test_that("weights resolve competing merges", {
  groups <- data.frame(
    region = c("North", "North", "South", "South"),
    program = c("A", "B", "A", "B"),
    n = c(8, 3, 3, 8)
  )
  keep_region <- optimize_suppression(groups, c(region = 2, program = 1))
  keep_program <- optimize_suppression(groups, c(region = 1, program = 2))

  expect_equal(keep_region$released_groups$region, c("North", "South"))
  expect_equal(keep_program$released_groups$program, c("A", "B"))
  expect_equal(keep_region$released_groups$n, c(11, 11))
  expect_equal(keep_program$released_groups$n, c(11, 11))
  expect_equal(keep_region$loss, 22)
  expect_equal(keep_program$loss, 22)
})

test_that("existing missing values can share a release pattern at zero cost", {
  groups <- data.frame(region = c("North", NA), n = c(2, 3))
  result <- optimize_suppression(groups, c(region = 1), k = 5)

  expect_equal(result$loss, 2)
  expect_equal(
    result$released_groups,
    data.frame(region = NA_character_, n = 5)
  )
})

test_that("individuals retain their rows and receive the recoded group values", {
  individuals <- data.frame(
    id = c("a", "b", "c", "d", "e", "f"),
    region = c("North", "South", "North", "South", "South", "North"),
    program = factor(c("A", NA, "B", NA, NA, "B")),
    score = c(3, 1, 4, 1, 5, 9)
  )
  weights <- c(region = 1, program = 1)
  result <- optimize_suppression(individuals, weights, k = 3)
  grouped <- dplyr::count(individuals, region, program)
  grouped_result <- optimize_suppression(grouped, weights, k = 3)

  expect_identical(names(result$recode), names(individuals))
  expect_identical(
    result$recode[c("id", "region", "score")],
    individuals[c("id", "region", "score")]
  )
  expect_identical(
    result$recode$program,
    factor(rep(NA, 6), levels = c("A", "B"))
  )
  expect_identical(result$released_groups, grouped_result$released_groups)
  expect_equal(result$loss, grouped_result$loss)
  expect_identical(
    dplyr::count(result$recode, region, program),
    dplyr::count(grouped_result$recode, region, program, wt = n)
  )
})

test_that("count_col distinguishes custom counts from unrelated n columns", {
  groups <- data.frame(region = c("North", "South"), frequency = c(1, 3))
  counted <- optimize_suppression(
    groups,
    c(region = 1),
    count_col = "frequency",
    k = 4
  )
  expect_equal(counted$released_groups$n, 4)
  expect_equal(counted$loss, 4)

  individuals <- data.frame(region = c("North", "South"), n = c(20, 40))
  result <- optimize_suppression(
    individuals,
    c(region = 1),
    count_col = NULL,
    k = 2
  )
  expect_equal(result$released_groups$n, 2)
  expect_identical(result$recode$n, individuals$n)
})

test_that("suppression rejects invalid grouping variables", {
  groups <- data.frame(region = "North", n = 10)

  expect_snapshot(optimize_suppression(groups, c(region = 0)), error = TRUE)
  expect_snapshot(optimize_suppression(groups, c(program = 1)), error = TRUE)

  groups$region <- list("North")
  expect_snapshot(optimize_suppression(groups, c(region = 1)), error = TRUE)
})

test_that("suppression rejects invalid grouped counts", {
  groups <- data.frame(region = "North", n = 10)
  weights <- c(region = 1)

  expect_snapshot(
    optimize_suppression(groups, weights, count_col = "missing"),
    error = TRUE
  )
  expect_snapshot(
    optimize_suppression(transform(groups, n = 10.5), weights),
    error = TRUE
  )
  expect_snapshot(
    optimize_suppression(rbind(groups, groups), weights),
    error = TRUE
  )
})

test_that("suppression rejects an unattainable minimum group size", {
  groups <- data.frame(region = c("North", "South"), n = c(3, 6))

  expect_snapshot(optimize_suppression(groups, c(region = 1)), error = TRUE)
})
