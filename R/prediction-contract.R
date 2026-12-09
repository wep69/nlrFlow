# 05D: finite-grid local mean and new-observation uncertainty.
.nl_prediction_support <- function(object,dat,allow_extrapolation,sample=NULL) {
  s <- sample %||% .nl_require_sample(object); train <- object$data[s$used_rows,,drop=FALSE]
  b <- .nl_coef(object); vars <- intersect(setdiff(all.vars(object$formula[[3L]]),names(b)),names(train))
  if(anyDuplicated(names(dat))||any(names(b)%in%names(dat))||!all(vars%in%names(dat)))
    stop('Missing or ambiguous prediction covariates.',call.=FALSE)
  outside <- rep(FALSE,nrow(dat))
  for(v in vars) {
    a <- train[[v]]; x <- dat[[v]]
    if(!is.atomic(x)||!is.null(dim(x))||anyNA(x)) stop('Invalid prediction covariate.',call.=FALSE)
    if(is.numeric(a)) {
      if(!is.numeric(x)||any(!is.finite(x))) stop('Invalid numeric prediction covariate.',call.=FALSE)
      outside <- outside | x<min(a) | x>max(a)
    } else if(!identical(class(x),class(a))||any(!x%in%a)||(is.factor(a)&&!identical(levels(x),levels(a))))
      stop('Unknown or incompatible categorical prediction covariate.',call.=FALSE)
  }
  if(!is.null(object$design)) for(v in intersect(vars,object$design$spec$treatment))
    if(any(!dat[[v]]%in%train[[v]])) stop('Unobserved treatment assignment.',call.=FALSE)
  if(any(outside)) {
    if(!allow_extrapolation) stop('Prediction outside marginal estimation support.',call.=FALSE)
    warning('Prediction outside marginal estimation support; coverage is not established.',call.=FALSE)
  }
  outside
}
.nl_future_variance <- function(object,dat,newdata,cv,error_model,prediction_weights,new_variance) {
  if(cv$type%in%c('CR0','CR1')||!is.null(object$design))
    stop('New-observation prediction requires a dedicated dependence/design adapter.',call.=FALSE)
  if(!is.null(new_variance)) {
    if(!is.null(prediction_weights)) stop('Specify new_variance or prediction_weights, not both.',call.=FALSE)
    if(!is.numeric(new_variance)||!is.null(dim(new_variance))||!length(new_variance)%in%c(1L,nrow(dat))||any(!is.finite(new_variance)|new_variance<=0))
      stop('new_variance must be positive, finite and scalar or row-aligned.',call.=FALSE)
    return(list(variance=rep_len(new_variance,nrow(dat)),source='user supplied plug-in independent Gaussian future variance'))
  }
  if(cv$type!='model') stop('HC prediction needs explicit new_variance; coefficient covariance alone is insufficient.',call.=FALSE)
  s <- .nl_require_sample(object); w <- prediction_weights; weighted <- !is.null(object$fit_spec$args$weights)
  if(weighted && error_model!='inverse_variance') stop('Weighted prediction requires explicit inverse_variance assumption.',call.=FALSE)
  if(is.null(w)) {
    if(!weighted) w <- rep(1,nrow(dat)) else if(is.null(newdata)&&length(s$used_rows)==nrow(dat)) w <- s$rows$weight
    else stop('Supply prediction_weights for new data from a weighted fit.',call.=FALSE)
  }
  .nl_positive_weights(w,nrow(dat))
  if(!weighted && any(w!=1)) stop('An unweighted fit assumes unit prediction weights.',call.=FALSE)
  v <- sum(s$rows$weighted_residual^2)/cv$residual_df/w
  if(any(!is.finite(v)|v<=0)) stop('Invalid future variance after weight scaling.',call.=FALSE)
  list(variance=v,source='Gaussian relative inverse-variance weights; estimated common scale')
}
.nl_delta_limits <- function(est,J,cv,level,adjust='pointwise',future=NULL,transform='identity') {
  # Future error variance is separate from coefficient uncertainty.
  V <- cv$matrix[colnames(J),colnames(J),drop=FALSE]
  scale <- sqrt(diag(V)); active <- scale>0
  if(any(!is.finite(scale))||any(V[!active,,drop=FALSE]!=0)) stop('Invalid covariance geometry.',call.=FALSE)
  meanvar <- rep(0,nrow(J))
  if(any(active)) {
    C <- V[active,active,drop=FALSE]/tcrossprod(scale[active])
    root <- .nl_covariance_root(C,stats::setNames(rep(0,sum(active)),colnames(C)))$root
    meanvar <- rowSums((sweep(J[,active,drop=FALSE],2,scale[active],'*')%*%root)^2)
  }
  if(any(!is.finite(meanvar))) stop('Nonfinite mean variance.',call.=FALSE)
  v <- meanvar + if(is.null(future)) 0 else future
  if(any(!is.finite(v)|v<0)) stop('Invalid target variance.',call.=FALSE)
  se <- sqrt(v); df <- cv$reference_df; m <- length(est)
  crit <- switch(adjust,pointwise=stats::qt((1+level)/2,df),
    bonferroni=stats::qt(1-(1-level)/(2*m),df),
    scheffe=sqrt(cv$p*stats::qf(level,cv$p,df)))
  if(!is.finite(crit)) stop('Nonfinite critical value.',call.=FALSE)
  if(transform=='log') {
    if(!is.null(future)||any(est<=0)) stop('Log delta intervals require strictly positive mean targets.',call.=FALSE)
    lo <- exp(log(est)-crit*se/est); hi <- exp(log(est)+crit*se/est)
  } else {lo <- est-crit*se; hi <- est+crit*se}
  if(transform=='log' && any(lo<=0)) stop('Log interval underflow.',call.=FALSE)
  if(any(!is.finite(c(lo,hi)))) stop('Nonfinite interval endpoints.',call.=FALSE)
  list(lower=lo,upper=hi,se=se,mean_se=sqrt(meanvar),critical=crit,zero_local_variance=which(v==0))
}
