% Synchronized with R/phase-d-computation.R
\name{nl_bayes_approx}
\alias{nl_bayes_approx}
\title{Fast approximate Bayesian inference}
\usage{
nl_bayes_approx(model, method = c("laplace", "advi"), ..., variational_family = NULL)
}
\arguments{
\item{model}{A BayesRTMB model or a function returning a finite scalar negative log posterior.}
\item{method}{\code{laplace} or \code{advi}; function route supports only Laplace.}
\item{...}{Native backend arguments, or \code{start}, \code{gradient}, \code{control}, \code{level}, and \code{gradient_tol} for the function route.}
\item{variational_family}{Optional ADVI family: meanfield, fullrank, or hybrid.}
}
\value{An \code{nlr_bayes_approx} object. The function route stores local mode, covariance, intervals and curvature probes in \code{fit}.}
\description{Routes BayesRTMB optimization with requested Laplace integration or ADVI, or constructs a local Gaussian approximation from a user-supplied negative log posterior on unconstrained coordinates. Native random-effect integration is not joint posterior approximation. The objective must include the relevant prior and Jacobian terms. Local checks and native diagnostics do not certify posterior calibration.}
\references{
Kucukelbir, A., Tran, D., Ranganath, R., Gelman, A. and Blei, D. M. (2017).
Automatic differentiation variational inference. Journal of Machine
Learning Research, 18, 1-45.

Tierney, L. and Kadane, J. B. (1986). Accurate approximations for posterior
moments and marginal densities. Journal of the American Statistical
Association, 81, 82-86.
}
\examples{
# Example 1: conditional amplitude posterior for crop growth (known rate and residual SD).
library(nlrFlow)
x <- 1:6; y <- c(2, 4, 6, 7, 8, 9); g <- 1 - exp(-0.3 * x)
nl_bayes_approx(function(p) sum((y - p[1] * g)^2) / 2 + p[1]^2 / 200, start = c(A = 8))

# Example 2: soil decay, log rate with a prior on the log rate (no extra Jacobian).
library(nlrFlow)
x <- 1:5; y <- c(0.9, 0.65, 0.5, 0.4, 0.25)
nl_bayes_approx(function(p) sum((y - exp(-exp(p[1]) * x))^2) / 0.02 + p[1]^2 / 2,
                start = c(log_k = -1))

# Example 3: correlated Gaussian posterior in two coordinates.
library(nlrFlow)
H <- matrix(c(4, 1, 1, 3), 2); m <- c(a = 2, b = 1)
nl_bayes_approx(function(p) drop(crossprod(p - m, H \%*\% (p - m))) / 2,
                start = c(a = 0, b = 0))
}
