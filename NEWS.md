# wjake (development version)

* Fixed CRAN check failures: tests that need the suggested `taylor` package are now skipped when it is not installed, and the `scale_palette()` help page now includes a usage section.

* Added `optimize_suppression()` to minimize the loss of information from
  suppressing values to meet a minimum group size. It accepts either group
  counts or one row per individual.

* `write_pkg_bib()` now gives an informative error when a package in `pkg` is not installed, instead of failing with an obscure error about the `$` operator.

# wjake 1.0.1

* Minor updates to tests to resolve R CMD CHECK errors.

# wjake 1.0.0

* Initial CRAN submission.
