\name{nl_ode_sensitivity}
\alias{nl_ode_sensitivity}
\title{Local parameter sensitivity of a deterministic ODE}
\description{Integrates the forward sensitivity equations, using user-supplied named RHS Jacobians or central differences of the RHS. Alternatively differences complete trajectories. No automatic differentiation through deSolve is claimed. Smooth deterministic callbacks, fixed initial states, scalar tolerances and LSODA only; no events, roots or parameter-dependent initial values.}
\usage{nl_ode_sensitivity(state,times,func,parms,method=c("forward","finite_difference"), jac_state=NULL,jac_parm=NULL,step=1e-4,rtol=1e-9,atol=1e-9)}
\arguments{
  \item{state}{Named finite initial state vector, independent of parameters.}
  \item{times}{Finite strictly monotone output times, starting at the initial time.}
  \item{func}{Deterministic R function returning a list whose first element is the derivative vector in state order.}
  \item{parms}{Named finite numeric parameter vector on unconstrained coordinates.}
  \item{method}{Forward sensitivity or finite differences of complete solutions.}
  \item{jac_state}{Optional function of t, state, parms returning a matrix with state names on both axes.}
  \item{jac_parm}{Optional function of t, state, parms returning a matrix with state rows and parameter columns.}
  \item{step}{Positive relative central difference step (scaled by max of one and coordinate magnitude).}
  \item{rtol}{Positive scalar LSODA relative tolerance.}
  \item{atol}{Positive scalar LSODA absolute tolerance for states and sensitivities.}
}
\value{List with trajectory, sensitivity array (time, state, parameter), derivative method, and solver settings. No global identifiability claim.}
\references{
Soetaert, K., Petzoldt, T. and Setzer, R. W. (2010). Solving differential
equations in R: package deSolve. \emph{Journal of Statistical Software},
33(9), 1--25. \doi{10.18637/jss.v033.i09}

Saltelli, A., Ratto, M., Andres, T., Campolongo, F., Cariboni, J.,
Gatelli, D., Saisana, M. and Tarantola, S. (2008). \emph{Global
Sensitivity Analysis: The Primer}. Wiley.
}
\examples{
# Example 1: forward sensitivity of logistic biomass growth (requires deSolve)
library(nlrFlow)
f <- function(t, y, p) list(p[[1]] * y * (1 - y / 20))
if (requireNamespace("deSolve", quietly = TRUE)) {
  nl_ode_sensitivity(c(B = 1), 0:10, f, c(r = 0.2))
}
# Example 2: finite-difference sensitivity of nutrient decay, log-rate (requires deSolve)
library(nlrFlow)
g <- function(t, y, p) list(-exp(p[[1]]) * y)
if (requireNamespace("deSolve", quietly = TRUE)) {
  nl_ode_sensitivity(c(N = 100), 0:10, g, c(logk = log(0.1)),
                     method = "finite_difference")
}
# Example 3: sensitivity of recovery toward an asymptote (requires deSolve)
library(nlrFlow)
h <- function(t, y, p) list(p[[1]] * (30 - y))
if (requireNamespace("deSolve", quietly = TRUE)) {
  nl_ode_sensitivity(c(A = 5), 0:10, h, c(k = 0.2))
}
}
