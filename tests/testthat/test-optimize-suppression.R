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
  expect_identical(result$recode[names(groups)], groups)
  expect_identical(result$recode$region_release, groups$region)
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
