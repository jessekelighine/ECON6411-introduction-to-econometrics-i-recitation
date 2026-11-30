#!/usr/bin/env Rscript
# Rejection rates of 5% tests of the true H0: beta1 = 0 in the heteroskedastic
# and clustered designs of index.qmd; writes size.csv, read by index.qmd.
# Runs about 18 minutes on all cores; run from this directory.

source("functions.R")

RNGkind("L'Ecuyer-CMRG")
set.seed(2026)
size_reps <- 2000
size_B <- 399

size_one_sample <- function(sample, residual) {
  cluster <- sample$cluster %||% seq_along(sample$y)
  fit <- ols(sample$x, sample$y, cluster)
  t_obs <- unname(fit$beta[2] / fit$se[2])
  fit_null <- ols_restricted(sample$x, sample$y, j = 2, b0 = 0)
  pvalues <- c(
    "Normal" = 2 * pnorm(-abs(t_obs)),
    "Residual" = if (residual) {
      draws <- bootstrap(
        draw_residual(sample$x, sample$y),
        size_B,
        j = 2,
        center = fit$beta[2]
      )
      boot_pvalue(draws$t, t_obs)
    } else {
      NA
    },
    "Pairs" = boot_pvalue(
      bootstrap(
        draw_pairs(sample$x, sample$y, cluster),
        size_B,
        j = 2,
        center = fit$beta[2]
      )$t,
      t_obs
    ),
    "Wild" = boot_pvalue(
      bootstrap(
        draw_wild(sample$x, sample$y, cluster),
        size_B,
        j = 2,
        center = fit$beta[2]
      )$t,
      t_obs
    ),
    "Wild, restricted" = boot_pvalue(
      bootstrap(
        draw_wild(sample$x, sample$y, cluster, fit = fit_null),
        size_B,
        j = 2,
        center = 0
      )$t,
      t_obs
    )
  )
  pvalues < 0.05
}

size_designs <- list(
  "Heteroskedastic, $n=20$" = function() {
    size_one_sample(simulate_heteroskedastic(20), residual = TRUE)
  },
  "Heteroskedastic, $n=40$" = function() {
    size_one_sample(simulate_heteroskedastic(40), residual = TRUE)
  },
  "Clustered, $G=10$" = function() {
    size_one_sample(simulate_clustered(10), residual = FALSE)
  },
  "Clustered, $G=20$" = function() {
    size_one_sample(simulate_clustered(20), residual = FALSE)
  }
)

size <- size_designs |>
  purrr::imap(function(simulate, design) {
    rejections <- parallel::mclapply(
      seq_len(size_reps),
      function(r) simulate(),
      mc.cores = parallel::detectCores()
    )
    rate <- colMeans(do.call(rbind, rejections))
    tibble::tibble(design = design, method = names(rate), rate = rate)
  }) |>
  purrr::list_rbind() |>
  tidyr::pivot_wider(names_from = design, values_from = rate)

print(size, n = Inf)
readr::write_csv(size, "size.csv")
