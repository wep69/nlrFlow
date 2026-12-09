# 07C: estimator-specific point targets; no Gaussian inference substitution.
.nl_quantile_tau <- function(tau, multiple=FALSE) {
  .nl_finite_vector(tau,"tau")
  if((!multiple && length(tau)!=1L) || any(tau<=0 | tau>=1) || anyDuplicated(tau))
    stop("tau must contain distinct quantiles in (0,1); one quantile for this estimator.",call.=FALSE)
  invisible(tau)
}
.nl_quantile_input <- function(formula,data,start) {
  if(!is.data.frame(data)||!nrow(data)||anyDuplicated(names(data))) stop("Complete nonempty data frame with unique columns required.",call.=FALSE)
  if(!inherits(formula,"formula")||length(formula)!=3L||!is.symbol(formula[[2L]])) stop("An explicit response column is required.",call.=FALSE)
  b <- unlist(start); if(is.null(names(b))) stop("start must be fully named.",call.=FALSE)
  .nl_finite_vector(b,"start",named=TRUE)
  if(any(names(b)%in%names(data))) stop("Parameter names overlap data columns.",call.=FALSE)
  y <- data[[as.character(formula[[2L]])]]; .nl_finite_vector(y,"response")
  if(length(y)!=nrow(data)) stop("Response is not aligned with data.",call.=FALSE)
  cols <- intersect(all.vars(formula),names(data))
  if(any(!stats::complete.cases(data[,cols,drop=FALSE])) || any(vapply(data[cols],function(z) is.numeric(z)&&any(!is.finite(z)),logical(1))))
    stop("Complete finite model columns required; select rows explicitly.",call.=FALSE)
  .nl_quantile_rhs(formula,data,b)
  invisible(b)
}
.nl_quantile_rhs <- function(formula,data,b) {
  z <- .nl_rhs_eval(formula,data,b)
  if(is.numeric(z)&&is.null(dim(z))&&length(z)==1L) z <- rep(z,nrow(data))
  if(!is.numeric(z)||!is.null(dim(z))||length(z)!=nrow(data)||any(!is.finite(z))) stop("Nonfinite or misaligned model evaluation.",call.=FALSE)
  as.numeric(z)
}
.nl_pinball <- function(u,tau) {
  .nl_quantile_tau(tau); .nl_finite_vector(u,"residuals")
  pmax(tau*u,(tau-1)*u)
}
.nl_quantile_scores <- function(y,pred,tau) {
  .nl_finite_vector(y,"response"); .nl_finite_vector(pred,"predictions")
  if(length(y)!=length(pred)) stop("Response and predictions must align.",call.=FALSE)
  u <- y-pred; loss <- .nl_pinball(u,tau)
  list(n=length(u),tau=tau,mean_pinball=mean(loss),sum_pinball=sum(loss),
       fraction_strictly_below=mean(u<0),
       fraction_at_or_below=mean(u<=0),ties=sum(u==0))
}
# The diagnostic fraction below is P(Y < q); ties bracket empirical calibration.
.nl_quantile_point <- function(object,dat) {
  if(!identical(object$metadata$specialized_contract,1L)) stop("Refit specialized model with the current contract.",call.=FALSE)
  if(object$fit_status$state%in%c("invalid","nonconverged")) stop("Native fit is invalid or nonconverged.",call.=FALSE)
  b <- stats::coef(object$fit); .nl_finite_vector(b,"coefficients",named=TRUE)
  if(!is.data.frame(dat)||!nrow(dat)||anyDuplicated(names(dat))) stop("Nonempty prediction data required.",call.=FALSE)
  cols <- intersect(setdiff(all.vars(object$formula[[3L]]),names(b)),names(object$data))
  if(!all(cols%in%names(dat))||any(!stats::complete.cases(dat[,cols,drop=FALSE]))) stop("Prediction columns missing or incomplete.",call.=FALSE)
  native <- stats::predict(object$fit,newdata=dat)
  ref <- .nl_quantile_rhs(object$formula,dat,b)
  if(!.nl_equal_numeric(native,ref)) stop("Native prediction does not reproduce formula on supplied rows.",call.=FALSE)
  as.numeric(native)
}
.nl_qmixed_inputs <- function(y,x,groups,initial,exprNL,covar,tau) {
  .nl_quantile_tau(tau,TRUE); .nl_finite_vector(y,"y"); .nl_finite_vector(x,"x")
  .nl_finite_vector(unlist(initial),"initial")
  n <- length(y)
  if(length(x)!=n||length(groups)!=n||!is.atomic(groups)||!is.null(dim(groups))||anyNA(groups)||any(!nzchar(as.character(groups)))||length(unique(groups))<2L|| (is.numeric(groups)&&any(!is.finite(groups)))) stop("x and at least two nonmissing groups must align with y.",call.=FALSE)
  if(!(is.expression(exprNL)&&length(exprNL)==1L) && !(is.character(exprNL)&&length(exprNL)==1L&&!is.na(exprNL)&&nzchar(exprNL))) stop("exprNL must be a single expression or string.",call.=FALSE)
  if(!(length(covar)==1L&&is.na(covar)&&is.null(dim(covar)))) {
    if(!is.numeric(covar)||!is.null(dim(covar))&&(!is.matrix(covar)||nrow(covar)!=n)||is.null(dim(covar))&&length(covar)!=n||any(!is.finite(covar))) stop("covar must align with y and be finite numeric.",call.=FALSE)
  }
  invisible(TRUE)
}
