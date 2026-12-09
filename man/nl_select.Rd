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
\examples{
okra <- nl_fit_many(nl_data("okra_growth_means"),"fruit_length","day_after_flowering",c("logistic","gompertz"),engine="nls");
     nl_select(okra,"AICc")
soil <- nl_fit_many(subset(nl_data("soil_infiltration"),management=="NoTill"),"cumulative_infiltration_mm","time_min",c("michaelis_menten","monomolecular"),engine="nls");
     nl_select(soil,"RMSE")
fert <- nl_fit_many(subset(nl_data("soil_fertility_p"),soil_class=="Sandy"),"grain_yield_Mg_ha","P2O5_kg_ha",c("mitscherlich","michaelis_menten"),engine="nls");
     nl_select(fert,"BIC")
}
