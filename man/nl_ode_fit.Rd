\name{nl_ode_fit}
\alias{nl_ode_fit}
\title{Fit a deterministic dynamic model with known observation errors}
\description{Minimizes the independent Gaussian negative log likelihood for direct
state observations with known positive SD. Uses forward sensitivity gradients
and BFGS in unconstrained coordinates. Retains optimizer evidence,
row-aligned residuals, local information and a trajectory
finite-difference comparison. Initial and final evaluations must be valid.
Recognized numerical failures during BFGS trial evaluations return Inf for
line-search rejection; rejected parameters and reasons are retained.
Malformed callback contracts remain errors. No incomplete trajectory or
artificial gradient is accepted. Covariance is local, conditional on the
initial state and observation SD, not a prediction interval or proof of
identifiability. The optional deSolve package is required: its absence is
a clear dependency error raised before optimization, never a disposable
solver trial.}
\usage{
nl_ode_fit(state, times, func, start, observations, jac_state = NULL,
  jac_parm = NULL, step = 1e-04, rtol = 1e-09, atol = 1e-09,
  control = list(), gradient_tol = 0.001)
}
\arguments{
  \item{state}{Fixed named initial state vector.}
  \item{times}{Strictly monotone integration grid including every observation time.}
  \item{func}{Deterministic smooth ODE callback as in nl_ode_sensitivity.}
  \item{start}{Named finite starting coordinates, unconstrained; transform inside func if needed.}
  \item{observations}{Data frame with time, state, value and sd columns;
  independent finite direct measurements; repeated times allowed.}
  \item{jac_state}{Optional named state Jacobian callback.}
  \item{jac_parm}{Optional named parameter Jacobian callback.}
  \item{step}{Positive relative finite difference step.}
  \item{rtol}{Positive scalar LSODA relative tolerance.}
  \item{atol}{Positive scalar LSODA absolute tolerance.}
  \item{control}{List passed to stats::optim (BFGS), except maxsteps
  (positive integer, default 5000), which controls LSODA for all
  integrations in the fit.}
  \item{gradient_tol}{Positive absolute tolerance for the final scaled objective gradient.}
}
\value{List with optimizer, coefficients, sensitivity, row results,
objective, gradient check, solver diagnostics (including rejected
trials), singular values and conditional local covariance when eligible;
otherwise NULL covariance. No automatic confidence interval.}
\references{
Soetaert, K., Petzoldt, T. and Setzer, R. W. (2010). Solving differential
equations in R: package deSolve. \emph{Journal of Statistical Software},
33(9), 1--25. \doi{10.18637/jss.v033.i09}

Ramsay, J. O., Hooker, G., Campbell, D. and Cao, J. (2007). Parameter
estimation for differential equations: a generalized smoothing approach.
\emph{Journal of the Royal Statistical Society: Series B}, 69, 741--796.
}
\examples{
# Example 1: logistic crop biomass, rate on the log scale (requires deSolve)
library(nlrFlow)
t1 <- 0:10
f1 <- function(t, y, p) list(exp(p[[1]]) * y * (1 - y / 20))
d1 <- data.frame(time = t1, state = "B",
                 value = 20 / (1 + 19 * exp(-0.2 * t1)), sd = 0.1)
if (requireNamespace("deSolve", quietly = TRUE)) {
  nl_ode_fit(c(B = 1), t1, f1, c(logr = log(0.1)), d1)
}
# Example 2: first-order decay of a nutrient pool (requires deSolve)
library(nlrFlow)
t2 <- 0:10
f2 <- function(t, y, p) list(-exp(p[[1]]) * y)
d2 <- data.frame(time = t2, state = "N", value = 100 * exp(-0.1 * t2), sd = 1)
if (requireNamespace("deSolve", quietly = TRUE)) {
  nl_ode_fit(c(N = 100), t2, f2, c(logk = log(0.2)), d2)
}
# Example 3: approach to an asymptote, recovery after stress (requires deSolve)
library(nlrFlow)
t3 <- 0:10
f3 <- function(t, y, p) list(exp(p[[1]]) * (30 - y))
d3 <- data.frame(time = t3, state = "A", value = 30 - 25 * exp(-0.3 * t3), sd = 0.5)
if (requireNamespace("deSolve", quietly = TRUE)) {
  nl_ode_fit(c(A = 5), t3, f3, c(logk = log(0.2)), d3)
}
}
