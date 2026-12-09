# 07B: explicit mixed-effects targets, separate from NLS uncertainty.
.nl_mixed_sample <- function(object,ans) {
  f <- object$fit; d <- object$data; sp <- object$fit_spec
  if(!inherits(f,"nlme")||is.null(sp)||!is.null(sp$args$subset)||!is.null(sp$args$naPattern)||
     !is.null(f$na.action)||!isTRUE(ans$n_used==nrow(d))||anyDuplicated(names(d))||
     !inherits(object$formula,"formula")||!is.symbol(object$formula[[2L]])) return(ans)
  y <- d[[as.character(object$formula[[2L]])]]; fv <- f$fitted; r <- f$residuals
  if(!is.numeric(y)||length(y)!=nrow(d)||!is.matrix(fv)||!is.matrix(r)||!identical(dim(fv),dim(r))||
     !identical(rownames(fv),rownames(d))||!identical(rownames(r),rownames(d))||
     !is.data.frame(f$groups)||!identical(rownames(f$groups),rownames(d))||
     ncol(fv)!=ncol(f$groups)+1L||any(!is.finite(c(y,fv,r)))) return(ans)
  if(!all(vapply(seq_len(ncol(fv)),function(j) .nl_equal_numeric(y-fv[,j],r[,j]),logical(1)))) return(ans)
  ans$status <- "full_input_nlme"; ans$reason <- "named native residual, fitted and group rows; response identity at all levels"
  ans$used_rows <- seq_len(nrow(d)); ans$excluded_rows <- integer()
  ans$rows <- data.frame(input_row=ans$used_rows,row_id=rownames(d),response=y,
    population_zero=fv[,1L],conditional=fv[,ncol(fv)],residual=r[,ncol(r)],stringsAsFactors=FALSE)
  ans$native_sha256 <- digest::digest(list(f$coefficients,f$varFix,f$sigma,f$logLik,f$groups,
    f$apVar,f$fixDF,fv,r,lapply(f$modelStruct,function(z) stats::coef(z))),algo="sha256",serialize=TRUE)
  ans
}
.nl_mixed_report <- function(object,type="model",cluster=NULL) {
  .nl_validate_nlrfit(object); .nl_require_design_adapter(object)
  if(!identical(object$engine,"nlme")||type!="model"||!is.null(cluster)) stop("Only native NLME fixed-effect covariance is supported.",call.=FALSE)
  f <- object$fit; s <- object$provenance$sample; a <- object$fit_spec$args
  if(!identical(s$status,"full_input_nlme")||length(object$backend_record$warnings)||isTRUE(a$control$returnObject)||
     !is.finite(f$logLik)||!is.finite(f$sigma)||f$sigma<=0) stop("NLME needs complete verified rows, finite likelihood and no recorded warnings or returnObject.",call.=FALSE)
  b <- nlme::fixef(f); .nl_finite_vector(b,"fixed effects",named=TRUE)
  V <- stats::vcov(f)
  if(!is.matrix(V)||!setequal(rownames(V),names(b))||!setequal(colnames(V),names(b))||any(!is.finite(V))) stop("Invalid fixed-effect covariance.",call.=FALSE)
  V <- V[names(b),names(b),drop=FALSE]
  if(!isTRUE(all.equal(V,t(V),tolerance=1e-9))||inherits(try(chol(V),silent=TRUE),"try-error")) stop("Fixed-effect covariance is not positive definite.",call.=FALSE)
  # pdMatrix is relative to residual variance. getVarCov.lme rejects nlme.
  D <- lapply(f$modelStruct$reStruct,function(z) nlme::pdMatrix(z)*f$sigma^2)
  if(!length(D)||any(vapply(D,function(z) !is.matrix(z)||any(!is.finite(z))||
    !isTRUE(all.equal(z,t(z),tolerance=1e-9))||inherits(try(chol(z),silent=TRUE),"try-error"),logical(1)))) stop("Invalid random-effect covariance.",call.=FALSE)
  re <- nlme::ranef(f)
  list(matrix=V,fixed_effects=b,random_covariance=D,random_effects=re,
    group_counts=vapply(f$groups,function(g) length(unique(g)),integer(1)),
    residual_sigma=f$sigma,fixed_covariance_condition=kappa(V,exact=TRUE),random_covariance_condition=vapply(D,function(z) kappa(z,exact=TRUE),numeric(1)),approx_variance_status=if(is.matrix(f$apVar)) "native matrix returned" else "unavailable",
    estimand="population fixed-effect coefficients, native linearization",
    convergence=object$fit_status$state,scientific_validation="not_established")
}
# Standard normal Gauss-Hermite via the symmetric Jacobi matrix.
.nl_mixed_gh <- function(order,q) {
  .nl_count(order,"quadrature_order",3L)
  if(order>25L||q<1L||q>3L) stop("Quadrature order <=25 and one to three random effects required.",call.=FALSE)
  A <- matrix(0,order,order); i <- seq_len(order-1L)
  A[cbind(i,i+1L)] <- A[cbind(i+1L,i)] <- sqrt(i)
  e <- eigen(A,symmetric=TRUE); w <- e$vectors[1L,]^2
  idx <- as.matrix(expand.grid(rep(list(seq_len(order)),q),KEEP.OUT.ATTRS=FALSE))
  list(z=matrix(e$values[idx],nrow(idx),q),w=apply(matrix(w[idx],nrow(idx),q),1,prod))
}
.nl_mixed_moments <- function(fun,b,D,order,n) {
  Q <- .nl_mixed_gh(order,nrow(D)); U <- chol(D)
  E <- Q$z%*%U; mu <- numeric(n); m2 <- numeric(n)
  if(n*nrow(E)>2e6) stop("Mixed quadrature size exceeds limit.",call.=FALSE)
  # Online weighted central second moment avoids catastrophic cancellation.
  total <- 0
  for(i in seq_len(nrow(E))) {
    p <- b; p[rownames(D)] <- p[rownames(D)]+E[i,]; y <- fun(p)
    if(!is.numeric(y)||!is.null(dim(y))||length(y)!=n||any(!is.finite(y))) stop("Nonfinite or misaligned Gaussian quadrature response; no nodes discarded.",call.=FALSE)
    wi <- Q$w[i]; if(wi<=0) stop("Invalid quadrature weight.",call.=FALSE)
    next_total <- total+wi; delta <- y-mu; mu <- mu+wi/next_total*delta
    m2 <- m2+wi*delta*(y-mu); total <- next_total
  }
  if(any(!is.finite(c(mu,m2)))||any(m2< -1e-10)) stop("Invalid integrated moments.",call.=FALSE)
  list(mean=mu,sd=sqrt(pmax(0,m2/total)),nodes=nrow(E))
}
.nl_mixed_predict <- function(object,dat,target,order,confirmed,interval,level,method,band,allow_extrapolation) {
  cv <- .nl_mixed_report(object); f <- object$fit; b <- cv$fixed_effects; train <- object$data
  fixed <- object$fit_spec$args$fixed; fixed <- if(inherits(fixed,"formula")) list(fixed) else fixed
  if(!is.list(fixed)||!length(fixed)||!all(vapply(fixed,function(z) inherits(z,"formula")&&length(z)==3L&&identical(as.character(z[[3L]]),"1"),logical(1)))||
     !setequal(unlist(lapply(fixed,function(z) all.vars(z[[2L]]))),names(b))||
     length(cv$random_covariance)!=1L||ncol(f$groups)!=1L) stop("Explicit mixed targets require constant fixed parameters and one grouping level.",call.=FALSE)
  D <- cv$random_covariance[[1L]]; re <- cv$random_effects; gn <- names(f$groups)[1L]
  if(!gn%in%names(train)||!identical(as.character(f$groups[[1L]]),as.character(train[[gn]]))||
     !is.data.frame(re)||!setequal(colnames(re),rownames(D))||!identical(rownames(D),colnames(D))||
     !all(rownames(D)%in%names(b))||anyDuplicated(rownames(re))||!setequal(rownames(re),unique(as.character(train[[gn]])))||
     any(!is.finite(as.matrix(re)))) stop("Random effects cannot be mapped to named parameter intercepts and groups.",call.=FALSE)
  vars <- setdiff(all.vars(object$formula[[3L]]),names(b))
  if(any(names(b)%in%names(train))||any(names(b)%in%names(dat))||!all(vars%in%names(train))||!all(vars%in%names(dat))||anyDuplicated(names(dat))) stop("Ambiguous parameter or missing prediction covariate.",call.=FALSE)
  check <- function(p,d) {
    y <- .nl_rhs_eval(object$formula,d,p)
    if(!is.numeric(y)||!is.null(dim(y))||length(y)!=nrow(d)||any(!is.finite(y))) stop("Invalid mixed mean evaluation.",call.=FALSE)
    as.numeric(y)
  }
  # Restrict to a formula whose fixed and conditional evaluation agrees with backend rows.
  conditional <- function(d) {
    if(!gn%in%names(d)||anyNA(d[[gn]])||any(!as.character(d[[gn]])%in%rownames(re))) stop("Conditional prediction requires known fitted group identifiers.",call.=FALSE)
    y <- numeric(nrow(d)); for(g in unique(as.character(d[[gn]]))) {
      ii <- which(as.character(d[[gn]])==g); p <- b; p[rownames(D)] <- p[rownames(D)]+as.numeric(re[g,rownames(D),drop=TRUE]); y[ii] <- check(p,d[ii,,drop=FALSE])
    }; y
  }
  s <- object$provenance$sample$rows
  if(!.nl_equal_numeric(check(b,train),s$population_zero)||!.nl_equal_numeric(conditional(train),s$conditional)) stop("Mixed formula does not reproduce backend fitted values.",call.=FALSE)
  outside <- rep(FALSE,nrow(dat))
  for(v in vars) {
    x <- dat[[v]]; tr <- train[[v]]
    if(!is.numeric(x)||!is.numeric(tr)||any(!is.finite(c(x,tr)))) stop("Explicit mixed predictions require numeric mean covariates.",call.=FALSE)
    outside <- outside|x<min(tr)|x>max(tr)
  }
  if(any(outside)&&!allow_extrapolation) stop("Prediction outside marginal estimation support.",call.=FALSE)
  if(any(outside)) warning("Prediction outside marginal estimation support.",call.=FALSE)
  fn <- function(p) check(p,dat); info <- list(target=target,scientific_validation="not_established",convergence=cv$convergence,
    extrapolated_rows=which(outside),group_column=gn)
  if(target=="conditional") {
    if(interval!="none") stop("Conditional prediction intervals require uncertainty of estimated random effects.",call.=FALSE)
    y <- conditional(dat)
  } else if(target=="zero") y <- fn(b) else {
    if(!isTRUE(confirmed)) stop("Confirm Gaussian random-effect integration and finite response moments with mixed_confirmed=TRUE.",call.=FALSE)
    if(order>23L) stop("Use quadrature_order <=23 to allow the second-order check.",call.=FALSE)
    m <- .nl_mixed_moments(fn,b,D,order,nrow(dat)); m2 <- .nl_mixed_moments(fn,b,D,order+2L,nrow(dat))
    error <- max(abs(c(m$mean-m2$mean,m$sd-m2$sd))/pmax(1,abs(c(m2$mean,m2$sd))))
    if(!is.finite(error)||error>1e-5) stop("Mixed quadrature refinement did not agree; increase order or use a dedicated integration method.",call.=FALSE)
    y <- m2$mean; info$between_group_sd <- m2$sd; info$quadrature_nodes <- c(m$nodes,m2$nodes); info$refinement_error <- error
    info$assumption <- "unconditional Gaussian random effects; plug-in D; not existing-group conditional mean"
    fn0 <- fn; fn <- function(p) .nl_mixed_moments(fn0,p,D,order+2L,nrow(dat))$mean
  }
  out <- data.frame(dat,.fitted=y,check.names=FALSE)
  if(interval!="none") {
    if(interval!="confidence"||method!="delta") stop("Mixed effects supports only delta mean confidence intervals, not new-observation intervals.",call.=FALSE)
    g <- .nl_contrast_function(fn,b)$J; se <- sqrt(pmax(0,rowSums((g%*%cv$matrix)*g)))
    if(any(!is.finite(se)|se<=0)) stop("Invalid mixed mean standard errors.",call.=FALSE)
    family_size <- if(band=="simultaneous") nrow(dat) else 1L
    q <- stats::qnorm(1-(1-level)/(2*family_size))
    out$.lower <- y-q*se; out$.upper <- y+q*se; out$.se_mean <- se
    info$interval <- "plug-in normal delta; D and residual structure treated as known; finite grid Bonferroni for simultaneous"
    info$level <- level; info$band <- band
  }
  attr(out,"mixed_prediction") <- info; attr(out,"parent_fit_id") <- object$provenance$fit_id; out
}
# SAEM native stored targets only; newdata may silently change native target.
.nl_saem_sample <- function(object,ans) {
  f <- object$fit; d <- object$data; meta <- object$metadata
  if(!inherits(f,"SaemixObject")||!isTRUE(meta$saem_contract)) return(ans)
  tryCatch({
    sd <- f["data"]; nd <- sd["data"]; sm <- f["model"]; r <- f["results"]
    vars <- unique(c(meta$id,meta$predictor,meta$response,meta$covariates))
    if(!identical(sm["modeltype"],"structural")&&!identical(sm["modeltype"],"regression")) return(ans)
    if(!identical(sm["error.model"],"constant")||!is.data.frame(nd)||nrow(nd)!=nrow(d)||!all(vars%in%names(nd))) return(ans)
    if(!all(vapply(vars,function(v) if(is.numeric(d[[v]])) .nl_equal_numeric(nd[[v]],d[[v]]) else identical(as.character(nd[[v]]),as.character(d[[v]])),logical(1)))) return(ans)
    vals <- lapply(c("ppred","ypred","ipred","icpred"),function(k) r[k]); names(vals) <- c("ppred","ypred","ipred","icpred")
    ans$status <- "full_input_saemix_order"; ans$reason <- "native data and input columns agree in sequence; stored targets only"
    ans$n_used <- nrow(d); ans$used_rows <- seq_len(nrow(d)); ans$excluded_rows <- integer()
    ans$native_sha256 <- digest::digest(list(vals,r["fixed.effects"],r["omega"],r["respar"]),algo="sha256",serialize=TRUE)
    ans
  },error=function(e) ans)
}
.nl_saem_predict <- function(object,dat,target,interval) {
  .nl_validate_nlrfit(object); .nl_require_design_adapter(object)
  if(interval!="none"||!identical(dat,object$data)||!identical(object$provenance$sample$status,"full_input_saemix_order")) stop("SAEM explicit predictions require original aligned data and no intervals; newdata adapter pending.",call.=FALSE)
  key <- switch(target,zero="ppred",marginal="ypred",conditional="ipred",conditional_mean="icpred")
  y <- object$fit["results"][key]
  if(!is.numeric(y)||!is.null(dim(y))||length(y)!=nrow(dat)||any(!is.finite(y))) stop("Requested SAEM stored prediction is unavailable or misaligned.",call.=FALSE)
  out <- data.frame(dat,.fitted=as.numeric(y),check.names=FALSE)
  attr(out,"mixed_prediction") <- list(target=target,native_target=key,convergence=object$fit_status$state,scientific_validation="not_established",note="native SAEM stored target, not independently integrated")
  attr(out,"parent_fit_id") <- object$provenance$fit_id; out
}
.nl_mixed_diagnose <- function(object) {
  if(object$engine=="nlme") {
    cv <- .nl_mixed_report(object); s <- object$provenance$sample$rows
    pred <- s$conditional; r <- s$residual
    extra <- list(fixed_effects=cv$fixed_effects,random_covariance=cv$random_covariance,random_effects=cv$random_effects,group_counts=cv$group_counts,
      covariance_fixed=cv$matrix,fixed_covariance_condition=cv$fixed_covariance_condition,random_covariance_condition=cv$random_covariance_condition,variance_parameter_status=cv$approx_variance_status,population_zero=s$population_zero,row_map=s)
  } else {
    z <- .nl_saem_predict(object,object$data,"conditional","none"); pred <- z$.fitted
    r <- object$data[[object$metadata$response]]-pred
    extra <- list(native_target="ipred",row_map=object$provenance$sample$used_rows)
  }
  sr <- if(mean(r^2)>0) r/sqrt(mean(r^2)) else rep(NA_real_,length(r))
  structure(c(list(residuals=r,fitted=pred,residual_type="conditional raw response",standardized=sr,
    rmse=sqrt(mean(r^2)),mean_residual=mean(r),acf=numeric(),
    normal_score_correlation=NA_real_,residual_fitted_correlation=NA_real_,variance_log_slope=NA_real_,
    convergence=object$fit_status$state,warnings=c(object$backend_record$warnings,"No mixed convergence or predictive calibration certification."),scientific_validation="not_established"),extra),class="nlrdiag")
}
