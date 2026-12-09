\name{nl_sbc}
\alias{nl_sbc}
\alias{plot.nlr_sbc}
\title{Simulation-based calibration for posterior algorithms}
\description{Compare posterior algorithms on shared prior-predictive simulations, with randomized ranks, diagnostic ledgers and discrete reference envelopes.}
\usage{
nl_sbc(prior, simulate, methods, n_sim = 200L, n_draws = 99L,
       bins = 10L, level = .95, seed = 20260817L,
       quantity = function(theta, data) theta)
\method{plot}{nlr_sbc}(x, method, quantity, ...)
}
\arguments{
\item{prior}{Function with no arguments returning one finite named parameter vector.}
\item{simulate}{Function of the parameter vector returning data.}
\item{methods}{Named functions of (data, n_draws, seed), each returning a list with finite numeric matrix draws of exactly n_draws rows and named parameter columns, status (ok or a diagnostic message), and dependence (iid, approx_independent, dependent or unknown).}
\item{n_sim}{Independent prior-predictive replications.}
\item{n_draws}{Fixed posterior draw count.}
\item{bins}{Rank bins, at most n_draws + 1.}
\item{level}{Nominal central rank mass and simultaneous envelope level.}
\item{seed}{Nonnegative integer seed; callbacks must honor the supplied seed.}
\item{quantity}{Function of (theta, data) returning a fixed named finite numeric vector; for plot, a quantity name.}
\item{x}{An SBC result.}
\item{method}{Method name to plot.}
\item{...}{Additional arguments to barplot.}
}
\details{Uniform ranks require exchangeability, independent replicates and the same generative and fitted model. Exact tie randomization and discrete bin probabilities are used. Bonferroni binomial envelopes are withheld for warnings, failures or non-iid declarations. Coverage is randomized central rank coverage, not a parameter credible interval. No automatic thinning, backend validation or certification. Failed subsets can be biased. Include data-dependent test quantities, such as log likelihood, to improve sensitivity.}
\value{A list of class nlr_sbc containing attempts, ranks, histogram, coverage, screen and configuration; the plot method invisibly returns the plotted histogram.}
\examples{
prior <- function() c(A = rnorm(1))
sim <- function(theta) rnorm(1, theta[1], 1)
exact <- function(data, n_draws, seed) {
  list(draws = cbind(A = rnorm(n_draws, data/2, sqrt(.5))),
       status = "ok", dependence = "iid")
}
a <- nl_sbc(prior, sim, list(exact = exact), n_sim = 30, n_draws = 19)
# Discrete parameter: randomized ties are necessary.
p <- function() c(z = rbinom(1, 1, .4))
b <- nl_sbc(p, function(theta) 0, list(exact = function(data, n_draws, seed)
  list(draws = cbind(z = rbinom(n_draws, 1, .4)), status = "ok",
       dependence = "iid")), n_sim = 30, n_draws = 19)
# Nonlinear saturation curve with known shape and unknown amplitude.
g <- 1 - exp(-.3 * (1:6))
cfit <- function(data, n_draws, seed) {
  v <- 1/(1 + sum(g^2))
  list(draws = cbind(A = rnorm(n_draws, v*sum(g*data), sqrt(v))),
       status = "ok", dependence = "iid")
}
c <- nl_sbc(prior, function(theta) rnorm(6, theta[1]*g, 1),
  list(exact = cfit), n_sim = 30, n_draws = 19,
  quantity = function(theta, data) c(end = theta[1]*g[6]))
}
