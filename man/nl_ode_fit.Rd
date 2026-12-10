\name{nl_ode_fit}
\alias{nl_ode_fit}
\title{Fit a deterministic dynamic model with known observation errors}
\description{Minimizes the independent Gaussian negative log likelihood for direct state observations with known positive SD. Uses forward sensitivity gradients and BFGS in unconstrained coordinates. Retains optimizer evidence, row-aligned residuals, local information and a trajectory finite-difference comparison. Initial and final evaluations must be valid. Recognized numerical failures during BFGS trial evaluations return Inf for line-search rejection; rejected parameters and reasons are retained. Malformed callback contracts remain errors. No incomplete trajectory or artificial gradient is accepted. Covariance is local, conditional on the initial state and observation SD, not a prediction interval or proof of identifiability.}
\usage{nl_ode_fit(state,times,func,start,observations,jac_state=NULL,jac_parm=NULL, step=1e-4,rtol=1e-9,atol=1e-9,control=list(),gradient_tol=1e-3)}
\arguments{
  \item{state}{Fixed named initial state vector.}
  \item{times}{Strictly monotone integration grid including every observation time.}
  \item{func}{Deterministic smooth ODE callback as in nl_ode_sensitivity.}
  \item{start}{Named finite starting coordinates, unconstrained; transform inside func if needed.}
  \item{observations}{Data frame with time, state, value and sd columns; independent finite direct measurements; repeated times allowed.}
  \item{jac_state}{Optional named state Jacobian callback.}
  \item{jac_parm}{Optional named parameter Jacobian callback.}
  \item{step}{Positive relative finite difference step.}
  \item{rtol}{Positive scalar LSODA relative tolerance.}
  \item{atol}{Positive scalar LSODA absolute tolerance.}
  \item{control}{List passed to stats::optim (BFGS), except maxsteps (positive integer, default 5000),
  which controls LSODA for all integrations in the fit.}
  \item{gradient_tol}{Positive absolute tolerance for the final scaled objective gradient.}
}
\value{List with optimizer, coefficients, sensitivity, row results, objective, gradient check, solver diagnostics (including rejected trials), singular values and conditional local covariance when eligible; otherwise NULL covariance. No automatic confidence interval.}
\examples{
\donttest{
t <- 0:10; f <- function(t,y,p) list(exp(p[[1]])*y*(1-y/20))
d <- data.frame(time=t,state="B",value=20/(1+19*exp(-.2*t)),sd=.1)
nl_ode_fit(c(B=1),t,f,c(logr=log(.1)),d)
g <- function(t,y,p) list(-exp(p[[1]])*y)
d <- data.frame(time=t,state="N",value=100*exp(-.1*t),sd=1)
nl_ode_fit(c(N=100),t,g,c(logk=log(.2)),d)
h <- function(t,y,p) list(exp(p[[1]])*(30-y))
d <- data.frame(time=t,state="A",value=30-25*exp(-.3*t),sd=.5)
nl_ode_fit(c(A=5),t,h,c(logk=log(.2)),d)
}
}
