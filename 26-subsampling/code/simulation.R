#!/usr/bin/env Rscript
# Simulation for main.tex: the time-series sample mean

library(ggplot2)

B <- 10000

# ---------------------------------------------------------------------------
# Time series: sample mean of an AR(1), X_t = phi X_{t-1} + e_t, mean 0
# ---------------------------------------------------------------------------

series_length <- 1000
phi <- 0.5
m <- 50
long_run_variance <- 1 / (1 - phi)^2

simulate_ar1 <- function(series_length) {
  as.numeric(arima.sim(list(ar = phi), series_length))
}

set.seed(2026)
truth <- purrr::map_dbl(seq_len(20000), function(r) {
  sqrt(series_length) * mean(simulate_ar1(series_length))
})

# A typical sample: its block bootstrap and subsampling spreads are near
# their medians across samples
set.seed(37)
series <- simulate_ar1(series_length)
series_mean <- mean(series)

# Ordinary (iid) bootstrap: resample single observations, ignoring dependence
iid_draws <- purrr::map_dbl(seq_len(B), function(b) {
  sqrt(series_length) *
    (mean(sample(series, series_length, replace = TRUE)) - series_mean)
})

# Block bootstrap: k = T / m non-overlapping blocks drawn with replacement
blocks <- split(series, rep(seq_len(series_length / m), each = m))
block_draws <- purrr::map_dbl(seq_len(B), function(b) {
  picked <- unlist(blocks[sample(length(blocks), replace = TRUE)])
  sqrt(series_length) * (mean(picked) - series_mean)
})

# Subsampling: all T - m + 1 overlapping blocks of m consecutive observations
block_means <- as.numeric(stats::filter(series, rep(1 / m, m), sides = 1))[
  m:series_length
]
subsample_values <- sqrt(m) * (block_means - series_mean)

time_series <- dplyr::bind_rows(
  "Ordinary bootstrap" = tibble::tibble(value = iid_draws),
  "Block bootstrap, m = 50" = tibble::tibble(value = block_draws),
  "Subsampling, m = 50" = tibble::tibble(value = subsample_values),
  .id = "method"
) |>
  dplyr::mutate(method = forcats::fct_inorder(method))

time_series |>
  dplyr::summarise(sd = sd(value), .by = method) |>
  tibble::add_row(method = "Truth", sd = sd(truth)) |>
  tibble::add_row(method = "Asymptotic", sd = sqrt(long_run_variance)) |>
  print()
cat(sprintf(
  "sample variance %.3f (population %.3f)\n",
  var(series),
  1 / (1 - phi^2)
))

grid <- seq(-8, 8, length.out = 401)
plot_time_series <- ggplot() +
  geom_histogram(
    data = tibble::tibble(value = truth),
    aes(x = value, y = after_stat(density)),
    binwidth = 0.25,
    fill = "gray85",
    colour = "gray60",
    linewidth = 0.2
  ) +
  geom_line(
    data = tibble::tibble(
      value = grid,
      density = dnorm(grid, sd = sqrt(long_run_variance))
    ),
    aes(x = value, y = density),
    colour = "blue",
    linetype = "dashed"
  ) +
  geom_density(
    data = time_series,
    aes(x = value),
    colour = "red",
    linewidth = 0.8
  ) +
  facet_wrap(~method, nrow = 1) +
  coord_cartesian(xlim = c(-8, 8)) +
  labs(x = "Scaled estimation error", y = "Density") +
  theme_bw()
ggsave("time-series.pdf", plot_time_series, width = 8, height = 2.8)
