\name{nl_cv}
\alias{nl_cv}
\title{Target-aware predictive cross-validation}
\description{Refits a recorded nonlinear least-squares procedure using held-out rows, independent groups or strictly future time blocks.}
\usage{nl_cv(object,k=5,seed=20260817,group=NULL,fold_id=NULL,
  target=c("auto","new_row","new_group","future"),time=NULL,
  initial=NULL,gap=0L,prespecified=FALSE)}
\arguments{
  \item{object}{An nlrfit object supported by the recorded NLS refit contract.}
  \item{k}{Number of nonempty test folds or future blocks.}
  \item{seed}{Random seed for fold allocation.}
  \item{group}{Optional independent-unit column or row-aligned identifiers.}
  \item{fold_id}{Optional explicit fold assignments for non-temporal validation.}
  \item{target}{Auto preserves legacy splitting. New row, new group and future specify different deployment targets.}
  \item{time}{Numeric, Date or POSIXct column name or row-aligned vector.}
  \item{initial}{Number of earliest distinct times before the first future test block; defaults to half.}
  \item{gap}{Number of distinct times excluded immediately before each future block.}
  \item{prespecified}{Declaration that choices, preprocessing, starts, available predictors and design do not use held-out outcomes. Not verified automatically.}
}
\value{A list with pooled RMSE and MAE, additional row- and unit-weighted metrics, split membership, fold warnings and failures, target, scope, and row-aligned predictions including initial unscored rows and source identity.}
\details{Training precedes testing for future validation, with ties kept together. The horizon counts distinct time points, not elapsed duration. Future validation cannot simultaneously use group or fold_id. Group validation holds entire units out. Unit-weighted RMSE is the square root of the average within-unit MSE; units are rows, groups or distinct test times according to target. Bias is observed minus predicted. Failed folds suppress aggregate metrics, but initial unscored rows do not count as failures. Range flags compare marginal numeric predictor support only. The estimand is conditional mean point prediction, not latent-state, quantile, random-effect or interval prediction. External preprocessing, model selection, starts and predictor availability require analyst verification.}
\references{
Arlot, S. and Celisse, A. (2010). A survey of cross-validation procedures for
model selection. Statistics Surveys, 4, 40-79.

Roberts, D. R. et al. (2017). Cross-validation strategies for data with
temporal, spatial, hierarchical, or phylogenetic structure. Ecography, 40,
913-929.

Stone, M. (1974). Cross-validatory choice and assessment of statistical
predictions. Journal of the Royal Statistical Society, Series B, 36, 111-147.
}
\examples{
# Example 1: okra Gompertz curve, random-row 3-fold cross-validation.
library(nlrFlow)
f <- nl_fit(data = nl_data("okra_growth_means"), model = "gompertz",
            response = "fruit_length", predictor = "day_after_flowering", engine = "nls")
nl_cv(f, k = 3)

# Example 2: leave-one-unit-out style validation for new groups (synthetic data).
library(nlrFlow)
d <- data.frame(x = rep(1:12, 4), unit = rep(letters[1:4], each = 12))
d$y <- 10 * d$x / (4 + d$x) + 0.1 * sin(seq_len(nrow(d)))
g <- nl_fit(y ~ a * x / (b + x), d, start = list(a = 9, b = 3), engine = "nls")
nl_cv(g, k = 4, group = "unit", target = "new_group", prespecified = TRUE)

# Example 3: future-block validation with a gap (synthetic time series).
library(nlrFlow)
d <- data.frame(t = 1:30)
d$y <- 10 * d$t / (4 + d$t) + 0.1 * sin(d$t)
h <- nl_fit(y ~ a * t / (b + t), d, start = list(a = 9, b = 3), engine = "nls")
nl_cv(h, k = 3, target = "future", time = "t", initial = 12, gap = 1,
      prespecified = TRUE)
}
