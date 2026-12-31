#' Select the preferred candidate model
#'
#' Ranks a fitted candidate set by AICc, AIC, BIC, RMSE, or row/equal-unit cross-validated RMSE or MAE. Selection is a ranking aid and does not replace scientific diagnostics.
#' @param fits An `nlrfit_list` or named list of `nlrfit` objects.
#' @param criterion Ranking criterion.
#' @param k Folds when `criterion = "CV_RMSE"`.
#' @param group Optional independent-unit column or row-aligned identifiers.
#' @param seed Fold allocation seed.
#' @param fold_id Optional explicit row-aligned fold assignments.
#' @param target Validation target passed to `nl_cv()`.
#' @param time Time column or vector for future validation.
#' @param initial Initial distinct time count.
#' @param gap Distinct time points excluded before each future block.
#' @param prespecified Declaration of outcome-independent specification and preprocessing.
#' @param allow_failed Explicitly permit a ranking conditional on retained candidates when `nl_fit_many()` recorded failures.
#' @return The selected `nlrfit`, with ranking table in an attribute.
#' @references
#' Burnham, K. P. and Anderson, D. R. (2002). \emph{Model Selection and
#' Multimodel Inference: A Practical Information-Theoretic Approach}.
#' 2nd ed. Springer.
#'
#' Hurvich, C. M. and Tsai, C.-L. (1989). Regression and time series model
#' selection in small samples. \emph{Biometrika}, 76(2), 297--307.
#' \doi{10.1093/biomet/76.2.297}
#'
#' Stone, M. (1974). Cross-validatory choice and assessment of statistical
#' predictions. \emph{Journal of the Royal Statistical Society: Series B},
#' 36(2), 111--147.
#' @examples
#' # Example 1: okra growth, small-sample AICc ranking
#' library(nlrFlow)
#' okra <- nl_fit_many(nl_data("okra_growth_means"), "fruit_length",
#'                     "day_after_flowering", c("logistic", "gompertz"),
#'                     engine = "nls")
#' nl_select(okra, "AICc")
#' # Example 2: soil infiltration (no-till), in-sample RMSE ranking
#' library(nlrFlow)
#' soil <- nl_fit_many(subset(nl_data("soil_infiltration"),
#'                            management == "NoTill"),
#'                     "cumulative_infiltration_mm", "time_min",
#'                     c("michaelis_menten", "monomolecular"),
#'                     engine = "nls")
#' nl_select(soil, "RMSE")
#' # Example 3: phosphorus fertility (sandy soil), cross-validated RMSE
#' library(nlrFlow)
#' fert <- nl_fit_many(subset(nl_data("soil_fertility_p"),
#'                            soil_class == "Sandy"),
#'                     "grain_yield_Mg_ha", "P2O5_kg_ha",
#'                     c("mitscherlich", "michaelis_menten"),
#'                     engine = "nls")
#' nl_select(fert, "CV_RMSE", k = 5, seed = 7)
#' @export
nl_select <- function(fits, criterion=c("AICc","AIC","BIC","RMSE","CV_RMSE","CV_unit_RMSE","CV_MAE","CV_unit_MAE"), k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE) {
  criterion<-match.arg(criterion)
  target<-match.arg(target)
  tab<-nl_compare(fits,cv=startsWith(criterion,"CV_"),k=k,group=group,seed=seed,fold_id=fold_id,target=target,time=time,initial=initial,gap=gap,prespecified=prespecified,allow_failed=allow_failed)
  if(!isTRUE(attr(tab,"selection_allowed"))) stop("Candidate failures: no partial ranking; inspect nl_compare() or explicitly allow retained-set selection.",call.=FALSE)
  if (!criterion %in% names(tab) || any(!is.finite(tab[[criterion]])))
    stop("Criterion unavailable for at least one candidate; no partial ranking.",call.=FALSE)
  i<-which.min(tab[[criterion]]); fs<-if(inherits(fits,"nlrfit_list")) fits$fits else if(inherits(fits,"nlrfit")) list(fits) else fits
  out<-fs[[tab$candidate_index[i]]]; attr(out,"selection_table")<-tab; out
}
#' Compare fitted nonlinear models
#'
#' Produces a model-comparison table on the same aligned sample. Information criteria are available only for common Gaussian NLS likelihoods with identical weights; other comparisons are not supported in this development version. CV uses shared row, group or future splits and incomplete results cannot be ranked by CV. Failed candidates are retained in an attribute; selection is blocked by default.
#' @param fits An `nlrfit_list`, named list of `nlrfit`, or individual fits.
#' @param ... Additional fits when the first argument is a single fit.
#' @param cv Logical; compute K-fold cross-validation.
#' @param k Number of folds.
#' @param group Optional independent-unit column or row-aligned identifiers.
#' @param seed Fold allocation seed.
#' @param fold_id Optional explicit fold assignments shared across candidates.
#' @param target Validation target passed to `nl_cv()`.
#' @param time Time column or vector for future validation.
#' @param initial Initial distinct time count.
#' @param gap Distinct time points excluded before each future block.
#' @param prespecified Declaration of outcome-independent specification and preprocessing.
#' @param allow_failed Explicitly permit a ranking conditional on retained candidates when `nl_fit_many()` recorded failures.
#' @return A data frame with fit statistics and ranking quantities.
#' @references
#' Burnham, K. P. and Anderson, D. R. (2002). Model Selection and Multimodel
#' Inference: A Practical Information-Theoretic Approach (2nd ed.). Springer.
#'
#' Hastie, T., Tibshirani, R. and Friedman, J. (2009). The Elements of
#' Statistical Learning (2nd ed.). Springer.
#' @examples
#' # Example 1: okra growth, logistic versus Gompertz, in-sample comparison.
#' library(nlrFlow)
#' x <- nl_fit_many(nl_data("okra_growth_means"), "fruit_length", "day_after_flowering",
#'                  c("logistic", "gompertz"), engine = "nls")
#' nl_compare(x)
#'
#' # Example 2: loamy soil fertility, Mitscherlich versus Michaelis-Menten.
#' library(nlrFlow)
#' y <- nl_fit_many(subset(nl_data("soil_fertility_p"), soil_class == "Loamy"),
#'                  "grain_yield_Mg_ha", "P2O5_kg_ha",
#'                  c("mitscherlich", "michaelis_menten"), engine = "nls")
#' nl_compare(y)
#'
#' # Example 3: conventional infiltration, with 3-fold cross-validation.
#' library(nlrFlow)
#' z <- nl_fit_many(subset(nl_data("soil_infiltration"), management == "Conventional"),
#'                  "cumulative_infiltration_mm", "time_min",
#'                  c("michaelis_menten", "monomolecular"), engine = "nls")
#' nl_compare(z, cv = TRUE, k = 3)
#' @export
nl_compare <- function(fits, ..., cv=FALSE, k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE) {
  target<-match.arg(target)
  for(flag in list(cv,prespecified,allow_failed)) if(!is.logical(flag)||length(flag)!=1L||is.na(flag)) stop("Invalid logical comparison option.",call.=FALSE)
  dots<-list(...)
  fs<-if(inherits(fits,"nlrfit_list")) fits$fits else if(inherits(fits,"nlrfit")) c(list(fits),dots) else fits
  failures<-if(inherits(fits,"nlrfit_list")) fits$failures else list()
  allowed<-!length(failures)||allow_failed
  if(!is.list(fs) || !length(fs) || !all(vapply(fs,inherits,logical(1),"nlrfit"))) stop("Supply a nonempty list of nlrfit objects.",call.=FALSE)
  if(!inherits(fits,"nlrfit") && length(dots)) stop("Additional fits require a single first fit.",call.=FALSE)
  nm<-names(fs); if(is.null(nm) || anyNA(nm) || any(!nzchar(nm))) nm<-paste0("model",seq_along(fs))
  if(anyDuplicated(nm)) stop("Candidate names must be unique.",call.=FALSE)
  if(any(vapply(fs,function(z) identical(z$engine,"brms"),logical(1)))) stop("Use nl_bayes_compare() for Bayesian fits.",call.=FALSE)
  y <- .nl_validation_response(fs[[1L]])
  for(o in fs) .nl_same_sample(fs[[1L]],o)
  ic_ok <- all(vapply(fs,.nl_gaussian_nls,logical(1))) && all(vapply(fs,function(o) identical(.nl_comparison_weights(o),.nl_comparison_weights(fs[[1L]])),logical(1)))
  plan <- if(cv) .nl_cv_plan(fs[[1L]]$data,k,seed,group,fold_id,target,time,initial,gap) else NULL
  folds <- if(cv) plan$fold else NULL
  cv_results <- if(cv) lapply(fs,function(o) nl_cv(o,k=k,seed=seed,group=group,fold_id=if(plan$target=="future") NULL else folds,target=target,time=time,initial=initial,gap=gap,prespecified=prespecified)) else NULL
  if(cv) {
    names(cv_results)<-nm
    ref<-cv_results[[1L]]
    if(!all(vapply(cv_results,function(z) identical(z$fold_id,ref$fold_id)&&identical(z$splits,ref$splits)&&identical(z$oof$unit,ref$oof$unit),logical(1)))) stop("Shared validation plans disagree.",call.=FALSE)
  }
  rows<-lapply(seq_along(fs),function(i) {
    o<-fs[[i]]; response<-as.character(o$formula[[2L]])
    if(response %in% all.vars(o$formula[[3L]])) stop("Response occurs on predictor side; comparison blocked.",call.=FALSE)
    pred<-.nl_validation_predict(o,o$data[,setdiff(names(o$data),response),drop=FALSE]); err<-.nl_cv_metrics(y-pred,seq_along(y))
    ic<-if(ic_ok) .nl_information(o) else c(AIC=NA_real_,AICc=NA_real_,BIC=NA_real_,likelihood_df=NA_real_)
    cvv<-if(cv) cv_results[[i]] else NULL
    data.frame(model=nm[i],candidate_index=i,engine=o$engine,likelihood_based=ic_ok,
      k=length(coef(o)),likelihood_df=unname(ic["likelihood_df"]),AIC=unname(ic["AIC"]),AICc=unname(ic["AICc"]),BIC=unname(ic["BIC"]),RMSE=unname(err["RMSE"]),MAE=unname(err["MAE"]),CV_RMSE=if(is.null(cvv)) NA_real_ else cvv$RMSE,
      CV_MAE=if(is.null(cvv)) NA_real_ else cvv$MAE, CV_unit_RMSE=if(is.null(cvv)) NA_real_ else unname(cvv$metrics["unit_RMSE"]),
      CV_unit_MAE=if(is.null(cvv)) NA_real_ else unname(cvv$metrics["unit_MAE"]),
      CV_status=if(is.null(cvv)) "not_requested" else cvv$status,
      CV_scope=if(is.null(cvv)) NA_character_ else cvv$scope,stringsAsFactors=FALSE)
  })
  tab<-do.call(rbind,rows); tab$delta_AICc<-tab$Akaike_weight<-NA_real_
  if(allowed && all(is.finite(tab$AICc))) {d<-tab$AICc-min(tab$AICc); w<-exp(-.5*d); tab$delta_AICc<-d;tab$Akaike_weight<-w/sum(w)}
  if(allowed) tab<-tab[order(tab$AICc,tab$RMSE,na.last=TRUE),,drop=FALSE]
  attr(tab,"selection_allowed")<-allowed
  attr(tab,"candidate_failures")<-failures
  attr(tab,"candidate_scope")<-if(length(failures)) "retained candidates only; failures recorded" else "supplied candidates"
  attr(tab,"cv_results")<-cv_results
  attr(tab,"cv_target")<-if(cv) plan$target else NULL
  attr(tab,"note")<-if(ic_ok) "Gaussian NLS likelihoods with common weights; confirm independence and variance assumptions." else "Information criteria suppressed: no common verified Gaussian NLS likelihood/weights contract."
  attr(tab,"fold_id")<-folds
  tab
}
#' Likelihood-ratio test for explicitly nested models
#'
#' Performs an approximate nonlinear F test (default) or asymptotic Gaussian likelihood-ratio test after the user explicitly declares mathematical nesting. Both require regular interior parameter values and compatible Gaussian NLS likelihoods.
#' @param reduced Reduced `nlrfit`.
#' @param full Full `nlrfit`.
#' @param nested Must be explicitly set to `TRUE`; otherwise the test is blocked.
#' @param test Approximate nonlinear F test or asymptotic Gaussian likelihood-ratio test.
#' @return A data frame with statistic, degrees of freedom and p-value.
#' @references
#' Bates DM, Watts DG (1988) Nonlinear Regression Analysis and Its
#' Applications. Wiley. doi:10.1002/9780470316757. Self SG, Liang KY (1987)
#' Asymptotic Properties of Maximum Likelihood Estimators and Likelihood
#' Ratio Tests Under Nonstandard Conditions. Journal of the American
#' Statistical Association 82(398):605-610.
#' @examples
#' # Example 1: fertilizer response, zero versus free baseline, F test
#' library(nlrFlow)
#' x <- rep(1:20, 2)
#' d <- data.frame(x=x, y=10*x/(4+x) + .1*sin(seq_along(x)))
#' f0 <- nl_fit(y ~ a*x/(b+x), d, list(a=9, b=3), engine="nls")
#' f1 <- nl_fit(y ~ a*x/(b+x) + c0, d, list(a=9, b=3, c0=.1), engine="nls")
#' nl_lrt(f0, f1, nested=TRUE, test="F")
#' # Example 2: physiological recovery, nested baseline, likelihood-ratio
#' # test
#' library(nlrFlow)
#' x <- 1:40
#' d <- data.frame(x=x, y=8*(1-exp(-.2*x)) + .3 + .1*cos(x))
#' g0 <- nl_fit(y ~ a*(1-exp(-k*x)), d, list(a=8, k=.2), engine="nls")
#' g1 <- nl_fit(y ~ a*(1-exp(-k*x)) + c0, d, list(a=8, k=.2, c0=.1),
#'              engine="nls")
#' nl_lrt(g0, g1, nested=TRUE, test="LRT")
#' # Example 3: negative control, equal-dimensional models are not a valid
#' # nested test and must error
#' library(nlrFlow)
#' x <- rep(1:20, 2)
#' d <- data.frame(x=x, y=10*x/(4+x) + .1*sin(seq_along(x)))
#' f0 <- nl_fit(y ~ a*x/(b+x), d, list(a=9, b=3), engine="nls")
#' err <- try(nl_lrt(f0, f0, nested=TRUE), silent=TRUE)
#' stopifnot(inherits(err, "try-error"))
#' @export
nl_lrt <- function(reduced, full, nested=FALSE, test=c("F","LRT")) {
  if(!isTRUE(nested)) stop("LRT blocked: explicitly establish mathematical nesting first.",call.=FALSE)
  test<-match.arg(test); .nl_same_sample(reduced,full)
  if(!.nl_gaussian_nls(reduced) || !.nl_gaussian_nls(full) ||
     !identical(.nl_comparison_weights(reduced),.nl_comparison_weights(full)))
    stop("Nested tests require a common Gaussian NLS likelihood and identical weights.",call.=FALSE)
  for(o in list(reduced,full)) if(any(is.finite(c(o$fit_spec$args$lower,o$fit_spec$args$upper))))
    stop("Bounded parameter tests require a dedicated reference distribution.",call.=FALSE)
  p0<-length(coef(reduced)); p1<-length(coef(full)); n<-nrow(full$data); q<-p1-p0
  if(q<=0 || n<=p1) stop("Full model must have more parameters and positive residual degrees of freedom.",call.=FALSE)
  rss0<-stats::deviance(reduced$fit); rss1<-stats::deviance(full$fit)
  if(any(!is.finite(c(rss0,rss1))) || rss1<=0 || rss0<rss1-1e-8*max(rss0,rss1)) stop("Inconsistent nested residual sums of squares.",call.=FALSE)
  stat<-if(test=="F") max(0,rss0-rss1)/q/(rss1/(n-p1)) else max(0,2*(as.numeric(stats::logLik(full$fit))-as.numeric(stats::logLik(reduced$fit))))
  prob<-if(test=="F") stats::pf(stat,q,n-p1,lower.tail=FALSE) else stats::pchisq(stat,q,lower.tail=FALSE)
  out<-data.frame(test=test,statistic=stat,df=q,df_residual=n-p1,p_value=prob)
  attr(out,"note")<-"Approximate nonlinear test; nesting, regularity, independence and variance assumptions require analyst verification."
  out
}
#' Target-aware predictive cross-validation
#'
#' Refits a prespecified nonlinear point-prediction procedure using held-out rows, independent groups or strictly future time blocks.
#' @param object An `nlrfit` object supported by the recorded NLS refit contract.
#' @param k Number of nonempty test folds or future blocks.
#' @param seed Random seed for fold allocation.
#' @param group Optional independent-unit column or row-aligned identifiers.
#' @param fold_id Optional explicit row-aligned fold assignments for non-temporal validation.
#' @param target `auto` preserves legacy row/group splitting; `new_row`, `new_group`, or `future` specify the deployment target.
#' @param time Numeric, Date or POSIXct column name or row-aligned vector for future validation.
#' @param initial Number of distinct earliest times reserved before the first future test block (default half).
#' @param gap Number of distinct time points excluded immediately before each future test block.
#' @param prespecified Logical declaration that model choices, preprocessing, starts, predictor availability and evaluation design do not use held-out outcomes. Not verified automatically.
#' @return A list with split membership, fold and aggregate errors, equal-unit metrics, out-of-fold predictions, support flags, failure ledger and target scope.
#' @details Refitting requires a current fit specification and confirmed convergence. Failed test folds make aggregate errors unavailable. Future blocks never train on equal or later times; the initial window is not scored. Unit weighting averages within unit before aggregation. Bias is observed minus predicted. Marginal range flags are not joint-support diagnostics. External selection and preprocessing can leak information. This is conditional mean point-prediction assessment, not predictive interval coverage, quantile scoring or validation of latent states or random-effect predictions.
#' @references
#' Arlot, S. and Celisse, A. (2010). A survey of cross-validation procedures for
#' model selection. Statistics Surveys, 4, 40-79.
#'
#' Roberts, D. R. et al. (2017). Cross-validation strategies for data with
#' temporal, spatial, hierarchical, or phylogenetic structure. Ecography, 40,
#' 913-929.
#'
#' Stone, M. (1974). Cross-validatory choice and assessment of statistical
#' predictions. Journal of the Royal Statistical Society, Series B, 36, 111-147.
#' @examples
#' # Example 1: okra Gompertz curve, random-row 3-fold cross-validation.
#' library(nlrFlow)
#' f <- nl_fit(data = nl_data("okra_growth_means"), model = "gompertz",
#'             response = "fruit_length", predictor = "day_after_flowering", engine = "nls")
#' nl_cv(f, k = 3)
#'
#' # Example 2: leave-one-unit-out style validation for new groups (synthetic data).
#' library(nlrFlow)
#' d <- data.frame(x = rep(1:12, 4), unit = rep(letters[1:4], each = 12))
#' d$y <- 10 * d$x / (4 + d$x) + 0.1 * sin(seq_len(nrow(d)))
#' g <- nl_fit(y ~ a * x / (b + x), d, start = list(a = 9, b = 3), engine = "nls")
#' nl_cv(g, k = 4, group = "unit", target = "new_group", prespecified = TRUE)
#'
#' # Example 3: future-block validation with a gap (synthetic time series).
#' library(nlrFlow)
#' d <- data.frame(t = 1:30)
#' d$y <- 10 * d$t / (4 + d$t) + 0.1 * sin(d$t)
#' h <- nl_fit(y ~ a * t / (b + t), d, start = list(a = 9, b = 3), engine = "nls")
#' nl_cv(h, k = 3, target = "future", time = "t", initial = 12, gap = 1,
#'       prespecified = TRUE)
#' @export
nl_cv <- function(object,k=5,seed=20260817,group=NULL,fold_id=NULL,
                  target=c("auto","new_row","new_group","future"),time=NULL,initial=NULL,gap=0L,prespecified=FALSE) {
  target <- match.arg(target)
  if(!is.logical(prespecified)||length(prespecified)!=1L||is.na(prespecified)) stop("prespecified must be TRUE or FALSE.",call.=FALSE)
  y <- .nl_validation_response(object); n <- length(y)
  if(!.nl_gaussian_nls(object)) stop("Target-aware CV currently requires a recorded Gaussian NLS fit; other estimands need dedicated adapters.",call.=FALSE)
  response <- as.character(object$formula[[2L]])
  if(response %in% all.vars(object$formula[[3L]])) stop("Response occurs on the predictor side; target leakage cannot be excluded.",call.=FALSE)
  if(is.character(group)&&length(group)==1L&&identical(group,response)) stop("Response cannot define validation groups.",call.=FALSE)
  if(is.character(time)&&length(time)==1L&&identical(time,response)) stop("Response cannot define validation time.",call.=FALSE)
  plan <- .nl_cv_plan(object$data,k,seed,group,fold_id,target,time,initial,gap)
  fold <- plan$fold; scored <- which(fold>0L)
  pred <- rep(NA_real_,n); outside <- rep(NA,n); res <- vector("list",k)
  for(i in seq_len(k)) {
    sp <- plan$splits[[i]]; tr <- sp$train; te <- sp$test; warnings <- character()
    z <- tryCatch(withCallingHandlers({
      fit <- .nl_validation_refit(object,tr)
      # Do not supply the held-out response column to prediction.
      nd <- object$data[te,setdiff(names(object$data),response),drop=FALSE]
      p <- .nl_validation_predict(fit,nd)
      m <- .nl_cv_metrics(y[te]-p,plan$unit[te])
      list(pred=p,metrics=m,support=.nl_cv_support(object,object$data[tr,,drop=FALSE],nd),
           warnings=fit$fit_status$warnings)
    },warning=function(w){warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")}),error=function(e)e)
    bad <- inherits(z,"error")
    if(!bad) {pred[te] <- z$pred; outside[te] <- z$support; warnings <- unique(c(warnings,z$warnings))}
    met <- if(bad) rep(NA_real_,6) else unname(z$metrics)
    res[[i]] <- data.frame(fold=i,n=length(te),RMSE=met[1],MAE=met[2],failure=if(bad) conditionMessage(z) else NA_character_,
      n_train=length(tr),n_test_units=length(unique(plan$unit[te])),n_gap=length(sp$gap),Bias=met[3],unit_RMSE=met[4],unit_MAE=met[5],unit_Bias=met[6],warnings=paste(warnings,collapse=" | "))
  }
  tab <- do.call(rbind,res); complete <- all(is.finite(pred[scored]))
  met <- if(complete) .nl_cv_metrics(y[scored]-pred[scored],plan$unit[scored]) else setNames(rep(NA_real_,6),c("RMSE","MAE","Bias","unit_RMSE","unit_MAE","unit_Bias"))
  oof <- data.frame(row=seq_len(n),fold=fold,observed=y,predicted=pred,unit=plan$unit_label,scored=fold>0L,
    horizon=plan$horizon,outside_training_range=outside,root_row_id=object$provenance$lineage$root_row_id)
  if(!is.null(plan$time)) oof$time <- plan$time
  list(folds=tab,RMSE=unname(met["RMSE"]),MAE=unname(met["MAE"]),seed=seed,oof=oof,fold_id=fold,
       parent_fit_id=object$provenance$fit_id,n_predicted=sum(is.finite(pred)),n_total=n,status=if(complete) "complete" else "incomplete",
       target=plan$target,estimand="conditional mean point prediction",metrics=met,splits=plan$splits,n_scored=length(scored),n_unscored=n-length(scored),
       initial=plan$initial,gap=plan$gap,prespecified=prespecified,scope=if(prespecified) "declared prespecified; external leakage and deployment assumptions not verified" else "exploratory; external selection or preprocessing may leak information",
       unit_weighting=if(plan$target=="future") "equal distinct test times" else if(plan$target=="new_group") "equal held-out groups" else "equal rows",
       note="Conditional on supplied model specification and available predictors; no claim of independent external test performance or interval coverage. Future horizon counts distinct time points, not elapsed duration.")
}
#' Confidence intervals for nonlinear model parameters
#'
#' Computes Wald, profile-likelihood, bootstrap, or Bayesian posterior intervals where supported.
#' @param object An `nlrfit` object.
#' @param method `wald`, `profile`, `bootstrap`, or `posterior`. For `brms` fits, omission defaults to `posterior`.
#' @param level Confidence level.
#' @param boot Optional `nlrboot` object for bootstrap intervals.
#' @param bootstrap_interval Bootstrap interval type: `percentile`, `basic`, `bca`, or `studentized`.
#' @param covariance Covariance type for Wald only: `model`, `HC0` to `HC3`, `CR0`, or `CR1`.
#' @param cluster Column name of independent cluster identifiers, for CR covariance only.
#' @param profile_grid Optional named list of coefficient grids for separate Gaussian LR profiles (method='profile'). Endpoints are linearly interpolated within grid brackets; incomplete endpoints are NA.
#' @return A data frame of parameter intervals.
#' @details Classical intervals currently require converged fixed-effect NLS-compatible fits. Wald rejects nonfinite endpoints and invalid standard errors without method substitution. Wald uses a t quantile (local approximation); model/HC methods use residual df and CR methods use G-1 df. Sandwich methods use Gauss-Newton bread and do not certify interval coverage. Profile failure is explicit. Bootstrap percentile and basic intervals use type-7 empirical quantiles. BCa requires complete case or whole-cluster refits and delete-unit jackknife, including confirmed complete DBC with one independent unit per block. DBC block keys are reconstructed from the declared block columns (including composite keys); the sampling and declared resampling partitions must both match the whole-block partition. At least five independent units and ten valid bootstrap draws are required; all draws and delete-unit refits must be valid. Multistage and stratified BCa are not supported. Studentized intervals replay retained plans for independent-row case, residual or parametric bootstrap and use model-based local standard errors; explicit inverse-variance weights when weighted. Results include tail resolution, usable draws and failure diagnostics. No automatic method substitution. Bootstrap intervals are conditional on valid replicates.
#' @details Restricted NLME fits use native fixed-effect covariance and approximate normal Wald intervals, not uncertainty of individual coefficients. Restricted GNLS fits support model-based plug-in Wald intervals only; estimated variance and correlation parameters are not propagated.
#' @references
#' Bates, D. M. and Watts, D. G. (1988). Nonlinear Regression Analysis and Its
#' Applications. Wiley.
#'
#' Venzon, D. J. and Moolgavkar, S. H. (1988). A method for computing
#' profile-likelihood-based confidence intervals. Applied Statistics, 37,
#' 87-94.
#' @examples
#' # Example 1: Wald intervals for okra Gompertz growth parameters.
#' library(nlrFlow)
#' f <- nl_fit(data = nl_data("okra_growth_means"), model = "gompertz",
#'             response = "fruit_length", predictor = "day_after_flowering", engine = "nls")
#' nl_confint(f, "wald")
#'
#' # Example 2: profile-likelihood intervals for a synthetic saturating soil response.
#' library(nlrFlow)
#' x <- rep(1:20, 2)
#' d <- data.frame(x = x, y = 8 * x / (3 + x) + 0.1 * sin(seq_along(x)))
#' g <- nl_fit(y ~ a * x / (b + x), d, list(a = 7, b = 2), engine = "nls")
#' nl_confint(g, "profile")
#'
#' # Example 3: case-bootstrap percentile intervals (synthetic independent endpoints).
#' library(nlrFlow)
#' set.seed(72)
#' x <- rep(1:20, each = 3)
#' d <- data.frame(x = x, y = 7 * (1 - exp(-0.2 * x)) + rnorm(length(x), 0, 0.15))
#' h <- nl_fit(y ~ a * (1 - exp(-k * x)), d, list(a = 7, k = 0.15), engine = "nls")
#' b <- nl_boot(h, R = 100, type = "case", seed = 1)
#' nl_confint(h, "bootstrap", boot = b, bootstrap_interval = "percentile")
#' @export
nl_confint <- function(object,method=c("wald","profile","bootstrap","posterior"),level=.95,boot=NULL,bootstrap_interval=c("percentile","bca","basic","studentized"),
                       covariance=c("model","HC0","HC1","HC2","HC3","CR0","CR1"),cluster=NULL,profile_grid=NULL) {
  if(missing(method) && inherits(object,"nlrfit") && identical(object$engine,"brms")) method <- "posterior"
  method<-match.arg(method); bootstrap_interval<-match.arg(bootstrap_interval); .nl_level(level); alpha<-1-level
  covariance <- match.arg(covariance)
  if(method!="wald" && (covariance!="model"||!is.null(cluster)))
    stop("covariance and cluster are available only for Wald intervals.",call.=FALSE)
  if(!is.null(profile_grid)&&method!="profile") stop("profile_grid requires method=profile.",call.=FALSE)
  if(method=="posterior") {
    if(!inherits(object,"nlrfit") || !identical(object$engine,"brms")) stop("posterior intervals require an nlrFlow brms fit.",call.=FALSE)
    .nl_validate_nlrfit(object)
    .nl_require("brms","Bayesian posterior intervals")
    ps <- brms::posterior_summary(object$fit, probs=c(alpha/2,1-alpha/2), robust=TRUE)
    keep <- grepl("^b_",rownames(ps))
    if(!any(keep)) keep <- rep(TRUE,nrow(ps))
    ps <- ps[keep,,drop=FALSE]
    return(data.frame(parameter=rownames(ps),estimate=ps[,1],uncertainty=ps[,2],lower=ps[,3],upper=ps[,4],method="posterior-median",row.names=NULL,check.names=FALSE))
  }
  if(method=="bootstrap"&&!is.null(object$design)) {
    .nl_refit_preflight(object,allow_design=TRUE)
  } else if(method!="wald") .nl_nls_uncertainty(object) else .nl_require_design_adapter(object)
  if(identical(object$engine,"nlme")) {
    if(method!="wald"||!is.null(boot)) stop("NLME supports only fixed-effect native Wald approximation.",call.=FALSE)
    cv <- .nl_mixed_report(object,covariance,cluster); b <- cv$fixed_effects; se <- sqrt(diag(cv$matrix)); q <- stats::qnorm(1-alpha/2)
    ci <- .nl_wald_endpoints(b,se,q)
    return(data.frame(parameter=names(b),estimate=unname(b),se=unname(se),lower=ci$lower,upper=ci$upper,method="NLME native fixed-effect Wald normal",row.names=NULL))
  }
  cf <- .nl_coef(object)
  if(method=="bootstrap") {
    if(is.null(boot)) stop("Supply boot= from nl_boot().",call.=FALSE)
    B <- .nl_boot_draws(object,boot)
    return(.nl_boot_parameter_intervals(object,boot,B,cf,bootstrap_interval,level))
  }
  if(method=="profile") {
    if(!is.null(profile_grid)) {
      if(!is.list(profile_grid)||!length(profile_grid)||is.null(names(profile_grid))||anyNA(names(profile_grid))||anyDuplicated(names(profile_grid))||!all(names(profile_grid)%in%names(cf)))
        stop("profile_grid must name fitted coefficients.",call.=FALSE)
      reports <- lapply(names(profile_grid),function(nm) .nl_profile_grid(object,profile_grid[nm],level))
      names(reports) <- names(profile_grid)
      bounds <- lapply(reports,.nl_profile_interval)
      tab <- data.frame(parameter=names(reports),estimate=unname(cf[names(reports)]),lower=vapply(bounds,function(z)z$lower,numeric(1)),upper=vapply(bounds,function(z)z$upper,numeric(1)),method="profile-LR-grid",status=vapply(bounds,function(z)z$status,character(1)),row.names=NULL)
      attr(tab,"profiles") <- reports; attr(tab,"brackets") <- bounds; return(tab)
    }
    # Apply the same regular Gaussian baseline gate to the native path.
    .nl_profile_context(object)
    # No silent Wald fallback (including the default confint dispatch).
    profile_method <- utils::getS3method("confint","nls",optional=TRUE)
    if(is.null(profile_method) && requireNamespace("MASS",quietly=TRUE)) profile_method <- utils::getS3method("confint","nls",optional=TRUE)
    if(is.null(profile_method)) stop("Profile confidence method unavailable; install MASS if required by your R version.",call.=FALSE)
    ci <- tryCatch(profile_method(object$fit,level=level),error=function(e) stop("Profile interval failed: ",conditionMessage(e),call.=FALSE))
    if(!is.matrix(ci) || ncol(ci)!=2L || !setequal(rownames(ci),names(cf)) || any(!is.finite(ci))) stop("Incomplete profile intervals; no Wald substitution performed.",call.=FALSE)
    return(data.frame(parameter=rownames(ci),estimate=cf[rownames(ci)],lower=ci[,1],upper=ci[,2],method="profile",row.names=NULL))
  }
  cv <- if(identical(object$engine,"gnls")) .nl_gnls_report(object,covariance,cluster) else .nl_covariance_report(object,covariance,cluster)
  se <- sqrt(diag(cv$matrix)); df <- cv$reference_df
  if(any(!is.finite(se)|se<=0)) stop("Nonpositive standard errors; Wald intervals unavailable.",call.=FALSE)
  if(length(df)!=1L || !is.finite(df) || df<=0) stop("Positive residual degrees of freedom required.",call.=FALSE)
  q <- stats::qt(1-alpha/2,df)
  ci <- .nl_wald_endpoints(cf,se,q)
  data.frame(parameter=names(cf),estimate=unname(cf),se=unname(se),lower=ci$lower,upper=ci$upper,method="wald",df=df,covariance=covariance,row.names=NULL)
}

#' Joint nonlinear parameter confidence region
#'
#' Samples Beale's unlinearized joint parameter confidence region through
#' `nlstools::nlsConfRegions`. This complements marginal Wald/profile/bootstrap
#' intervals by visualizing joint parameter uncertainty and non-elliptical geometry.
#' @param object An `nlrfit` backed by an `nls`-compatible fit.
#' @param n Number of accepted/candidate points requested from the backend confidence-region sampler.
#' @param expansion Expansion factor of the parameter hypercube used by `nlstools`.
#' @return An `nlsConfRegions` object from `nlstools`.
#' @references
#' Bates, D. M. and Watts, D. G. (1988). Nonlinear Regression Analysis and Its
#' Applications. Wiley.
#'
#' Beale, E. M. L. (1960). Confidence regions in non-linear estimation. Journal
#' of the Royal Statistical Society, Series B, 22, 41-88.
#' @examples
#' # Example 1: okra Gompertz joint region (nlstools required for the sampler).
#' library(nlrFlow)
#' f <- nl_fit(data = nl_data("okra_growth_means"), model = "gompertz",
#'             response = "fruit_length", predictor = "day_after_flowering", engine = "nls")
#' \dontrun{
#' nl_confregion(f, n = 500)
#' }
#'
#' # Example 2: loamy-soil Mitscherlich joint region (nlstools required).
#' library(nlrFlow)
#' f <- nl_fit(data = subset(nl_data("soil_fertility_p"), soil_class == "Loamy"),
#'             model = "mitscherlich", response = "grain_yield_Mg_ha",
#'             predictor = "P2O5_kg_ha", engine = "nls")
#' \dontrun{
#' nl_confregion(f, n = 500)
#' }
#'
#' # Example 3: well-watered light-response joint region (nlstools required).
#' library(nlrFlow)
#' f <- nl_fit(data = subset(nl_data("plant_physiology_light"), water_regime == "WellWatered"),
#'             model = "rectangular_hyperbola", response = "A_umol_CO2_m2_s",
#'             predictor = "PAR_umol_m2_s", engine = "nls")
#' \dontrun{
#' nl_confregion(f, n = 500)
#' }
#' @export
nl_confregion <- function(object,n=1000,expansion=1.5) {
  .nl_require("nlstools","joint nonlinear confidence regions")
  if(!inherits(object,"nlrfit")) stop("object must be an nlrfit.",call.=FALSE)
  fit <- .nl_unwrap(object)
  if(!inherits(fit,"nls")) stop("nl_confregion currently requires an nls-compatible backend fit.",call.=FALSE)
  z <- nlstools::nlsConfRegions(fit,length=n,exp=expansion)
  class(z) <- unique(c("nlr_confregion",class(z)))
  z
}
