\name{nl_compare}
\alias{nl_compare}
\title{Compare fitted nonlinear models}
\description{Produces a model-comparison table on the same aligned sample. Information criteria are available only for common Gaussian NLS likelihoods with identical weights; other comparisons are not supported in this development version. CV uses shared row, group or future splits and incomplete results cannot be ranked by CV. Failed candidates are retained in an attribute; selection is blocked by default.}
\usage{nl_compare(fits, ..., cv=FALSE, k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE)}
\arguments{
  \item{fits}{An `nlrfit_list`, named list of `nlrfit`, or individual fits.}
  \item{...}{Additional fits when the first argument is a single fit.}
  \item{cv}{Logical; compute K-fold cross-validation.}
  \item{k}{Number of folds.}
  \item{group}{Optional independent-unit column or row-aligned identifiers.}
  \item{seed}{Fold allocation seed.}
  \item{fold_id}{Optional explicit fold assignments shared across candidates.}
  \item{target}{Validation target passed to `nl_cv()`.}
  \item{time}{Time column or vector for future validation.}
  \item{initial}{Initial distinct time count.}
  \item{gap}{Distinct time points excluded before each future block.}
  \item{prespecified}{Declaration of outcome-independent specification and preprocessing.}
  \item{allow_failed}{Explicitly permit a ranking conditional on retained candidates when `nl_fit_many()` recorded failures.}
}
\value{A data frame with fit statistics and ranking quantities.}
\references{
Burnham, K. P. and Anderson, D. R. (2002). Model Selection and Multimodel
Inference: A Practical Information-Theoretic Approach (2nd ed.). Springer.

Hastie, T., Tibshirani, R. and Friedman, J. (2009). The Elements of
Statistical Learning (2nd ed.). Springer.
}
\examples{
# Example 1: okra growth, logistic versus Gompertz, in-sample comparison.
library(nlrFlow)
x <- nl_fit_many(nl_data("okra_growth_means"), "fruit_length", "day_after_flowering",
                 c("logistic", "gompertz"), engine = "nls")
nl_compare(x)

# Example 2: loamy soil fertility, Mitscherlich versus Michaelis-Menten.
library(nlrFlow)
y <- nl_fit_many(subset(nl_data("soil_fertility_p"), soil_class == "Loamy"),
                 "grain_yield_Mg_ha", "P2O5_kg_ha",
                 c("mitscherlich", "michaelis_menten"), engine = "nls")
nl_compare(y)

# Example 3: conventional infiltration, with 3-fold cross-validation.
library(nlrFlow)
z <- nl_fit_many(subset(nl_data("soil_infiltration"), management == "Conventional"),
                 "cumulative_infiltration_mm", "time_min",
                 c("michaelis_menten", "monomolecular"), engine = "nls")
nl_compare(z, cv = TRUE, k = 3)
}
