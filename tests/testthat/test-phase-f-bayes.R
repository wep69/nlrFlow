test_that("scale priors validate user-supplied scales", {
  expect_error(nlrFlow:::.nl_scale_priors(data.frame(parameter = "a", scale = -1)),
               "positive")
  expect_error(nlrFlow:::.nl_scale_priors(data.frame(parameter = c("a", "a"),
                                                     scale = c(1, 1))),
               "unique")
  expect_error(nlrFlow:::.nl_scale_priors(data.frame(parameter = "a", scale = 1,
                                                     bogus = 1)),
               "Unknown")
  skip_if_not_installed("brms")
  z <- nlrFlow:::.nl_scale_priors(data.frame(parameter = c("a", "b"),
                                             scale = c(2, 0.5), center = c(1, 0)))
  expect_equal(z$spec$sd, c(5, 1.25))
  expect_match(z$spec$prior[1], "normal\\(1,5\\)")
})

test_that("pathfinder/laplace gates are clear and never fall back", {
  expect_error(nlrFlow:::.nl_cmdstanr_gate("pathfinder", "rstan"), "cmdstanr")
  expect_error(nlrFlow:::.nl_cmdstanr_gate("laplace", "rstan"), "No silent fallback")
  skip_if(requireNamespace("cmdstanr", quietly = TRUE) &&
          !is.na(cmdstanr::cmdstan_path(error_on_NA = FALSE)))
  expect_error(nlrFlow:::.nl_cmdstanr_gate("pathfinder", "cmdstanr"),
               "cmdstanr|CmdStan")
})

test_that("priorsense gate validates arguments and absence", {
  expect_error(nlrFlow:::.nl_priorsense(NULL, list(1)), "named list")
  skip_if(requireNamespace("priorsense", quietly = TRUE))
  expect_error(nlrFlow:::.nl_priorsense(NULL, list()), "priorsense")
})

test_that("kfold argument is validated", {
  expect_error(nlrFlow:::.nl_bayes_kfold(list(), 1, NULL), ">= 2")
})

test_that("SBC ECDF-diff, thinning, ESS ledger and cache work", {
  prior <- function() c(A = rnorm(1))
  sim <- function(theta) rnorm(1, theta[1], 1)
  exact <- function(data, n_draws, seed) {
    list(draws = cbind(A = rnorm(n_draws, data / 2, sqrt(.5))),
         status = "ok", dependence = "iid", ess_tail = c(A = n_draws),
         log_lik = matrix(dnorm(data, data / 2, 1, log = TRUE), nrow = n_draws))
  }
  a <- nl_sbc(prior, sim, list(exact = exact), n_sim = 40, n_draws = 19)
  expect_true(nrow(a$ecdf) > 0)
  expect_true(all(c("u", "diff", "lower", "upper", "outside") %in% names(a$ecdf)))
  expect_equal(a$screen$min_ess_tail_ratio, 1)
  expect_equal(a$screen$fits_ess_tail_below_half, 0L)
  expect_true(all(is.finite(a$attempts$log_lik_mean)))
  # Thinning asks for n_draws * thin_ranks and retains n_draws ranks.
  seen <- new.env(); seen$n <- integer()
  dep <- function(data, n_draws, seed) {
    seen$n <- c(seen$n, n_draws)
    list(draws = cbind(A = rnorm(n_draws, data / 2, sqrt(.5))),
         status = "ok", dependence = "dependent", ess_tail = c(A = 5))
  }
  b <- nl_sbc(prior, sim, list(dep = dep), n_sim = 10, n_draws = 19,
              thin_ranks = 5)
  expect_true(all(seen$n == 95L))
  expect_true(all(b$ranks$rank <= 19L))
  expect_equal(b$thin_ranks, 5L)
  expect_true(b$screen$fits_ess_tail_below_half > 0)
  expect_error(nl_sbc(prior, sim, list(dep = dep), n_sim = 5, n_draws = 19,
                      thin_ranks = 1), "thin_ranks")
  # Cache: second run reuses replicate results.
  dir <- tempfile("sbc-cache-")
  c1 <- nl_sbc(prior, sim, list(exact = exact), n_sim = 10, n_draws = 19,
               cache_dir = dir)
  c2 <- nl_sbc(prior, sim, list(exact = exact), n_sim = 10, n_draws = 19,
               cache_dir = dir)
  expect_true(all(c2$attempts$cached))
  expect_identical(c1$ranks$rank, c2$ranks$rank)
  unlink(dir, recursive = TRUE)
})

test_that("SBC ECDF-diff plot returns its table", {
  prior <- function() c(A = rnorm(1))
  exact <- function(data, n_draws, seed)
    list(draws = cbind(A = rnorm(n_draws, data / 2, sqrt(.5))),
         status = "ok", dependence = "iid")
  a <- nl_sbc(prior, function(theta) rnorm(1, theta[1], 1),
              list(exact = exact), n_sim = 20, n_draws = 19)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  e <- plot(a, "exact", "A", type = "ecdf_diff")
  expect_true(nrow(e) > 0)
})

test_that("phase F capabilities are registered", {
  cap <- nl_capabilities()
  expect_equal(nrow(cap), 63L)
  expect_true(all(c("pathfinder_laplace_cmdstanr", "priorsense_sensitivity",
                    "sbc_ecdf_thin") %in% cap$capability))
})
