# 05A: fixed-effect nonlinear least-squares covariance on verified rows.
# All sandwich variants use local Gauss-Newton bread, not observed Hessian.
.nl_covariance_types <- function() c("model","HC0","HC1","HC2","HC3","CR0","CR1")

.nl_covariance_geometry <- function(J,z,tol=1e-8) {
  if(!is.matrix(J)||!is.numeric(J)||any(!is.finite(J))||!is.numeric(z)||
     !is.null(dim(z))||length(z)!=nrow(J)||any(!is.finite(z)))
    stop("Nonfinite or misaligned weighted Jacobian/residuals.",call.=FALSE)
  n <- nrow(J); p <- ncol(J)
  if(p<1L||n<=p) stop("Positive residual degrees of freedom required.",call.=FALSE)
  g <- .nl_jacobian_geometry(J,tol)
  if(g$rank!=p) stop("Weighted Jacobian is rank deficient; covariance unavailable.",call.=FALSE)
  s <- svd(g$scaled_jacobian,nu=p,nv=p)
  # A = (J'J)^(-1) J', computed without normal equations.
  A <- sweep(sweep(s$v,2,s$d,"/"),1,g$column_norms,"/") %*% t(s$u)
  h <- rowSums(s$u^2)
  rss <- sum(z^2)
  if(!is.finite(rss)||rss<=0||any(!is.finite(A))||any(!is.finite(h)))
    stop("Nonpositive residual scale or nonfinite covariance geometry.",call.=FALSE)
  stationarity <- max(abs(crossprod(s$u,z)))/sqrt(rss)
  list(A=A,h=h,rss=rss,n=n,p=p,df=n-p,condition_number=g$condition_number,
       stationarity=stationarity,rank=g$rank,rank_tolerance=tol)
}

.nl_covariance_from_geometry <- function(g,z,type,groups=NULL) {
  n <- g$n; p <- g$p; A <- g$A; h <- g$h
  if(type=="model") return(list(matrix=tcrossprod(A)*(g$rss/g$df),factor=1,clusters=NULL,df=g$df))
  if(type %in% c("HC2","HC3") && any(1-h<=1e-8))
    stop("HC2/HC3 unavailable: leverage too close to one.",call.=FALSE)
  factor <- 1; G <- NULL; df <- g$df
  if(type %in% c("CR0","CR1")) {
    if(!is.atomic(groups)||!is.null(dim(groups))||length(groups)!=n||anyNA(groups)||
       (is.numeric(groups)&&any(!is.finite(groups)))||any(!nzchar(as.character(groups))))
      stop("Cluster identifiers must align with estimation rows.",call.=FALSE)
    G <- length(unique(groups))
    if(G<=p) stop("Cluster covariance requires more independent clusters than parameters.",call.=FALSE)
    if(G<20L) warning("Few independent clusters: CR0/CR1 and t approximations may be unreliable.",call.=FALSE)
    if(type=="CR1") factor <- (G/(G-1))*((n-1)/(n-p))
    S <- rowsum(t(sweep(A,2,z,"*")),group=groups,reorder=FALSE)
    V <- crossprod(S)*factor; df <- G-1L
  } else {
    if(type=="HC1") factor <- n/(n-p)
    adj <- switch(type,HC0=z,HC1=z,HC2=z/sqrt(1-h),HC3=z/(1-h))
    V <- tcrossprod(sweep(A,2,adj,"*"))*factor
  }
  list(matrix=V,factor=factor,clusters=G,df=df)
}

.nl_covariance_bounds <- function(object,b,dat) {
  st <- unlist(object$start)[names(b)]; scale <- abs(b)
  if(length(st)==length(b)&&all(is.finite(st))) scale <- pmax(scale,abs(st))
  scale[scale==0] <- 1
  for(nm in c("lower","upper")) {
    lim <- object$fit_spec$args[[nm]]
    if(is.null(lim)) next
    if(length(lim)==1L) lim <- rep(lim,length(b))
    else if(!is.null(names(lim))) lim <- lim[names(b)]
    if(!is.numeric(lim)||length(lim)!=length(b)||anyNA(lim)) stop("Unverified parameter bounds.",call.=FALSE)
    margin <- if(nm=="lower") b-lim else lim-b
    if(any(margin/scale<=1e-6)) stop("Parameter at or near an optimizer boundary; Wald covariance unavailable.",call.=FALSE)
  }
  pred <- object$metadata$model_predictor
  registered <- !is.null(pred)&&!is.null(object$model)&&
    identical(object$formula[[3L]],.nl_model_formula(object$model,.nl_response_name(object$formula),pred)[[3L]])
  if(registered) {
    .nl_check_model_parameters(object$model,b,dat[[pred]])
    bd <- .nl_boundary_report(object$model,b,scale)
    if(any(bd$near_boundary)) stop("Parameter at or near a scientific boundary; Wald covariance unavailable.",call.=FALSE)
    # Coupled-boundary margins, using the scales of the actual parameters.
    pair <- switch(object$model,hill=c("top","bottom"),log_logistic4=c("top","bottom"),
      brain_cousens=c("top","bottom"),monomolecular=c("Asym","y0"),van_genuchten=c("theta_s","theta_r"),NULL)
    if(!is.null(pair)&& (b[pair[1]]-b[pair[2]])/max(scale[pair])<=1e-6)
      stop("Parameters near a coupled scientific boundary; Wald covariance unavailable.",call.=FALSE)
    if(object$model %in% c("emax","log_logistic4")) {
      q <- if(object$model=="emax") "Emax" else "slope"
      if(abs(b[q])/scale[q]<=1e-6) stop("Degenerate response boundary.",call.=FALSE)
    }
  }
  registered
}

.nl_covariance_report <- function(object,type="model",cluster=NULL,design_confirmed=FALSE) {
  type <- match.arg(type,.nl_covariance_types())
  design_policy <- if(isTRUE(design_confirmed)) .nl_contrast_design(object,type,cluster,design_confirmed) else {
    .nl_require_design_adapter(object); NULL
  }
  if(!inherits(object$fit,"nls")||!object$engine %in% c("nls","nlsLM","multistart","gslnls")||
     !is.null(object$metadata$engine_adapter)||!identical(object$fit_status$state,"converged"))
    stop("No verified converged fixed-effect NLS covariance adapter for this engine.",call.=FALSE)
  if(identical(object$engine,"gslnls") && !identical(object$metadata$loss %||% "default","default"))
    stop("Robust-loss gslnls fits have no Gaussian covariance adapter; refit with loss = \"default\" for this contract.",call.=FALSE)
  if(identical(object$fit_spec$args$algorithm,"plinear"))
    stop("Partially linear native NLS needs a dedicated covariance adapter.",call.=FALSE)
  if(any(vapply(object$provenance$formula_bindings,function(x)!identical(x$state,"scalar"),logical(1))))
    stop("Untracked formula bindings prevent covariance verification.",call.=FALSE)
  s <- .nl_require_sample(object); b <- .nl_coef(object)
  .nl_finite_vector(b,"coefficients",named=TRUE)
  dat <- object$data[s$used_rows,,drop=FALSE]; r <- s$rows; w <- r$weight; z <- r$weighted_residual
  .nl_positive_weights(w,nrow(dat))
  registered <- .nl_covariance_bounds(object,b,dat)
  # Native gradient is already weighted by sqrt(w). Cross-check its column
  # order and scale against independent evaluation of the mean formula.
  J <- object$fit$m$gradient()
  Jref <- if(registered) .nl_registered_jacobian(object$model,dat[[object$metadata$model_predictor]],b) else
    .nl_local_jacobian(object$formula,dat,b,1e-6)
  Jref <- Jref[,names(b),drop=FALSE]*sqrt(w)
  if(!is.matrix(J)||!is.numeric(J)||!identical(dim(J),dim(Jref))||any(!is.finite(J)))
    stop("Native weighted Jacobian is unavailable or misaligned.",call.=FALSE)
  if(!is.null(colnames(J))&&!identical(colnames(J),names(b)))
    stop("Native Jacobian parameter order is unverified.",call.=FALSE)
  err <- vapply(seq_along(b),function(j) max(abs(J[,j]-Jref[,j]))/max(abs(Jref[,j]),.Machine$double.xmin),numeric(1))
  if(any(!is.finite(err)|err>1e-4)) stop("Native weighted Jacobian disagrees with the mean derivative.",call.=FALSE)
  colnames(J) <- names(b)
  g <- .nl_covariance_geometry(J,z)
  if(g$stationarity>1e-3) stop("Weighted score is not sufficiently stationary; covariance unavailable.",call.=FALSE)
  if(!isTRUE(all.equal(as.numeric(stats::df.residual(object$fit)),as.numeric(g$df))))
    stop("Residual degrees of freedom disagree with verified sample.",call.=FALSE)
  native <- stats::vcov(object$fit)
  if(!is.matrix(native)||!is.numeric(native)||!identical(dim(native),c(g$p,g$p))||
     any(!is.finite(native))||anyDuplicated(rownames(native))||anyDuplicated(colnames(native))||
     !setequal(rownames(native),names(b))||!setequal(colnames(native),names(b)))
    stop("Invalid named native covariance matrix.",call.=FALSE)
  native <- native[names(b),names(b),drop=FALSE]
  model <- .nl_covariance_from_geometry(g,z,"model")$matrix
  scale <- sqrt(diag(model)); norm <- tcrossprod(scale)
  if(any(!is.finite(norm)|norm<=0)||max(abs((native-model)/norm))>1e-5)
    stop("Native covariance disagrees with verified Gauss-Newton geometry.",call.=FALSE)
  clustered <- type %in% c("CR0","CR1")
  if(clustered && !is.null(design_policy)) {
    groups <- design_policy$groups[s$used_rows]
  } else if(clustered) {
    if(!is.character(cluster)||length(cluster)!=1L||is.na(cluster)||!cluster %in% names(dat))
      stop("Supply cluster as one explicit column name in the fitted data.",call.=FALSE)
    groups <- dat[[cluster]]
  } else {
    if(!is.null(cluster)) stop("cluster is only used with CR0 or CR1.",call.=FALSE)
    groups <- NULL
  }
  out <- .nl_covariance_from_geometry(g,z,type,groups); V <- out$matrix
  if(any(!is.finite(V))||any(diag(V)<0)) stop("Nonfinite or invalid covariance.",call.=FALSE)
  dimnames(V) <- list(names(b),names(b))
  active <- diag(V)>0
  cov_rank <- 0L
  if(any(active)) {
    sd <- sqrt(diag(V)[active])
    C <- sweep(sweep(V[active,active,drop=FALSE],1,sd,"/"),2,sd,"/")
    if(any(!is.finite(C))) stop("Invalid scaled covariance geometry.",call.=FALSE)
    ev <- svd(C,nu=0,nv=0)$d
    cov_rank <- sum(ev>max(ev)*g$rank_tolerance)
  }
  # Constructed as a cross-product, rather than repairing negative eigenvalues.
  list(schema_version=1L,matrix=V,type=type,engine=object$engine,
    backend_identity=object$backend_record$identity,
    estimand="fixed-effect mean-function coefficients on native parameter scale",
    bread="Gauss-Newton local linearization; correctly specified differentiable mean assumed",
    assumptions=if(clustered) "independent clusters; arbitrary within-cluster covariance; fixed weights" else
      if(type=="model") "independent errors; common variance after sqrt(weight) scaling" else
      "independent observations; heterogeneous variance allowed; fixed weights",
    n=g$n,p=g$p,residual_df=g$df,reference_df=out$df,clusters=out$clusters,cluster_column=if(is.null(design_policy)) cluster else design_policy$cluster_columns,design_policy=design_policy,
    finite_sample_factor=out$factor,rank=g$rank,covariance_rank=cov_rank,rank_tolerance=g$rank_tolerance,
    condition_number=g$condition_number,max_leverage=max(g$h),leverage=stats::setNames(g$h,r$row_id),
    scaled_score=g$stationarity,gradient_relative_error=stats::setNames(err,names(b)),
    sample_status=s$status,n_input=s$n_input,used_rows=s$used_rows,excluded_rows=s$excluded_rows,fit_id=object$provenance$fit_id,
    data_sha256=object$provenance$data_sha256,scientific_validation="not_established")
}

#' Covariance of fixed-effect nonlinear least-squares coefficients
#'
#' @param object An nlrfit with verified NLS, GNLS or NLME estimation rows.
#' @param ... No additional arguments are supported.
#' @param type `model`, `HC0`, `HC1`, `HC2`, `HC3`, `CR0`, or `CR1`.
#' @param cluster Column name of independent cluster identifiers for CR methods.
#' @param details Return the covariance and its evidence contract as a list.
#' @return A named covariance matrix or, with details, a list containing the matrix and diagnostics.
#' @details Sandwich variants use Gauss-Newton bread and local leverage, not an exact nonlinear Hessian or a guarantee of coverage. GNLS supports only model covariance for verified complete rows and constant mean parameters; NLME model covariance is the native fixed-effect covariance, not conditional coefficient covariance; details reports random-effect covariance separately. Declared designs and other backends require separate adapters. Classical covariance assumes relative inverse-variance weights. See `nl_confint()` for approximate Wald intervals.
#' @examples
#' x <- rep(seq(1, 12, length.out=10), 24)
#' d <- data.frame(x=x, y=8*x/(2+x)+0.08*sin(seq_along(x)), g=rep(1:24, each=10))
#' f <- nl_fit(y~a*x/(b+x), d, start=list(a=7,b=1), engine="nls")
#' vcov(f)
#' vcov(f, type="HC3", details=TRUE)
#' vcov(f, type="CR1", cluster="g")
#' @exportS3Method vcov nlrfit
vcov.nlrfit <- function(object, ..., type=c("model","HC0","HC1","HC2","HC3","CR0","CR1"), cluster=NULL, details=FALSE) {
  if(length(list(...))) stop("Unsupported covariance arguments.",call.=FALSE)
  if(!is.logical(details)||length(details)!=1L||is.na(details)) stop("details must be TRUE or FALSE.",call.=FALSE)
  ans <- if(identical(object$engine,"gnls")) .nl_gnls_report(object,match.arg(type),cluster) else if(identical(object$engine,"nlme")) .nl_mixed_report(object,match.arg(type),cluster) else .nl_covariance_report(object,match.arg(type),cluster)
  if(details) ans else ans$matrix
}

# Descriptive scope matrix; not evidence of backend installation or execution.
.nl_covariance_policy <- function() {
  engine <- c(.nl_backend_registry()$engine,"custom")
  target <- ifelse(engine %in% c("nls","nlsLM","multistart","gslnls"),
    "fixed-effect mean-function coefficients",
    ifelse(engine=="gnls","GLS mean coefficients conditional on variance/correlation estimation",
    ifelse(engine=="robust","resistant-estimator functional; score and tuning specific",
    ifelse(engine=="quantile","conditional quantile coefficients; not mean coefficients",
    ifelse(engine=="nlme","population fixed effects; not individual random effects",
    ifelse(engine=="saemix","population parameters and random-effect distribution",
    ifelse(engine=="brms","posterior draws on explicitly declared scale",
    ifelse(engine=="nlmixr2","population dynamics and random-effect parameters",
    ifelse(engine=="deSolve","deterministic trajectory; no sampling covariance",
    ifelse(engine %in% c("RTMB","BayesRTMB"),"model-specific likelihood parameters and transformed coordinates",
    ifelse(engine=="ctsmTMB","state-space likelihood parameters; filtering uncertainty separate",
    ifelse(engine=="qrNLMM","conditional quantile and random-effect structure",
    ifelse(engine=="drcte","interval-censored event-time model parameters",
    ifelse(engine=="custom","adapter-defined target; no generic covariance",
      "method-specific mechanistic/learned parameters"))))))))))))))
  local_nls <- engine %in% c("nls","nlsLM","multistart","gslnls")
  data.frame(engine=engine,target=target,
    policy=ifelse(local_nls,"local_NLS_contract_conditional",
      ifelse(engine=="gnls","GNLS_plugin_mean_contract_conditional",
      ifelse(engine=="nlme","NLME_native_fixed_effect_covariance",
        "no_generic_frequentist_adapter"))),
    methods=ifelse(local_nls,paste(.nl_covariance_types(),collapse=";"),
      ifelse(engine %in% c("gnls","nlme"),"model","none")),
    scientific_validation=rep("not_established",length(engine)),stringsAsFactors=FALSE)
}
