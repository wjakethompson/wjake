# uninstalled packages error

    Code
      write_pkg_bib(c("ggplot2", "notapkg1", "user/notapkg2"), file = bib_file)
    Condition
      Error in `write_pkg_bib()`:
      ! All packages in `pkg` must be installed.
      x Not installed: notapkg1 and notapkg2.
      i Install them first or use `update = TRUE`.

