# Internal uncertainty adapters: no generic fallback for unsupported engines.
.nl_count <- function(x,name,min=1L) {
  if(!is.numeric(x) || length(x)!=1L || !is.finite(x) || x<min || x!=floor(x) || x>.Machine$integer.max)
    stop(name," must be an integer >= ",min,".",call.=FALSE)
  invisible(x)
}
.nl_level <- function(level) {
  if(!is.numeric(level) || length(level)!=1L || !is.finite(level) || level<=0 || level>=1)
    stop("level must be strictly between zero and one.",call.=FALSE)
}
.nl_nls_uncertainty <- function(object) {
  .nl_refit_preflight(object)
  if(!inherits(object$fit,"nls") || !object$engine %in% c("nls","nlsLM","multistart"))
    stop("No verified fixed-effect NLS uncertainty adapter for this engine.",call.=FALSE)
  invisible(TRUE)
}
.nl_response_column <- function(object) {
  lhs <- object$formula[[2L]]
  if(!is.symbol(lhs) || !as.character(lhs) %in% names(object$data))
    stop("Bootstrap requires an untransformed response column; transform explicitly before fitting.",call.=FALSE)
  as.character(lhs)
}
.nl_positive_weights <- function(w,n) {
  if(!is.numeric(w) || length(w)!=n || any(!is.finite(w) | w<=0))
    stop("Weights must be finite, strictly positive and aligned to rows.",call.=FALSE)
  invisible(TRUE)
}
.nl_error_model <- function(object,error_model) {
  .nl_nls_uncertainty(object)
  n <- nrow(object$data); w <- object$fit_spec$args$weights
  if(!is.null(w) && error_model!="inverse_variance")
    stop("Weighted simulation requires a model-specific error adapter: explicitly select error_model='inverse_variance' if justified.",call.=FALSE)
  if(is.null(w)) w <- rep(1,n)
  .nl_positive_weights(w,n)
  f <- as.numeric(fitted(object)); e <- as.numeric(residuals(object)); df <- stats::df.residual(object$fit)
  if(length(f)!=n || length(e)!=n || any(!is.finite(c(f,e))) || length(df)!=1L || !is.finite(df) || df<=0)
    stop("Invalid fitted values, residuals or residual degrees of freedom.",call.=FALSE)
  # Obtain raw residuals directly from the response; backend residuals may be weighted.
  e <- object$data[[.nl_response_column(object)]]-f
  if(any(!is.finite(e))) stop("Non-finite raw residuals.",call.=FALSE)
  z <- sqrt(w)*e
  list(weights=w,fitted=f,residuals=e,sigma=sqrt(sum(z^2)/df),centered=(z-mean(z))*sqrt(n/df))
}
.nl_cluster_ids <- function(dat,cluster) {
  if(is.character(cluster) && length(cluster)==1L && cluster %in% names(dat)) cluster <- dat[[cluster]]
  if(!is.atomic(cluster) || length(cluster)!=nrow(dat) || anyNA(cluster) || length(unique(cluster))<2L)
    stop("Cluster identifiers must align with rows and contain at least two nonmissing groups.",call.=FALSE)
  cluster
}
.nl_draw_quality <- function(valid,attempted) {
  if(valid<2L) stop("Fewer than two valid uncertainty draws.",call.=FALSE)
  if(valid<100L || valid/attempted<.9) warning("Uncertainty is conditional on valid draws; few draws or substantial failures may destabilize intervals.",call.=FALSE)
}
.nl_boot_draws <- function(object,boot) {
  if(!inherits(boot,"nlrboot") || !identical(boot$contract_version,5L) || !identical(boot$object,object))
    stop("Bootstrap object does not match this fit; regenerate it from the same object.",call.=FALSE)
  .nl_validate_nlrfit(object)
  if (is.null(object$provenance) || !identical(boot$parent_fit_id,object$provenance$fit_id))
    stop("Bootstrap parent fit identity is missing or incompatible; regenerate draws.",call.=FALSE)
  B <- boot$coefficients; ok <- boot$converged
  if(!is.matrix(B) || !is.numeric(B) || !is.logical(ok) || anyNA(ok) || nrow(B)!=length(ok) || nrow(B)!=boot$R || !identical(colnames(B),names(.nl_coef(object))))
    stop("Invalid bootstrap coefficient contract.",call.=FALSE)
  .nl_boot_integrity(object,boot)
  if(!is.null(object$design)&&(!isTRUE(boot$sampling_spec$design_confirmed)||!identical(boot$sampling_spec$design_type,object$design$type))) stop("No verified design bootstrap.",call.=FALSE)
  B <- B[ok,,drop=FALSE]
  if(any(!is.finite(B))) stop("Non-finite accepted bootstrap coefficients.",call.=FALSE)
  .nl_draw_quality(nrow(B),boot$R); B
}
.nl_checked_vcov <- function(object) {
  .nl_covariance_report(object,"model")$matrix
}
.nl_prediction_draw <- function(object,dat,par) {
  tryCatch({
    if(!is.numeric(par) || any(!is.finite(par))) stop("Invalid coefficient draw")
    for(nm in c("lower","upper")) {
      lim <- object$fit_spec$args[[nm]]
      if(!is.null(lim)) {
        if(length(lim)==1L) lim <- rep(lim,length(par))
        else if(!is.null(names(lim))) lim <- lim[names(par)]
        if(length(lim)!=length(par) || anyNA(lim) || (nm=="lower" && any(par<lim)) || (nm=="upper" && any(par>lim))) stop("Coefficient draw outside recorded bounds")
      }
    }
    if(!is.null(object$metadata$model_predictor)) {
      x <- dat[[object$metadata$model_predictor]]
      .nl_model_domain(object$model,x)
      .nl_check_model_parameters(object$model,par,x)
    }
    y <- .nl_rhs_eval(object$formula,dat,par)
    if(length(y)==1L) y <- rep(y,nrow(dat))
    if(!is.numeric(y) || length(y)!=nrow(dat) || any(!is.finite(y))) stop("Invalid curve draw")
    as.numeric(y)
  },error=function(e) rep(NA_real_,nrow(dat)))
}
.nl_curve_limits <- function(draws,center,level,band) {
  if(band=="pointwise") return(t(apply(draws,1,stats::quantile,probs=c((1-level)/2,(1+level)/2),names=FALSE)))
  delta <- sweep(draws,1,center,"-"); scale <- sqrt(rowMeans(delta^2))
  active <- scale>0
  if(!any(active)) return(cbind(center,center))
  mx <- apply(abs(delta[active,,drop=FALSE]/scale[active]),2,max)
  q <- stats::quantile(mx,level,names=FALSE)
  cbind(center-q*scale,center+q*scale)
}
.nl_bca_limits <- function(b,estimate,j,level,details=FALSE) {
  # Midrank bias correction for ties; do not invent finite values for extreme bias.
  prop <- (sum(b<estimate)+0.5*sum(b==estimate))/length(b)
  if(prop<=0 || prop>=1) stop("BCa bias correction is infinite; increase valid replicates or review estimator.",call.=FALSE)
  z0 <- stats::qnorm(prop); u <- mean(j)-j
  scale <- max(abs(u))
  if(!is.finite(scale)||scale<=0) stop("BCa acceleration undefined for a constant jackknife.",call.=FALSE)
  u <- u/scale; ss <- sum(u^2)
  if(!is.finite(ss) || ss<=0) stop("BCa acceleration undefined for a constant jackknife.",call.=FALSE)
  acc <- sum(u^3)/(6*ss^(3/2))
  za <- stats::qnorm(c((1-level)/2,(1+level)/2)); den <- 1-acc*(z0+za)
  if(any(!is.finite(den) | den<=0)) stop("BCa transformation crosses a pole; interval unavailable.",call.=FALSE)
  probs <- stats::pnorm(z0+(z0+za)/den)
  if(any(probs<1/(length(b)+1) | probs>length(b)/(length(b)+1))) warning("BCa adjusted tail is beyond empirical resolution.",call.=FALSE)
  limits <- stats::quantile(b,probs=probs,names=FALSE,type=7)
  if(details) list(limits=limits,probs=probs,z0=z0,acceleration=acc) else limits
}
