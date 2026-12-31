% Synchronized with roxygen source in 07E; regenerate before release.
\name{nl_error_decompose}
\alias{nl_error_decompose}
\title{Decompose process and observation uncertainty in a state-space fit}
\usage{
nl_error_decompose(object, process_parameters = NULL,
  observation_parameters = NULL, fixed_parameters = NULL)
}
\arguments{
\item{object}{An nlr_state_space object.}
\item{process_parameters}{Unique process-noise parameter names.}
\item{observation_parameters}{Unique disjoint observation-noise parameter names.}
\item{fixed_parameters}{Named numeric vector of known fixed values omitted by the backend; user-declared, not independently verified.}
}
\value{An nlr_error_decomposition object with parameter table, covariance if usable, native states and innovations, and limitations.}
\description{Classifies named parameters without converting diffusion into measurement variance or claiming additive variance shares. Correlation is a confounding screen, not proof of identifiability.}
\references{Durbin J, Koopman SJ (2012) Time Series Analysis by State Space Methods, 2nd ed. Oxford University Press. Harvey AC (1989) Forecasting, Structural Time Series Models and the Kalman Filter. Cambridge University Press. Kristensen K, Nielsen A, Berg CW, Skaug H, Bell BM (2016) TMB: Automatic Differentiation and Laplace Approximation. Journal of Statistical Software 70(5):1-21. doi:10.18637/jss.v070.i05.}
\examples{
# Synthetic adapter fixtures (not fitted models).
# Example 1: process and observation SDs both estimated by the backend
library(nlrFlow)
f <- structure(list(fit=list(par.fixed=c(sx=.2, sy=.1), nll=2,
                convergence=0)), class="nlr_state_space")
nl_error_decompose(f, "sx", "sy")
# Example 2: observation SD known/fixed and declared by the user
library(nlrFlow)
g <- structure(list(fit=list(par.fixed=c(sx=.3), nll=3,
                convergence=0)), class="nlr_state_space")
nl_error_decompose(g, "sx", "sy", fixed_parameters=c(sy=.1))
# Example 3: partial classification, process parameter only
library(nlrFlow)
f <- structure(list(fit=list(par.fixed=c(sx=.2, sy=.1), nll=2,
                convergence=0)), class="nlr_state_space")
nl_error_decompose(f, process_parameters="sx")
}
