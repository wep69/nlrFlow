# Phase E: REB, parametric hierarchical, wild norm/gamma, warm start,
# fallback engine, failure alert and future parallel (audit items 26,
# 29, 31-35). Defaults must reproduce the previous behaviour.

.phase_e_fixture <- function() {
  set.seed(1)
  d <- do.call(rbind, lapply(1:8, function(g) {
    x <- seq(4, 44, by = 8)
    data.frame(x = x, plot = g,
               y = 10 * (1 - exp(-0.08 * x)) + rnorm(1, 0, 0.4) + rnorm(6, 0, 0.5))
  }))
  nl_fit(y ~ Asym * (1 - exp(-k * x)), d, start = list(Asym = 9, k = 0.05),
         engine = "nls")
}

test_that("REB types 0/1/2 and log scale run and record scope", {
  f <- .phase_e_fixture()
  for (rt in 0:2) {
    b <- suppressWarnings(nl_boot(f, R = 20, type = "reb", cluster = "plot",
                                  reb_type = rt, seed = 3))
    expect_equal(b$n_valid, 20)
    expect_equal(b$phase_e_spec$reb_type, rt)
    expect_match(b$assumptions, "not NLME")
  }
  b2 <- suppressWarnings(nl_boot(f, R = 20, type = "reb", cluster = "plot",
                                 reb_type = 2, seed = 3))
  expect_false(is.null(b2$reb_adjustment))
  expect_equal(unname(colMeans(b2$coefficients)), unname(coef(f)),
               tolerance = 1e-8)
  blog <- suppressWarnings(nl_boot(f, R = 20, type = "reb", cluster = "plot",
                                   reb_scale = "log", seed = 3))
  expect_equal(blog$n_valid, 20)
  expect_error(nl_boot(f, R = 5, type = "reb", seed = 1), "Cluster")
  expect_error(nl_boot(f, R = 5, type = "case", reb_type = 1, seed = 1),
               "require type='reb'")
  expect_error(nl_boot(f, R = 5, type = "reb", cluster = "plot",
                       reb_type = 3, seed = 1), "reb_type must be")
})

test_that("parametric hierarchical simulates cluster intercept plus errors", {
  f <- .phase_e_fixture()
  b <- suppressWarnings(nl_boot(f, R = 20, type = "parametric_hierarchical",
                                cluster = "plot", seed = 3))
  expect_equal(b$n_valid, 20)
  expect_true(all(is.finite(b$phase_e_spec$variance_components)))
  expect_true(b$phase_e_spec$variance_components[["within"]] > 0)
  ci <- suppressWarnings(nl_confint(f, "bootstrap", boot = b))
  expect_true(all(ci$lower < ci$upper))
})

test_that("wild norm and gamma multipliers have mean zero, unit variance", {
  set.seed(42)
  for (dist in c("norm", "gamma", "rademacher", "mammen", "webb")) {
    w <- nlrFlow:::.nl_wild_weights(20000, dist)
    expect_lt(abs(mean(w)), 0.03)
    expect_lt(abs(stats::var(w) - 1), 0.05)
  }
  set.seed(42)
  w <- nlrFlow:::.nl_wild_weights(50000, "gamma")
  expect_lt(abs(mean(w^3) - 1), 0.15)
  f <- .phase_e_fixture()
  for (wd in c("norm", "gamma")) {
    b <- nl_boot(f, R = 20, type = "wild", wild_distribution = wd, seed = 4)
    expect_equal(b$n_valid, 20)
    bc <- suppressWarnings(nl_boot(f, R = 20, type = "wild_cluster",
                                   cluster = "plot", wild_distribution = wd,
                                   dependence_confirmed = TRUE, seed = 4))
    expect_equal(bc$n_valid, 20)
  }
})

test_that("warm start, fallback engine and failure alert are recorded", {
  f <- .phase_e_fixture()
  b <- nl_boot(f, R = 20, type = "case", seed = 5, warm_start = TRUE)
  expect_equal(unique(b$attempts$start_source), "parent_estimates")
  expect_true(b$warm_start)
  b0 <- nl_boot(f, R = 20, type = "case", seed = 5)
  expect_equal(unique(b0$attempts$start_source), "recorded_start")
  expect_equal(b0$fallback_engine, "none")
  expect_false(any(b0$attempts$fallback_used))

  # Small-sample fixture with genuine refit failures (seed fixed).
  set.seed(1)
  x <- c(1, 2, 3, 5, 8, 13)
  d <- data.frame(x = x, y = 10 * (1 - exp(-0.3 * x)) + rnorm(6, 0, 1))
  fs <- nl_fit(y ~ Asym * (1 - exp(-k * x)), d,
               start = list(Asym = 9, k = 0.2), engine = "nls")
  expect_warning(
    bf <- nl_boot(fs, R = 50, type = "case", seed = 1),
    "failure rate")
  expect_gt(bf$failure_rate, 0.05)
  expect_true(all(!is.na(bf$failure_reason[!bf$converged])))
  bq <- suppressWarnings(nl_boot(fs, R = 50, type = "case", seed = 1,
                                 failure_alert = NULL))
  expect_equal(bq$failure_rate, bf$failure_rate)
  skip_if_not_installed("minpack.lm")
  bl <- suppressWarnings(nl_boot(fs, R = 50, type = "case", seed = 1,
                                 failure_alert = NULL,
                                 fallback_engine = "nlsLM"))
  expect_true(any(bl$attempts$fallback_used))
  expect_true(all(bl$attempts$engine_used[bl$attempts$fallback_used] == "nlsLM"))
  expect_lte(bl$failure_rate, bf$failure_rate)
  expect_error(nl_boot(f, R = 5, seed = 1, failure_alert = 2),
               "failure_alert must be")
})

test_that("future parallel is opt-in and reproducible per seed", {
  skip_if_not_installed("future")
  skip_if_not_installed("future.apply")
  f <- .phase_e_fixture()
  b1 <- nl_boot(f, R = 20, type = "case", seed = 7,
                parallel = "future", workers = 2)
  b2 <- nl_boot(f, R = 20, type = "case", seed = 7,
                parallel = "future", workers = 2)
  expect_identical(b1$coefficients, b2$coefficients)
  expect_length(b1$replicate_seeds, 20)
  expect_error(nl_boot(f, R = 5, seed = 1, workers = 2),
               "workers requires")
})
