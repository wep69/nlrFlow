\name{nl_model_average}
\alias{nl_model_average}
\title{Average nonlinear conditional-mean predictions}
\description{Combine comparable converged Gaussian NLS candidates using AICc, AIC, equal weights or convex squared-error stacking on shared held-out predictions. Two-candidate stacking uses an exact segment minimizer; larger systems use projected gradient with pairwise descent and a scaled duality-gap check. Identical predictions can give nonunique weights. Weights are fixed for prediction. Stacking training scores are not external performance estimates.}
\usage{nl_model_average(fits,newdata=NULL,method=c("AICc","AIC","equal","stacking"),k=5,group=NULL,seed=20260817,fold_id=NULL,target=c("auto","new_row","new_group","future"),time=NULL,initial=NULL,gap=0L,prespecified=FALSE,unit_weighting=c("row","unit"),uncertainty=c("between","delta_mixture"),allow_failed=FALSE)}
\arguments{
  \item{fits}{A named list of nlrfit objects or an nlrfit_list.}
  \item{newdata}{Prediction data; defaults to the original sample.}
  \item{method}{Weighting method: AICc, AIC, equal, or stacking.}
  \item{k}{Number of validation folds for stacking.}
  \item{group}{Independent-unit column or vector.}
  \item{seed}{Fold allocation seed.}
  \item{fold_id}{Explicit shared non-temporal fold assignments.}
  \item{target}{Validation target passed to nl_cv.}
  \item{time}{Time column or vector for future validation.}
  \item{initial}{Initial distinct time count.}
  \item{gap}{Distinct time points excluded before each future block.}
  \item{prespecified}{Declaration of outcome-independent procedure.}
  \item{unit_weighting}{For stacking, equal rows or equal held-out units.}
  \item{uncertainty}{Between-model spread only or optional delta-method mixture moments of conditional means.}
  \item{allow_failed}{Explicitly allow combination conditional on retained candidates.}
}
\value{A list with named weights, component predictions, mixture moments, comparison table, optimization evidence and limitations. No confidence or prediction interval is implied.}
\references{
Burnham, K. P. and Anderson, D. R. (2002). \emph{Model Selection and
Multimodel Inference: A Practical Information-Theoretic Approach}, 2nd ed.
Springer.

Yao, Y., Vehtari, A., Simpson, D. and Gelman, A. (2018). Using stacking to
average Bayesian predictive distributions. \emph{Bayesian Analysis}, 13,
917--1007.
}
\examples{
# Example 1: AICc weights for two saturation models
library(nlrFlow)
d <- data.frame(x = 1:30); d$y <- 10 * d$x / (4 + d$x) + 0.1 * sin(d$x)
a <- nl_fit(y ~ a * x / (b + x), d, start = list(a = 9, b = 3), engine = "nls")
b <- nl_fit(y ~ a * x / (b + x) + c0, d, start = list(a = 9, b = 3, c0 = 0.1), engine = "nls")
nl_model_average(list(a = a, b = b), method = "AICc")$weights
# Example 2: equal weights and delta-mixture uncertainty at new doses
library(nlrFlow)
d2 <- data.frame(dose = rep(1:15, 3), plot = rep(1:3, each = 15))
d2$y <- 8 * d2$dose / (3 + d2$dose) + 0.15 * cos(seq_len(nrow(d2)))
c1 <- nl_fit(y ~ a * dose / (b + dose), d2, start = list(a = 8, b = 3), engine = "nls")
c2 <- nl_fit(y ~ a * dose / (b + dose) + c0, d2, start = list(a = 8, b = 3, c0 = 0.1), engine = "nls")
nl_model_average(list(c1 = c1, c2 = c2), newdata = data.frame(dose = c(3, 9)),
                 method = "equal", uncertainty = "delta_mixture")$predictions
# Example 3: stacking with future (time-ordered) validation folds
library(nlrFlow)
d3 <- data.frame(t = 1:36); d3$y <- 12 * (1 - exp(-0.13 * d3$t)) + 0.1 * sin(d3$t)
h1 <- nl_fit(y ~ a * (1 - exp(-b * t)), d3, start = list(a = 11, b = 0.12), engine = "nls")
h2 <- nl_fit(y ~ a * (1 - exp(-b * t)) + c0, d3, start = list(a = 11, b = 0.12, c0 = 0.1), engine = "nls")
nl_model_average(list(h1 = h1, h2 = h2), method = "stacking", k = 3,
                 target = "future", time = "t", prespecified = TRUE)$weights
}
