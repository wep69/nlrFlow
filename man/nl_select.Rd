\name{nl_select}
\alias{nl_select}
\title{Select the preferred candidate model}
\description{Ranks a fitted candidate set by AICc, AIC, BIC, RMSE, or row/equal-unit cross-validated RMSE or MAE. Selection is a ranking aid and does not replace scientific diagnostics.}
\usage{nl_select(fits, criterion=c("AICc","AIC","BIC","RMSE","CV_RMSE","CV_unit_RMSE","CV_MAE","CV_unit_MAE"), k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE)}
\arguments{
  \item{fits}{An `nlrfit_list` or named list of `nlrfit` objects.}
  \item{criterion}{Ranking criterion.}
  \item{k}{Folds when `criterion = "CV_RMSE"`.}
  \item{group}{Optional independent-unit column or row-aligned identifiers.}
  \item{seed}{Fold allocation seed.}
  \item{fold_id}{Optional explicit row-aligned fold assignments.}
  \item{target}{Validation target passed to `nl_cv()`.}
  \item{time}{Time column or vector for future validation.}
  \item{initial}{Initial distinct time count.}
  \item{gap}{Distinct time points excluded before each future block.}
  \item{prespecified}{Declaration of outcome-independent specification and preprocessing.}
  \item{allow_failed}{Explicitly permit a ranking conditional on retained candidates when `nl_fit_many()` recorded failures.}
}
\value{The selected `nlrfit`, with ranking table in an attribute.}
\references{
Burnham, K. P. and Anderson, D. R. (2002). \emph{Model Selection and
Multimodel Inference: A Practical Information-Theoretic Approach}.
2nd ed. Springer.

Hurvich, C. M. and Tsai, C.-L. (1989). Regression and time series model
selection in small samples. \emph{Biometrika}, 76(2), 297--307.
\doi{10.1093/biomet/76.2.297}

Stone, M. (1974). Cross-validatory choice and assessment of statistical
predictions. \emph{Journal of the Royal Statistical Society: Series B},
36(2), 111--147.
}
\examples{
# Example 1: okra growth, small-sample AICc ranking
library(nlrFlow)
okra <- nl_fit_many(nl_data("okra_growth_means"), "fruit_length",
                    "day_after_flowering", c("logistic", "gompertz"),
                    engine = "nls")
nl_select(okra, "AICc")
# Example 2: soil infiltration (no-till), in-sample RMSE ranking
library(nlrFlow)
soil <- nl_fit_many(subset(nl_data("soil_infiltration"),
                           management == "NoTill"),
                    "cumulative_infiltration_mm", "time_min",
                    c("michaelis_menten", "monomolecular"),
                    engine = "nls")
nl_select(soil, "RMSE")
# Example 3: phosphorus fertility (sandy soil), cross-validated RMSE
library(nlrFlow)
fert <- nl_fit_many(subset(nl_data("soil_fertility_p"),
                           soil_class == "Sandy"),
                    "grain_yield_Mg_ha", "P2O5_kg_ha",
                    c("mitscherlich", "michaelis_menten"),
                    engine = "nls")
nl_select(fert, "CV_RMSE", k = 5, seed = 7)
}
