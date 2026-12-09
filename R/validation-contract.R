# 01F.4: predictive validation and comparable likelihood contracts.
.nl_validation_response <- function(object) {
  .nl_refit_preflight(object)
  lhs <- object$formula[[2L]]
  if (!is.symbol(lhs) || !as.character(lhs) %in% names(object$data))
    stop("Validation requires an explicit, untransformed response column.",call.=FALSE)
  y <- object$data[[as.character(lhs)]]
  if (!is.numeric(y) || any(!is.finite(y))) stop("Response must be finite numeric.",call.=FALSE)
  y
}
.nl_validation_predict <- function(fit,data) {
  if(!is.data.frame(data) || !nrow(data)) stop("Prediction data must be a nonempty data frame.",call.=FALSE)
  p <- predict(fit,newdata=data)
  if (!is.numeric(p) || !is.null(dim(p)) || length(p)!=nrow(data) || any(!is.finite(p)))
    stop("Invalid or misaligned validation predictions.",call.=FALSE)
  as.numeric(p)
}
.nl_validation_refit <- function(object,rows) {
  d <- object$data[rows,,drop=FALSE]
  # Recompute only known automatic initializers. User-supplied starts, bounds,
  # formula environments and preprocessing remain the analyst's responsibility.
  if (isTRUE(object$metadata$auto_start)) {
    if (!object$engine %in% c("nls","nlsLM") || is.null(object$metadata$model_predictor))
      stop("No training-only automatic initializer adapter for this engine.",call.=FALSE)
    st <- nl_start(d,.nl_response_name(object$formula),object$metadata$model_predictor,object$model)
    object$fit_spec$args$start <- st
    object$start <- st
  }
  .nl_refit(object,d,rows=rows)
}
.nl_fold_assignment <- function(data,k,seed,group=NULL,fold_id=NULL) {
  .nl_count(k,"k",2L)
  n <- nrow(data)
  ids <- if(is.null(group)) seq_len(n) else .nl_cluster_ids(data,group)
  if(is.numeric(ids) && any(!is.finite(ids))) stop("Group identifiers must be finite.",call.=FALSE)
  units <- unique(ids)
  if(k>length(units)) stop("k exceeds number of independent units.",call.=FALSE)
  if(is.null(fold_id)) {
    uf <- .nl_with_seed(seed,sample(rep(seq_len(k),length.out=length(units))))
    fold_id <- uf[match(ids,units)]
  }
  if(!is.numeric(fold_id) || length(fold_id)!=n || any(!is.finite(fold_id)) ||
     any(fold_id!=floor(fold_id)) || !setequal(fold_id,seq_len(k)))
    stop("fold_id must assign each row to one of k nonempty folds.",call.=FALSE)
  if(any(vapply(split(fold_id,match(ids,units)),function(z) length(unique(z))!=1L,logical(1))))
    stop("A group crosses validation folds.",call.=FALSE)
  as.integer(fold_id)
}
.nl_error_metrics <- function(e) {
  if(!is.numeric(e)||!is.null(dim(e))||!length(e)||any(!is.finite(e)))
    stop("Validation errors must be a complete finite numeric vector.",call.=FALSE)
  m <- max(abs(e))
  if(m==0) return(c(RMSE=0,MAE=0))
  z <- e/m
  c(RMSE=m*sqrt(mean(z^2)),MAE=m*mean(abs(z)))
}
.nl_conformal_quantile <- function(scores,alpha) {
  .nl_level(alpha)
  if(!is.numeric(scores) || !is.null(dim(scores)) || !length(scores) || any(!is.finite(scores) | scores<0))
    stop("Calibration scores must be complete, finite and nonnegative.",call.=FALSE)
  m <- length(scores); r <- ceiling((m+1)*(1-alpha))
  if(r>m) return(Inf)
  sort(scores)[r]
}
.nl_validate_fraction <- function(x) {
  if(!is.numeric(x) || length(x)!=1L || !is.finite(x) || x<=0 || x>=.8)
    stop("calibration_fraction must lie in (0,.8).",call.=FALSE)
}
.nl_conformal_scope <- function(prespecified) {
  if(!is.logical(prespecified) || length(prespecified)!=1L || is.na(prespecified))
    stop("prespecified must be TRUE or FALSE.",call.=FALSE)
  if(!prespecified) warning("Exploratory split: full-data model choices may leak information. No nominal coverage claim without a prespecified training procedure and exchangeability.",call.=FALSE)
  if(prespecified) "conditional on prespecified training procedure and exchangeability; not verified by software" else "exploratory; no nominal coverage claim"
}
.nl_comparison_weights <- function(object) {
  w <- object$fit_spec$args$weights
  if(is.null(w)) w <- rep(1,nrow(object$data))
  .nl_positive_weights(w,nrow(object$data))
  as.numeric(w)
}
.nl_same_sample <- function(a,b) {
  ya <- .nl_validation_response(a); yb <- .nl_validation_response(b)
  if(!identical(a$provenance$lineage$root_row_id,b$provenance$lineage$root_row_id))
    stop("Models do not have the same ordered response and source-row identity.",call.=FALSE)
  if(!identical(a$formula[[2L]],b$formula[[2L]]) || !identical(rownames(a$data),rownames(b$data)) ||
     !identical(as.numeric(ya),as.numeric(yb)))
    stop("Models do not have the same ordered response and row identifiers.",call.=FALSE)
  common <- intersect(names(a$data),names(b$data))
  if(!identical(a$data[,common,drop=FALSE],b$data[,common,drop=FALSE]))
    stop("Models disagree on common data columns; use the same estimation sample.",call.=FALSE)
  invisible(TRUE)
}
.nl_gaussian_nls <- function(object) {
  inherits(object$fit,"nls") && object$engine %in% c("nls","nlsLM","multistart")
}
.nl_information <- function(object) {
  ll <- stats::logLik(object$fit); n <- stats::nobs(object$fit); p <- attr(ll,"df")
  if(length(n)!=1L || !is.finite(n) || length(p)!=1L || !is.finite(p) || p<=0 ||
     n!=nrow(object$data) || !is.finite(as.numeric(ll))) stop("Invalid likelihood metadata.",call.=FALSE)
  a <- -2*as.numeric(ll)+2*p
  c(AIC=a,AICc=if(n>p+1) a+2*p*(p+1)/(n-p-1) else NA_real_,BIC=-2*as.numeric(ll)+log(n)*p,likelihood_df=p)
}
