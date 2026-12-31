#' Methods for the wrapped nonlinear fit. Native outputs depend on the selected backend.
#'
#' @name nlrfit-methods
#' @rdname nlrfit-methods
#' @param x An nlrfit object for printing.
#' @param object An nlrfit object wrapping a native fitted model.
#' @param formula An nlrfit object for model.frame.
#' @param newdata Optional data frame for point prediction.
#' @param interval NULL or none only.
#' @param se.fit NULL or FALSE for point prediction; TRUE is refused.
#' @param k AIC penalty supplied to the native backend.
#' @param parm Parameter selection passed to the native confint method.
#' @param level Confidence level for native confidence intervals.
#' @param ... Backend-specific arguments where supported; multi-model ANOVA, additional model.frame arguments, and extra arguments to specialized/custom prediction are refused.
#' @details Prediction is point-only; interval requests other than none and se.fit = TRUE are refused. Use nl_predict() for supported uncertainty calculations. logLik, AIC and BIC reject resistant, quantile, nlsr and drcte fits and do not establish likelihood comparability; use nl_compare() for checked comparisons. For `engine = "nlsr"`, prediction/fitted/residuals/deviance are computed from the recorded formula and coefficients because the native object has no such methods; for `engine = "drcte"`, prediction is the native cumulative event proportion and nobs counts interval rows, not seeds. Native drcte covariance/confidence intervals remain on the object in `$fit`. Summary, information criteria, confidence intervals and ANOVA require the applicable design contract. Multi-model anova is refused; use nl_lrt() with explicit nesting. Single-fit anova may return only a residual line. model.frame returns verified NLS estimation rows, not a transformed design matrix, and refuses additional arguments. Native summaries and coefficients are not a convergence or inferential certificate. See vcov.nlrfit for covariance adapters.
#' @return Printing invisibly returns the input. Other methods return native coefficients, summaries, predictions, fitted values, residuals, likelihood or fit statistics, or confidence intervals as supported. nobs returns a checked scalar count. anova returns a native ANOVA or residual-only table. model.frame returns the verified estimation data frame.
#' @examples
#' # Example 1: base-engine coefficients and predictions
#' d1 <- data.frame(x=1:15); d1$y <- 8*d1$x/(2+d1$x)+0.01*sin(d1$x)
#' f1 <- nl_fit(y~a*x/(b+x),d1,start=list(a=7,b=1),engine="nls")
#' coef(f1); head(predict(f1))
#' # Example 2: nlsr adapter methods, guarded when absent
#' d2 <- data.frame(x=1:15); d2$y <- 2+9*exp(-0.25*d2$x)+0.01*cos(d2$x)
#' if (requireNamespace("nlsr",quietly=TRUE)) {
#'   f2 <- nl_fit(y~plateau+amplitude*exp(-k*x),d2,
#'     start=list(plateau=1,amplitude=8,k=0.2),engine="nlsr")
#'   coef(f2); deviance(f2); f2$fit_status$state
#' }
#' # Example 3: drcte cumulative-proportion prediction, guarded
#' d3 <- data.frame(timeBef=0:9,timeAf=c(1:9,Inf),
#'                  nSeeds=c(0,1,3,6,8,5,3,1,0,3))
#' if (requireNamespace("drcte",quietly=TRUE)) {
#'   f3 <- nl_fit(nSeeds~timeBef+timeAf,d3,engine="drcte")
#'   coef(f3); predict(f3)
#' }
#' @exportS3Method print nlrfit
print.nlrfit <- function(x, ...) {
  cat("nlrFlow fit\n  engine:", x$engine, "\n  formula:")
  print(x$formula)
  if (!is.null(x$fit_status)) cat("  convergence:",x$fit_status$state,"\n")
  if (!is.null(x$backend_record)) cat("  scientific validation:",x$backend_record$scientific_validation,"\n")
  if (!is.null(x$design)) cat("  design:",x$design$type,"(declared; inference not validated)\n")
  if (!identical(x$provenance$object_schema,1L)) cat("  Legacy object: native coefficients for inspection only; migrate or refit before analysis.\n")
  cat("  coefficients:\n")
  print(stats::coef(x$fit))
  invisible(x)
}

#' @rdname nlrfit-methods
#' @exportS3Method summary nlrfit
summary.nlrfit <- function(object, ...) {
  .nl_require_design_adapter(object)
  summary(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method coef nlrfit
coef.nlrfit <- function(object, ...) {
  .nl_validate_nlrfit(object)
  stats::coef(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method predict nlrfit
predict.nlrfit <- function(object, newdata = NULL, interval = NULL, se.fit = NULL, ...) {
  # Delegates to the wrapped backend. The `interval` and `se.fit` arguments are
  # not supported here: they are accepted for compatibility with the
  # `stats::predict` generic, but the backend may not honour them, so they are
  # refused explicitly instead of being silently dropped. Use nl_predict() for
  # confidence and prediction intervals with uncertainty propagation.
  if (!is.null(interval) && !identical(interval, "none"))
    stop("predict.nlrfit() does not compute intervals. Use nl_predict(object, interval = \"",
         interval, "\") instead.", call. = FALSE)
  if (isTRUE(se.fit))
    stop("predict.nlrfit() does not return standard errors. Use nl_predict() for intervals with uncertainty.",
         call. = FALSE)
  .nl_validate_nlrfit(object)
  if (!is.null(newdata) && !is.null(object$metadata$model_predictor)) {
    x <- newdata[[object$metadata$model_predictor]]
    .nl_model_domain(object$model,x)
    .nl_check_model_parameters(object$model,stats::coef(object$fit),x)
  }
  if(object$engine%in%c("quantile","robust")) {
    if(length(list(...))) stop("Specialized point prediction accepts no extra backend arguments.",call.=FALSE)
    return(.nl_quantile_point(object,newdata %||% object$data))
  }
  adapter <- object$metadata$engine_adapter
  if (!is.null(adapter)) {
    dat <- newdata %||% object$data
    if (!is.data.frame(dat)) stop("Custom prediction requires a data frame.",call.=FALSE)
    if (length(list(...))) stop("Custom prediction callback accepts only object and newdata.",call.=FALSE)
    p <- adapter$predict(object$fit, dat)
    if (!is.numeric(p) || !is.null(dim(p)) || length(p)!=nrow(dat) || any(!is.finite(p)))
      stop("Custom prediction must return one finite numeric value per row.",call.=FALSE)
    return(p)
  }
  if (identical(object$engine,"nlsr")) {
    if (length(list(...))) stop("nlsr point prediction accepts no extra backend arguments.",call.=FALSE)
    dat <- newdata %||% object$data
    if (!is.data.frame(dat)) stop("nlsr prediction requires a data frame.",call.=FALSE)
    p <- as.numeric(.nl_rhs_eval(object$formula,dat,stats::coef(object$fit)))
    if (length(p)!=nrow(dat) || any(!is.finite(p)))
      stop("nlsr prediction must return one finite numeric value per row.",call.=FALSE)
    return(p)
  }
  if (identical(object$engine,"drcte"))
    return(stats::predict(object$fit,newdata=newdata %||% object$data,...))
  if (!object$engine %in% .nl_builtin_engines() && !object$engine %in% c("nlme","saemix","brms","nlmixr2"))
    stop("No captured prediction adapter; refit this legacy custom object.",call.=FALSE)
  stats::predict(object$fit, newdata = newdata, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method fitted nlrfit
fitted.nlrfit <- function(object, ...) {
  .nl_validate_nlrfit(object)
  if (identical(object$engine,"nlsr")) {
    if (length(list(...))) stop("nlsr fitted values accept no extra arguments.",call.=FALSE)
    return(stats::predict(object))
  }
  stats::fitted(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method residuals nlrfit
residuals.nlrfit <- function(object, ...) {
  .nl_validate_nlrfit(object)
  if (identical(object$engine,"nlsr")) {
    if (length(list(...))) stop("nlsr residuals accept no extra arguments.",call.=FALSE)
    resp <- .nl_response_name(object$formula)
    if (!resp %in% names(object$data) || !is.numeric(object$data[[resp]]))
      stop("nlsr residuals need the numeric response column in the fitted data.",call.=FALSE)
    return(object$data[[resp]] - stats::fitted(object))
  }
  if (identical(object$engine,"drcte"))
    stop("No verified residuals adapter for drcte interval counts; ",
         "inspect the native object in $fit instead of inventing residuals.",call.=FALSE)
  stats::residuals(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method logLik nlrfit
logLik.nlrfit <- function(object, ...) {
  if(object$engine%in%c("robust","quantile","nlsr","drcte")) stop("No comparable Gaussian likelihood adapter for engine \"",object$engine,"\".",call.=FALSE)
  .nl_require_design_adapter(object)
  stats::logLik(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method AIC nlrfit
AIC.nlrfit <- function(object, ..., k = 2) {
  if(object$engine%in%c("robust","quantile","nlsr","drcte")) stop("No comparable Gaussian likelihood adapter for engine \"",object$engine,"\".",call.=FALSE)
  .nl_require_design_adapter(object)
  stats::AIC(object$fit, ..., k = k)
}

#' @rdname nlrfit-methods
#' @exportS3Method BIC nlrfit
BIC.nlrfit <- function(object, ...) {
  if(object$engine%in%c("robust","quantile","nlsr","drcte")) stop("No comparable Gaussian likelihood adapter for engine \"",object$engine,"\".",call.=FALSE)
  .nl_require_design_adapter(object)
  stats::BIC(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method nobs nlrfit
nobs.nlrfit <- function(object, ...) {
  .nl_validate_nlrfit(object)
  if (object$engine %in% c("nlsr","drcte")) {
    if (length(list(...))) stop("nobs accepts no extra arguments for this engine.",call.=FALSE)
    return(nrow(object$data))
  }
  n <- stats::nobs(object$fit, ...)
  if (!is.numeric(n) || length(n)!=1L || !is.finite(n) || n<0 || n!=floor(n))
    stop("Backend does not expose a valid observation count.",call.=FALSE)
  n
}

#' @rdname nlrfit-methods
#' @exportS3Method deviance nlrfit
deviance.nlrfit <- function(object, ...) {
  .nl_validate_nlrfit(object)
  if (identical(object$engine,"nlsr")) {
    if (length(list(...))) stop("nlsr deviance accepts no extra arguments.",call.=FALSE)
    return(object$fit$ssquares)
  }
  if (identical(object$engine,"drcte"))
    stop("No deviance adapter for drcte event-time fits; the native ",
         "negative log-likelihood is in $fit$fit$value.",call.=FALSE)
  stats::deviance(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method df.residual nlrfit
df.residual.nlrfit <- function(object, ...) {
  .nl_validate_nlrfit(object)
  if (identical(object$engine,"nlsr")) {
    if (length(list(...))) stop("nlsr df.residual accepts no extra arguments.",call.=FALSE)
    return(nrow(object$data) - length(stats::coef(object$fit)))
  }
  if (identical(object$engine,"drcte")) {
    if (length(list(...))) stop("drcte df.residual accepts no extra arguments.",call.=FALSE)
    return(object$fit$df.residual)
  }
  stats::df.residual(object$fit, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method confint nlrfit
confint.nlrfit <- function(object, parm = NULL, level = 0.95, ...) {
  if (object$engine %in% c("nlsr","drcte"))
    stop("No verified confint adapter for engine = '",object$engine,
         "'; use the native object in $fit explicitly.",call.=FALSE)
  .nl_require_design_adapter(object)
  stats::confint(object$fit, parm = parm, level = level, ...)
}

#' @rdname nlrfit-methods
#' @exportS3Method anova nlrfit
anova.nlrfit <- function(object, ...) {
  .nl_require_design_adapter(object)
  if (length(list(...))) stop("Multi-model anova is blocked; use nl_lrt() with explicit nesting and test selection.",call.=FALSE)
  # `anova.nls()` only accepts a *sequence* of nested fits, so a single object
  # would error. Where the backend can summarise one model, use it; otherwise
  # report the residual line of the analysis-of-variance table.
  out <- tryCatch(stats::anova(object$fit), error = function(e) NULL)
  if (!is.null(out)) return(out)
  df <- tryCatch(stats::df.residual(object),error=function(e) NULL)
  rss <- tryCatch(stats::deviance(object),error=function(e) NULL)
  if (length(rss)!=1L || length(df)!=1L || !is.finite(rss) || !is.finite(df) || df <= 0)
    stop("anova() needs at least two nested nlrfit objects for this backend; a single fit provides no residual degrees of freedom.",
         call. = FALSE)
  ans <- data.frame(Df = df, `Sum Sq` = rss, `Mean Sq` = rss / df,
                    `F value` = NA_real_, `Pr(>F)` = NA_real_,
                    row.names = "Residuals", check.names = FALSE)
  class(ans) <- c("anova", "data.frame")
  ans
}

#' @rdname nlrfit-methods
#' @exportS3Method model.frame nlrfit
model.frame.nlrfit <- function(formula, ...) {
  .nl_validate_nlrfit(formula)
  if (length(list(...))) stop("Additional model.frame arguments are not supported for nlrfit.",call.=FALSE)
  sample <- formula$provenance$sample
  if (!is.null(sample) && identical(sample$schema_version,2L) && sample$status %in% c("full_input_nls","mapped_omission_nls")) {
    # Return verified estimation rows, not an inferred transformed model matrix.
    return(formula$data[sample$used_rows,,drop=FALSE])
  }
  stop("Estimation-row alignment is not established; use the native backend model frame explicitly or refit with complete data.",call.=FALSE)
}
