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
\examples{
\dontrun{
f <- function(t,y,p) list(p[[1]]*y*(1-y/20))
nl_ode_sensitivity(c(B=1),0:10,f,c(r=.2))
g <- function(t,y,p) list(-exp(p[[1]])*y)
nl_ode_sensitivity(c(N=100),0:10,g,c(logk=log(.1)),method="finite_difference")
h <- function(t,y,p) list(p[[1]]*(30-y))
nl_ode_sensitivity(c(A=5),0:10,h,c(k=.2))
}
}
