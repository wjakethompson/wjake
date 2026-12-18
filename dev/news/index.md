# Changelog

## wjake (development version)

- Fixed CRAN check failures: tests that need the suggested `taylor`
  package are now skipped when it is not installed, and the
  [`scale_palette()`](https://wjake.wjakethompson.com/dev/reference/scale_palette.md)
  help page now includes a usage section
  ([\#6](https://github.com/wjakethompson/wjake/issues/6)).

- New
  [`optimize_suppression()`](https://wjake.wjakethompson.com/dev/reference/optimize_suppression.md)
  minimizes the loss of information from suppressing values to meet a
  minimum group size. It accepts either group counts or one row per
  individual ([\#5](https://github.com/wjakethompson/wjake/issues/5)).

- [`write_pkg_bib()`](https://wjake.wjakethompson.com/dev/reference/write_pkg_bib.md)
  now gives an informative error when a package in `pkg` is not
  installed, instead of failing with an obscure error about the `$`
  operator ([\#6](https://github.com/wjakethompson/wjake/issues/6)).

## wjake 1.0.1

CRAN release: 2026-06-09

- Minor updates to tests to resolve R CMD CHECK errors.

## wjake 1.0.0

CRAN release: 2026-05-20

- Initial CRAN submission.
