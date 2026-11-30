#!/usr/bin/env Rscript
# Rejection rates of one- and two-sided 5% tests in the regression on a constant
# with Exp(1) - 1 errors, for n = 10, ..., 160; writes refinement.csv, read by index.qmd.
# Runs about 7 minutes on all cores; run from this directory.

source("functions.R")

RNGkind("L'Ecuyer-CMRG")
set.seed(2026)
rate_reps <- 50000
rate_B <- 999

column_stats <- function(Y, m) {
  means <- colMeans(Y)
  se <- sqrt(colMeans(sweep(Y, 2, means)^2) / nrow(Y))
  list(r = means - m, t = (means - m) / se)
}

rate_one_sample <- function(n) {
  y <- rexp(n) - 1
  obs <- column_stats(matrix(y), 0)
  u <- y - mean(y)
  pairs <- column_stats(
    matrix(sample(y, n * rate_B, replace = TRUE), n),
    mean(y)
  )
  wild <- list(
    rademacher = column_stats(
      mean(y) + u * matrix(rademacher(n * rate_B), n),
      mean(y)
    ),
    mammen = column_stats(mean(y) + u * matrix(mammen(n * rate_B), n), mean(y))
  )
  lower <- function(star, observed) mean(star <= observed) < 0.05
  both <- function(star, observed) mean(abs(star) >= abs(observed)) < 0.05
  c(
    "One-sided.Normal" = obs$t < qnorm(0.05),
    "One-sided.Pairs, non-studentized" = lower(pairs$r, obs$r),
    "One-sided.Pairs, percentile-t" = lower(pairs$t, obs$t),
    "One-sided.Wild, Rademacher" = lower(wild$rademacher$t, obs$t),
    "One-sided.Wild, Mammen" = lower(wild$mammen$t, obs$t),
    "Two-sided.Normal" = abs(obs$t) > qnorm(0.975),
    "Two-sided.Pairs, non-studentized" = both(pairs$r, obs$r),
    "Two-sided.Pairs, percentile-t" = both(pairs$t, obs$t),
    "Two-sided.Wild, Rademacher" = both(wild$rademacher$t, obs$t),
    "Two-sided.Wild, Mammen" = both(wild$mammen$t, obs$t)
  )
}

rates <- c(10, 20, 40, 80, 160) |>
  purrr::map(function(n) {
    rejections <- parallel::mclapply(
      seq_len(rate_reps),
      function(r) rate_one_sample(n),
      mc.cores = parallel::detectCores()
    )
    rate <- colMeans(do.call(rbind, rejections))
    tibble::tibble(n = n, test = names(rate), rate = rate)
  }) |>
  purrr::list_rbind() |>
  tidyr::separate_wider_delim(test, ".", names = c("test", "method")) |>
  dplyr::mutate(
    method = forcats::fct_inorder(method),
    error = abs(rate - 0.05)
  )

print(rates, n = Inf)
readr::write_csv(rates, "refinement.csv")
