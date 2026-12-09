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
\examples{
# Conditional amplitude posterior for crop growth (known rate and residual SD).
x <- 1:6; y <- c(2,4,6,7,8,9); g <- 1-exp(-.3*x)
nl_bayes_approx(function(p) sum((y-p[1]*g)^2)/2+p[1]^2/200, start=c(A=8))
# Soil: log rate with a prior on log rate (no additional Jacobian).
x <- 1:5; y <- c(.9,.65,.5,.4,.25)
nl_bayes_approx(function(p) sum((y-exp(-exp(p[1])*x))^2)/.02+p[1]^2/2, start=c(log_k=-1))
# Physiology: correlated Gaussian posterior in two coordinates.
H <- matrix(c(4,1,1,3),2); m <- c(a=2,b=1)
nl_bayes_approx(function(p) drop(crossprod(p-m,H\%*\%(p-m)))/2, start=c(a=0,b=0))
}
