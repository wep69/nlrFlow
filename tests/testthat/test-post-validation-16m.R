# 16M regression tests: solver-effort contract for the NLS engines.
# These tests fail on 0.12.0.9040 and pass on 0.12.0.9041.

.nist_15L <- function() {
  root <- system.file('benchmarks/15L', package = 'nlrFlow')
  if (!nzchar(root)) return(NULL)
  list(root = root,
       cases = utils::read.csv(file.path(root, 'nist_cases.csv'), stringsAsFactors = FALSE),
       data = utils::read.csv(file.path(root, 'nist_observations.csv'), stringsAsFactors = FALSE),
       pars = utils::read.csv(file.path(root, 'nist_parameters.csv'), stringsAsFactors = FALSE))
}

test_that('both NLS engines receive an explicit, comparable iteration budget', {
  d <- data.frame(x = seq(0.5, 12, length.out = 30))
  d$y <- 8*d$x/(2 + d$x) + 0.07*sin(3*d$x)
  model <- y ~ a*x/(b + x)
  start <- list(a = 7, b = 1)
  f_nls <- nl_fit(model, d, start = start, engine = 'nls')
  expect_identical(f_nls$fit_status$state, 'converged')
  expect_identical(as.integer(f_nls$fit_spec$args$control$maxiter), 500L)
  expect_identical(as.integer(nlrFlow:::.nl_solver_control('nls')$maxiter), 500L)
  # the documented relative-offset criterion of stats::nls is preserved
  expect_identical(nlrFlow:::.nl_solver_control('nls')$tol, stats::nls.control()$tol)
  skip_if_not_installed('minpack.lm')
  f_lm <- nl_fit(model, d, start = start, engine = 'nlsLM')
  expect_identical(f_lm$fit_status$state, 'converged')
  expect_identical(as.integer(f_lm$fit_spec$args$control$maxiter), 500L)
  expect_gte(as.integer(f_lm$fit_spec$args$control$maxfev), 10000L)
  expect_identical(as.integer(nlrFlow:::.nl_solver_control('nlsLM')$maxiter), 500L)
})

test_that('a caller-supplied control still overrides the canonical profile', {
  d <- data.frame(x = seq(0.5, 12, length.out = 30))
  d$y <- 8*d$x/(2 + d$x) + 0.07*sin(3*d$x)
  control <- stats::nls.control(maxiter = 123)
  f <- nl_fit(y ~ a*x/(b + x), d, start = list(a = 7, b = 1),
              engine = 'nls', control = control)
  expect_equal(f$fit_spec$args$control, control)
})

test_that('the Lanczos3 start that stalls at 50 LM iterations reaches the certified fit', {
  skip_if_not_installed('minpack.lm')
  n <- .nist_15L()
  skip_if(is.null(n), 'NIST transcription not installed')
  id <- 'Lanczos3'
  c0 <- n$cases[n$cases$case == id, ]
  d <- n$data[n$data$case == id, c('x', 'y')]
  p <- n$pars[n$pars$case == id, ]
  f <- nl_fit(stats::as.formula(paste('y~', c0$rhs)), d,
              start = as.list(stats::setNames(p$start1, p$parameter)), engine = 'nlsLM')
  expect_identical(f$fit_status$state, 'converged')
  rss <- sum((d$y - as.numeric(stats::predict(f, newdata = d)))^2)
  expect_lt(abs(rss/c0$rss - 1), 1e-6)
  # the value is the certified one, not merely a converged local point
  expect_lt(abs(rss - 1.6117193594e-08), 1e-14)
})

test_that('an over-tight relative-offset tolerance aborts solvable NIST starts', {
  # 16M-02: the recovery driver used nls.control(tol=1e-8). R nls stops on a
  # relative-offset test; at 1e-8 the step factor collapses to minFactor before
  # that test can be met, so the same start that converges with the documented
  # criterion aborts. This test pins both directions of that behaviour.
  # Fase B: the contrast is pinned on start2, not start1. In R 4.6.2 plain
  # Gauss-Newton nls aborts at minFactor from start1 under BOTH criteria, so
  # start1 cannot sustain the contrast; from start2 the documented criterion
  # converges to the certified RSS and tol=1e-8 still aborts at minFactor.
  n <- .nist_15L()
  skip_if(is.null(n), 'NIST transcription not installed')
  id <- 'Lanczos3'
  c0 <- n$cases[n$cases$case == id, ]
  d <- n$data[n$data$case == id, c('x', 'y')]
  p <- n$pars[n$pars$case == id, ]
  fml <- stats::as.formula(paste('y~', c0$rhs))
  start <- as.list(stats::setNames(p$start2, p$parameter))
  ok <- stats::nls(fml, d, start = start,
                   control = stats::nls.control(maxiter = 500, minFactor = 2^-20))
  expect_identical(ok$convInfo$isConv, TRUE)
  expect_lt(abs(sum(stats::residuals(ok)^2)/c0$rss - 1), 1e-6)
  expect_error(stats::nls(fml, d, start = start,
                          control = stats::nls.control(maxiter = 500, minFactor = 2^-20, tol = 1e-8)),
               'minFactor')
})

test_that('the canonical profile is what the frozen recovery driver consumes', {
  expect_identical(nlrFlow:::.nl_solver_control('nls')$tol, stats::nls.control()$tol)
  expect_false(identical(nlrFlow:::.nl_solver_control('nls')$tol, 1e-8))
  expect_identical(as.integer(nlrFlow:::.nl_solver_control('nls')$minFactor), as.integer(2^-20))
})
