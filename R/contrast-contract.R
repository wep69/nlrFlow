# 05B: local Wald inference for explicit contrasts in one common fit.
.nl_contrast_design <- function(object,type,cluster,design_confirmed) {
  .nl_validate_nlrfit(object)
  if(is.null(object$design)) {
    if(!is.null(design_confirmed) && !identical(design_confirmed,FALSE)) stop('No declared design to confirm.',call.=FALSE)
    return(NULL)
  }
  if(!identical(design_confirmed,TRUE)) stop('Declared design requires explicit design_confirmed=TRUE for this contrast adapter.',call.=FALSE)
  d <- object$design; s <- d$spec; k <- d$row_keys
  .nl_require_sample(object,full=TRUE)
  if(!d$type %in% c('DIC','DBC','factorial') || d$independence!='declared_resampling_units' || length(d$flags) ||
     anyDuplicated(k$experimental_unit) || length(d$nested) || length(d$crossed) || length(c(s$random,s$time,s$site,s$whole_plot,s$subplot,s$row,s$column)))
    stop('Design adapter requires complete simple DIC, DBC or factorial data, one row per experimental unit and declared independence.',call.=FALSE)
  rhs <- all.vars(object$formula[[3L]])
  if(!all(c(s$treatment,s$block) %in% rhs)) stop('Mean formula must explicitly include declared treatment and block variables.',call.=FALSE)
  if(any(!vapply(d$assignment,function(a) setequal(a,s$experimental_unit),logical(1)))) stop('Treatment assignment must use experimental units.',call.=FALSE)
  if(d$type=='DBC') {
    if(!type %in% c('CR0','CR1') || !is.null(cluster) || !setequal(s$resampling_unit,s$block))
      stop('DBC requires CR0/CR1 with the declared block as independent cluster; omit cluster.',call.=FALSE)
  } else {
    if(length(s$block) || !type %in% c('model','HC0','HC1','HC2','HC3') || !is.null(cluster) || anyDuplicated(k$resampling_unit))
      stop('DIC/factorial requires independent experimental units and model/HC covariance.',call.=FALSE)
  }
  list(type=d$type,groups=if(d$type=='DBC') k$resampling_unit else NULL,
       cluster_columns=if(d$type=='DBC') s$block else NULL,
       assumption='User confirms mean specification and independence at declared units; not a randomization audit.')
}
.nl_contrast_matrix <- function(L,b) {
  if(!is.numeric(L)||!length(L)||any(!is.finite(L))||(!is.null(dim(L))&&!is.matrix(L))) stop('Contrast must be finite and numeric.',call.=FALSE)
  if(is.null(dim(L))) L <- matrix(L,nrow=1L,dimnames=list(NULL,names(L)))
  if(is.null(colnames(L))) {
    if(ncol(L)!=length(b)) stop('L columns must match coefficients, or provide coefficient names.',call.=FALSE)
    colnames(L) <- names(b)
  }
  cn <- colnames(L)
  if(anyNA(cn)||any(!nzchar(cn))||anyDuplicated(cn)||!all(cn %in% names(b))) stop('Invalid contrast coefficient names.',call.=FALSE)
  M <- matrix(0,nrow(L),length(b),dimnames=list(rownames(L),names(b)))
  M[,cn] <- L; M
}
.nl_contrast_function <- function(fun,b,gradient=NULL) {
  if(!is.function(fun)) stop('functional must be a deterministic function of named coefficients.',call.=FALSE)
  ev <- function(z) {v <- fun(z); .nl_finite_vector(v,'Functional value'); v}
  est <- ev(b); nm <- names(est)
  if(!identical(ev(b),est)) stop('Functional is not deterministic at the estimate.',call.=FALSE)
  # Extrapolate each one-sided slope to zero step before testing smoothness.
  # The raw left/right difference is O(h) even at a smooth stationary point.
  .nl_finite_vector(b,'Functional coefficients',named=TRUE)
  J <- noise <- matrix(0,length(est),length(b),dimnames=list(nm,names(b)))
  close <- function(a,c,roundoff) all(is.finite(c(a,c,roundoff))) &&
    all(abs(a-c)<=1e-3*pmax(abs(a),abs(c),1e-7)+roundoff)
  for(j in seq_along(b)) {
    hs <- .Machine$double.eps^(1/3)*max(abs(b[j]),1)*c(4,2,1)
    slopes <- lapply(hs,function(h) {
      bp <- bm <- b; bp[j] <- b[j]+h; bm[j] <- b[j]-h
      hp <- bp[j]-b[j]; hm <- b[j]-bm[j]
      if(any(!is.finite(c(bp[j],bm[j],hp,hm)))||hp<=0||hm<=0) stop('Functional derivative step is not representable.',call.=FALSE)
      vp <- ev(bp); vm <- ev(bm)
      if(length(vp)!=length(est)||length(vm)!=length(est)||!identical(names(vp),nm)||!identical(names(vm),nm)) stop('Functional output changed shape or names.',call.=FALSE)
      list(a=(vp-est)/hp,c=(est-vm)/hm,central=(vp-vm)/(hp+hm),hp=hp,hm=hm,
           noise=32*.Machine$double.eps*pmax(abs(vp),abs(vm),abs(est),.Machine$double.xmin)/min(hp,hm))
    })
    extrap <- function(coarse,fine) {
      rp <- fine$hp/coarse$hp; rm <- fine$hm/coarse$hm
      if(any(!is.finite(c(rp,rm)))||rp<=0||rp>=1||rm<=0||rm>=1) stop('Functional derivative step is not representable.',call.=FALSE)
      list(a=(fine$a-rp*coarse$a)/(1-rp),c=(fine$c-rm*coarse$c)/(1-rm),
           noise=(fine$noise+max(rp,rm)*coarse$noise)/(1-max(rp,rm)))
    }
    q1 <- extrap(slopes[[1L]],slopes[[2L]]); q2 <- extrap(slopes[[2L]],slopes[[3L]])
    n <- 2*(q1$noise+q2$noise)
    if(!close(q2$a,q2$c,n)) stop('Functional derivative is locally unstable or nonsmooth.',call.=FALSE)
    if(!close(q1$a,q2$a,n)||!close(q1$c,q2$c,n)||
       !close(slopes[[2L]]$central,slopes[[3L]]$central,n)||
       !close((q2$a+q2$c)/2,slopes[[3L]]$central,n)) stop('Functional derivative failed step-size check.',call.=FALSE)
    J[,j] <- slopes[[3L]]$central; noise[,j] <- n
  }
  if(!is.null(gradient)) {
    if(!is.function(gradient)) stop('gradient must be a function.',call.=FALSE)
    G <- gradient(b)
    if(!is.matrix(G)||!is.numeric(G)||!identical(dim(G),dim(J))||!identical(colnames(G),names(b))||!close(G,J,noise)) stop('Analytic functional gradient disagrees with local checks.',call.=FALSE)
    J <- G
  }
  list(estimate=est,J=J)
}
.nl_wald_contrast <- function(est,J,cv,level,null=0,adjust='none',joint=FALSE) {
  adjust <- match.arg(adjust,c('none','holm','bonferroni','BH','BY','hochberg','hommel'))
  if(!is.numeric(null)||!length(null)||any(!is.finite(null))||!length(null)%in%c(1L,length(est))) stop('null must be finite scalar or match the contrast count.',call.=FALSE)
  if(!is.logical(joint)||length(joint)!=1L||is.na(joint)) stop('joint must be TRUE or FALSE.',call.=FALSE)
  est <- as.numeric(est); null <- as.numeric(rep_len(null,length(est))); D <- J %*% cv$matrix %*% t(J)
  if(any(!is.finite(D))||any(diag(D)<0)) stop('Invalid contrast covariance.',call.=FALSE)
  se <- unname(sqrt(diag(D))); df <- cv$reference_df; statistic <- ifelse(se>0,(est-null)/se,NA_real_)
  p <- 2*stats::pt(-abs(statistic),df); crit <- stats::qt((1+level)/2,df)
  # Pointwise intervals always retained; Bonferroni simultaneous intervals are separate.
  bc <- stats::qt(1-(1-level)/(2*length(est)),df)
  ans <- data.frame(contrast=seq_along(est),estimate=as.numeric(est),se=se,lower=est-crit*se,upper=est+crit*se,
    statistic=statistic,df=df,p_value=p,method='approximate Wald t',null=null,p_adjusted=stats::p.adjust(p,method=adjust,n=length(est)),
    adjustment=adjust,bonferroni_lower=est-bc*se,bonferroni_upper=est+bc*se,covariance=cv$type)
  if(any(se==0)) ans[se==0,c('lower','upper','bonferroni_lower','bonferroni_upper')] <- NA_real_
  attr(ans,'contrast_covariance') <- D; attr(ans,'scientific_validation') <- 'not_established'
  attr(ans,'contrast_contract') <- list(fit_id=cv$fit_id,design_policy=cv$design_policy,reference_df=df,
    covariance=cv$type,cluster_columns=cv$cluster_column,gradient=J,level=level,
    family_size=length(est),scope='specified finite family; local Wald approximation')
  if(joint) {
    if(any(se<=0)) stop('Joint test requires positive contrast variances.',call.=FALSE)
    C <- D/tcrossprod(se); e <- eigen((C+t(C))/2,symmetric=TRUE)
    q <- length(est)
    if(min(e$values)<=max(e$values)*1e-8) stop('Joint contrast covariance is rank deficient; supply independent contrasts.',call.=FALSE)
    v <- (est-null)/se; F <- sum(drop(crossprod(e$vectors,v))^2/e$values)/q
    attr(ans,'joint_test') <- list(statistic=F,df1=q,df2=df,p_value=stats::pf(F,q,df,lower.tail=FALSE),method='approximate Wald F')
  }
  ans
}

# Fixed covariate pairs, evaluated under one fitted mean model. Marginal range
# checks are not evidence of joint support or causal comparability.
.nl_curve_pair_data <- function(object,newdata,reference) {
  s <- .nl_require_sample(object); dat <- object$data[s$used_rows,,drop=FALSE]
  b <- .nl_coef(object); vars <- intersect(setdiff(all.vars(object$formula[[3L]]),names(b)),names(dat))
  for(z in list(newdata,reference)) {
    if(!is.data.frame(z)||!nrow(z)||anyDuplicated(names(z))||!setequal(names(z),vars)||any(names(b)%in%names(z)))
      stop('Curve pairs must provide exactly the fitted mean covariate columns.',call.=FALSE)
    for(v in vars) {
      a <- dat[[v]]; x <- z[[v]]
      ordinary_numeric <- function(z) !is.object(z) && is.null(dim(z)) &&
        typeof(z) %in% c('integer','double')
      compatible <- identical(class(a),class(x)) ||
        (ordinary_numeric(a) && ordinary_numeric(x))
      if(anyNA(x)||!is.atomic(x)||!is.null(dim(x))||!compatible) stop('Curve covariate classes or values are incompatible.',call.=FALSE)
      if(is.numeric(a)) {
        if(any(!is.finite(x))||any(x<min(a)|x>max(a))) stop('Curve covariate outside marginal estimation support.',call.=FALSE)
      } else if(any(!x %in% a)|| (is.factor(a)&&!identical(levels(a),levels(x)))) stop('Unknown curve covariate level.',call.=FALSE)
    }
  }
  if(nrow(newdata)!=nrow(reference)) stop('Curve pairs require equal row counts.',call.=FALSE)
  # Treat categorical and numeric treatment levels as observed assignments.
  if(!is.null(object$design)) for(v in intersect(object$design$spec$treatment,vars)) {
    if(any(!newdata[[v]] %in% dat[[v]])||any(!reference[[v]] %in% dat[[v]])) stop('Curve comparison treatment levels must be observed.',call.=FALSE)
  }
  invisible(TRUE)
}
