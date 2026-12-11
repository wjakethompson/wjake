# Minimize suppression to meet a minimum group size

Replace selected values with `NA` so that every released combination has
at least `k` individuals. Each original group is recoded as a unit.

## Usage

``` r
optimize_suppression(
  groups,
  weights,
  k = 10L,
  count_col = if ("n" %in% names(groups)) "n" else NULL
)
```

## Arguments

- groups:

  A data frame with one row per individual or one row per original
  combination of the variables named in `weights`. Include all observed
  combinations, including groups that already meet the minimum size.
  Grouping columns must be atomic vectors that support missing values.

- weights:

  A named numeric vector of positive suppression costs, one for each
  variable used to define groups. Use equal weights to minimize the
  number of values suppressed, or larger weights for variables you want
  to prioritize retaining.

- k:

  A positive whole number giving the minimum released group size.

- count_col:

  The name of the count column for grouped input. Counts must be
  positive whole numbers. By default, a column named `n` is used if
  present. Set `count_col = NULL` to treat each row as one individual
  when the input has an unrelated column named `n`.

## Value

A list with three components:

- `recode`: A data frame with the original rows and columns, with the
  variables named in `weights` replaced by their released values. For
  grouped input, multiple rows can share the same released combination.

- `released_groups`: A data frame with one row per released combination
  and its count in `n`.

- `loss`: The total weighted cost of the suppressed values.

## Details

The solver considers up to `2^p` possible suppression patterns per
original group, where `p` is the number of variables in `weights`. It
uses integer programming to find a minimum-cost assignment of original
groups to released combinations. Suppressing a known value costs the
variable's weight times the number of individuals in the original group.
Existing missing values incur no additional cost. Multiple assignments
can have the same minimum cost.

## Examples

``` r
groups <- data.frame(
  region = c("North", "North", "South"),
  program = c("A", "B", "A"),
  n = c(4, 6, 20)
)
result <- optimize_suppression(groups, c(region = 1, program = 1))
result$recode
#>   region program  n
#> 1  North    <NA>  4
#> 2  North    <NA>  6
#> 3  South       A 20
result$released_groups
#>   region program  n
#> 1  North    <NA> 10
#> 2  South       A 20

individuals <- groups[
  rep(seq_len(nrow(groups)), groups$n),
  c("region", "program")
]
individuals$id <- seq_len(nrow(individuals))
result <- optimize_suppression(individuals, c(region = 1, program = 1))
head(result$recode)
#>     region program id
#> 1    North    <NA>  1
#> 1.1  North    <NA>  2
#> 1.2  North    <NA>  3
#> 1.3  North    <NA>  4
#> 2    North    <NA>  5
#> 2.1  North    <NA>  6
```
