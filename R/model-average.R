# 09C: convex combination of conditional-mean predictions, never coefficients.
.nl_simplex_projection <- function(v) {
  u <- sort(v,decreasing=TRUE); j <- seq_along(u); t <- (cumsum(u)-1)/j
  r <- max(which(u>t)); w <- pmax(v-t[r],0); w/sum(w)
}
.nl_stack_weights <- function(y,p,unit,equal_unit=FALSE,tol=1e-9,maxit=20000L) {
  if(!is.matrix(p)||!is.numeric(p)||!ncol(p)||nrow(p)!=length(y)||!length(y)||any(!is.finite(c(y,p)))||length(unit)!=length(y)||anyNA(unit)) stop("Invalid aligned stacking predictions.",call.=FALSE)
  e <- sweep(p,1L,y,"-"); s <- max(abs(e)); if(!is.finite(s)) stop("Stacking residual overflow.",call.=FALSE)
  a <- if(equal_unit) 1/as.numeric(table(match(unit,unique(unit)))[match(unit,unique(unit))]) else rep(1,length(y)); a <- a/sum(a)
  m <- ncol(p); w <- rep(1/m,m)
  if(s==0) return(list(weights=w,converged=TRUE,iterations=0L,gap=0,objective=0))
  z <- (e/s)*sqrt(a); L <- 2*sum(z^2)
  if(!is.numeric(tol)||length(tol)!=1L||!is.finite(tol)||tol<=0||
     !is.numeric(maxit)||length(maxit)!=1L||!is.finite(maxit)||maxit<1||maxit!=floor(maxit)) stop('Invalid stacking optimization controls.',call.=FALSE)
  # Exact one-dimensional minimizer for two candidates, including endpoints.
  # Coincident predictions have nonunique weights; retain equal weights.
  if(m==2L) {
    d <- z[,1L]-z[,2L]; q <- sum(d^2)
    if(q>0) { v <- min(1,max(0,-sum(z[,2L]*d)/q)); w <- c(v,1-v) }
  }
  # For larger systems retain projected gradient, with an exact pairwise
  # feasible descent candidate to improve convergence at simplex faces.
  # Keep the original Frank-Wolfe gap certificate for the scaled objective.
  for(i in seq_len(maxit)) {
    r <- drop(z%*%w); g <- drop(2*crossprod(z,r)); gap <- max(0,sum(g*w)-min(g))
    if(gap<=tol) break
    if(i<maxit) {
      v <- .nl_simplex_projection(w-g/L)
      j <- which.min(g); active <- which(w>0); k <- active[which.max(g[active])]
      d <- z[,j]-z[,k]; q <- sum(d^2)
      if(j!=k && q>0) {
        alpha <- min(w[k],max(0,-sum(r*d)/q)); u <- w
        u[j] <- u[j]+alpha; u[k] <- u[k]-alpha; u <- u/sum(u)
        if(sum(drop(z%*%u)^2)<=sum(drop(z%*%v)^2)) v <- u
      }
      w <- v
    }
  }
  list(weights=w,converged=gap<=tol,iterations=i,gap=gap,objective=sum(r^2),scale=s)
}
.nl_average_moments <- function(p,w,v=NULL) {
  mu <- drop(p%*%w); between <- drop((sweep(p,1L,mu,"-")^2)%*%w)
  within <- if(is.null(v)) rep(NA_real_,nrow(p)) else drop(v%*%w)
  if(any(!is.finite(c(mu,between)))||(!is.null(v)&&any(!is.finite(within+between)))) stop("Mixture moments are nonfinite.",call.=FALSE)
  data.frame(.fitted=mu,.between_variance=between,.within_variance=within,.mixture_variance=within+between)
}
#' Average nonlinear conditional-mean predictions
#'
#' Combine comparable converged Gaussian NLS candidates using AICc, AIC, equal weights or convex squared-error stacking on shared held-out predictions. Two-candidate stacking uses an exact segment minimizer; larger systems use projected gradient with pairwise descent and a scaled duality-gap check. Identical predictions can give nonunique weights. Weights are fixed for prediction. Stacking training scores are not external performance estimates.
#' @param fits A named list of nlrfit objects or an nlrfit_list.
#' @param newdata Prediction data; defaults to the original sample.
#' @param method Weighting method: AICc, AIC, equal, or stacking.
#' @param k Number of validation folds for stacking.
#' @param group Independent-unit column or vector.
#' @param seed Fold allocation seed.
#' @param fold_id Explicit shared non-temporal fold assignments.
#' @param target Validation target passed to nl_cv.
#' @param time Time column or vector for future validation.
#' @param initial Initial distinct time count.
#' @param gap Distinct time points excluded before each future block.
#' @param prespecified Declaration of outcome-independent procedure.
#' @param unit_weighting For stacking, equal rows or equal held-out units.
#' @param uncertainty Between-model spread only or optional delta-method mixture moments of conditional means.
#' @param allow_failed Explicitly allow combination conditional on retained candidates.
#' @return A list with named weights, component predictions, mixture moments, comparison table, optimization evidence and limitations. No confidence or prediction interval is implied.
#' @references
#' Burnham, K. P. and Anderson, D. R. (2002). *Model Selection and
#' Multimodel Inference: A Practical Information-Theoretic Approach*, 2nd ed.
#' Springer.
#'
#' Yao, Y., Vehtari, A., Simpson, D. and Gelman, A. (2018). Using stacking to
#' average Bayesian predictive distributions. *Bayesian Analysis*, 13,
#' 917--1007.
#' @examples
#' # Example 1: AICc weights for two saturation models
#' library(nlrFlow)
#' d <- data.frame(x = 1:30); d$y <- 10 * d$x / (4 + d$x) + 0.1 * sin(d$x)
#' a <- nl_fit(y ~ a * x / (b + x), d, start = list(a = 9, b = 3), engine = "nls")
#' b <- nl_fit(y ~ a * x / (b + x) + c0, d, start = list(a = 9, b = 3, c0 = 0.1), engine = "nls")
#' nl_model_average(list(a = a, b = b), method = "AICc")$weights
#' # Example 2: equal weights and delta-mixture uncertainty at new doses
#' library(nlrFlow)
#' d2 <- data.frame(dose = rep(1:15, 3), plot = rep(1:3, each = 15))
#' d2$y <- 8 * d2$dose / (3 + d2$dose) + 0.15 * cos(seq_len(nrow(d2)))
#' c1 <- nl_fit(y ~ a * dose / (b + dose), d2, start = list(a = 8, b = 3), engine = "nls")
#' c2 <- nl_fit(y ~ a * dose / (b + dose) + c0, d2, start = list(a = 8, b = 3, c0 = 0.1), engine = "nls")
#' nl_model_average(list(c1 = c1, c2 = c2), newdata = data.frame(dose = c(3, 9)),
#'                  method = "equal", uncertainty = "delta_mixture")$predictions
#' # Example 3: stacking with future (time-ordered) validation folds
#' library(nlrFlow)
#' d3 <- data.frame(t = 1:36); d3$y <- 12 * (1 - exp(-0.13 * d3$t)) + 0.1 * sin(d3$t)
#' h1 <- nl_fit(y ~ a * (1 - exp(-b * t)), d3, start = list(a = 11, b = 0.12), engine = "nls")
#' h2 <- nl_fit(y ~ a * (1 - exp(-b * t)) + c0, d3, start = list(a = 11, b = 0.12, c0 = 0.1), engine = "nls")
#' nl_model_average(list(h1 = h1, h2 = h2), method = "stacking", k = 3,
#'                  target = "future", time = "t", prespecified = TRUE)$weights
#' @export
nl_model_average <- function(fits,newdata=NULL,method=c("AICc","AIC","equal","stacking"),k=5,group=NULL,seed=20260817,fold_id=NULL,target=c("auto","new_row","new_group","future"),time=NULL,initial=NULL,gap=0L,prespecified=FALSE,unit_weighting=c("row","unit"),uncertainty=c("between","delta_mixture"),allow_failed=FALSE) {
  method<-match.arg(method); target<-match.arg(target); unit_weighting<-match.arg(unit_weighting); uncertainty<-match.arg(uncertainty)
  tab<-nl_compare(fits,cv=method=="stacking",k=k,group=group,seed=seed,fold_id=fold_id,target=target,time=time,initial=initial,gap=gap,prespecified=prespecified,allow_failed=allow_failed)
  if(!isTRUE(attr(tab,"selection_allowed"))) stop("Candidate failures: no partial combination.",call.=FALSE)
  fs<-if(inherits(fits,"nlrfit_list")) fits$fits else if(inherits(fits,"nlrfit")) list(fits) else fits
  tab0<-tab[order(tab$candidate_index),,drop=FALSE]; nm<-tab0$model
  if(!all(vapply(fs,.nl_gaussian_nls,logical(1)))) stop("Combination requires verified Gaussian NLS conditional means.",call.=FALSE)
  response<-as.character(fs[[1L]]$formula[[2L]])
  if(any(vapply(fs,function(o) response %in% all.vars(o$formula[[3L]]),logical(1)))) stop("Response on predictor side; combination blocked.",call.=FALSE)
  opt<-NULL; scores<-NULL
  if(method%in%c("AICc","AIC")) {
    ic<-tab0[[method]]; if(any(!is.finite(ic))) stop("Information criterion unavailable for at least one candidate.",call.=FALSE)
    w<-exp(-.5*(ic-min(ic))); w<-w/sum(w)
  } else if(method=="equal") w<-rep(1/length(fs),length(fs)) else {
    cv<-attr(tab,"cv_results"); if(any(vapply(cv,function(z) z$status!="complete",logical(1)))) stop("Incomplete held-out predictions; stacking blocked.",call.=FALSE)
    ref<-cv[[1L]]$oof; cols<-c("row","fold","observed","unit","scored","root_row_id")
    if(!all(vapply(cv,function(z) identical(z$oof[,cols],ref[,cols]),logical(1)))) stop("Held-out row or unit mismatch.",call.=FALSE)
    j<-which(ref$scored); pp<-do.call(cbind,lapply(cv,function(z) z$oof$predicted[j])); opt<-.nl_stack_weights(ref$observed[j],pp,ref$unit[j],unit_weighting=="unit")
    if(!opt$converged) stop("Stacking optimization did not meet the scaled duality-gap tolerance.",call.=FALSE)
    w<-opt$weights; scores<-.nl_cv_metrics(ref$observed[j]-drop(pp%*%w),ref$unit[j])
  }
  names(w)<-nm
  dat<-if(is.null(newdata)) fs[[1L]]$data else newdata
  if(!is.data.frame(dat)||!nrow(dat)||any(c(".fitted",".between_variance",".within_variance",".mixture_variance")%in%names(dat))) stop("Invalid prediction data or reserved output names.",call.=FALSE)
  nd<-dat[,setdiff(names(dat),response),drop=FALSE]
  p<-do.call(cbind,lapply(fs,function(o) .nl_validation_predict(o,nd))); colnames(p)<-nm
  v<-NULL
  if(uncertainty=="delta_mixture") {
    v<-do.call(cbind,lapply(fs,function(o) nl_predict(o,newdata=nd,interval="confidence",method="delta")$.se_mean^2)); colnames(v)<-nm
    if(any(!is.finite(v)|v<0)) stop("Invalid component mean variance.",call.=FALSE)
  }
  list(weights=w,predictions=data.frame(dat,.nl_average_moments(p,w,v),check.names=FALSE),components=p,component_variances=v,comparison=tab,optimization=opt,stacking_training_metrics=scores,method=method,unit_weighting=unit_weighting,
       estimand="conditional mean point prediction",note="Fixed-weight mixture moments, not sampling variance of the weighted estimator. No weight-estimation uncertainty, inter-estimator covariance, observation noise, interval coverage or independent ensemble performance claim. Use external or nested validation.")
}
