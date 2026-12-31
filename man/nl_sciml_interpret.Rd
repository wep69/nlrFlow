\name{nl_sciml_interpret}
\alias{nl_sciml_interpret}
\title{Interpret sampled SciML trajectories and derivative contributions}
\usage{
nl_sciml_interpret(object, seed_fits = NULL, atol = 1e-8, rtol = 1e-6)
}
\arguments{
\item{object}{Executed nlr_ude, nlr_neural_ode or nlr_pinn result.}
\item{seed_fits}{Optional list of additional fits of the same class with identical saved input data and configuration except distinct seeds.}
\item{atol}{Nonnegative absolute tolerance for decomposition alignment.}
\item{rtol}{Nonnegative relative tolerance below one for decomposition alignment.}
}
\description{Describes sampled prediction errors, UDE derivative contributions and between-seed differences separately by state or depth and partition.}
\details{The signed and absolute derivative integrals use trapezoids of the sampled values within each partition. No interval crossing the training/holdout boundary is integrated. Neural fraction is the absolute neural integral divided by the sum of absolute known and neural integrals; cancellation is one minus the absolute total integral divided by that sum. Undefined ratios are NA for zero denominator or single-time partitions. These are sampled-path descriptors, not counterfactual attributions, uncertainty estimates or causal evidence. Mechanistic baseline RMSE is evaluated only when the backend supplied a baseline. Seed comparisons require saved identical data/configuration except seed and exact prediction identities; they do not verify environment equivalence. Native PINN diagnostics retain their individual units and do not certify accuracy.}
\value{
A list of class \code{nlr_sciml_interpretation}, with the following contents.
List of metrics, contributions, sampled values, seed comparisons, native diagnostics, optimizer status and limitations.}
\references{
Chen, R. T. Q., Rubanova, Y., Bettencourt, J. and Duvenaud, D. K. (2018).
Neural ordinary differential equations. \emph{Advances in Neural
Information Processing Systems}, 31, 6572--6583.

Rackauckas, C. et al. (2020). Universal differential equations for
scientific machine learning. arXiv:2001.04385.

Raissi, M., Perdikaris, P. and Karniadakis, G. E. (2019).
Physics-informed neural networks: A deep learning framework for solving
forward and inverse problems involving nonlinear partial differential
equations. \emph{Journal of Computational Physics}, 378, 686--707.
\doi{10.1016/j.jcp.2018.10.045}
}
\examples{
# Example 1: synthetic UDE derivative decomposition, including cancellation
library(nlrFlow)
p <- data.frame(time = c(0, 1, 4), y_observed = 1:3, y_predicted = 1:3)
d <- data.frame(time = p$time, state = "y", observed = 1:3, fitted = 1:3,
                known = c(2, 2, 2), neural = c(-1, -1, -1),
                total = c(1, 1, 1))
nl_sciml_interpret(structure(list(states = "y", predictions = p,
                                  decomposition = d), class = "nlr_ude"))
# Example 2: synthetic Neural ODE, prediction fit only
library(nlrFlow)
p <- data.frame(time = c(0, 1, 4), y_observed = c(1, 2, 3),
                y_predicted = c(1.1, 1.9, 3.2))
nl_sciml_interpret(structure(list(states = "y", predictions = p),
                             class = "nlr_neural_ode"))
# Example 3: synthetic Richards PINN, depths kept separate
library(nlrFlow)
q <- data.frame(time = rep(0:2, 2), depth = rep(c(10, 30), each = 3),
                observed = .25,
                predicted = c(.24, .25, .26, .21, .22, .23))
nl_sciml_interpret(structure(list(response = "theta", predictions = q),
                             class = "nlr_pinn"))
}
