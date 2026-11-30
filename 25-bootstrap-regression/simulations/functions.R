# Define the functions of ../index.qmd (ols(), bootstrap(), draw_*(), simulate_*(), ...)
# without running anything else in the note: knitr::purl() extracts the R code,
# and only top-level assignments of the form `name <- function(...)` are evaluated.

note_code <- knitr::purl(
  "../index.qmd",
  output = tempfile(fileext = ".R"),
  quiet = TRUE,
  documentation = 0
)

is_function_definition <- function(expr) {
  is.call(expr) &&
    identical(expr[[1]], as.name("<-")) &&
    is.call(expr[[3]]) &&
    identical(expr[[3]][[1]], as.name("function"))
}

for (expr in parse(note_code)) {
  if (is_function_definition(expr)) eval(expr, globalenv())
}
