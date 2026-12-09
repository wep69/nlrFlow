# 07D: independent Gaussian observation mechanisms; no generic NLS inference.
.nl_obs_input <- function(formula, data, start) {
  if(!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data))) stop("Nonempty data frame with unique columns required.",call.=FALSE)
  if(!inherits(formula,"formula") || length(formula)!=3L || !is.symbol(formula[[2L]])) stop("An explicit response column is required.",call.=FALSE)
  b <- unlist(start); .nl_finite_vector(b,"start",named=TRUE)
  if(any(names(b)%in%c(names(data),"sigma","log_sigma"))) stop("Parameter names overlap data columns or reserved scale names.",call.=FALSE)
  resp <- as.character(formula[[2L]]); y <- data[[resp]]; n <- nrow(data)
  if(!is.numeric(y)||!is.null(dim(y))||length(y)!=n) stop("Numeric response must align with data.",call.=FALSE)
  rhs <- all.vars(formula[[3L]])
  if(resp%in%rhs) stop("Response must not enter the mean formula.",call.=FALSE)
  cols <- intersect(rhs,names(data))
  if(any(!stats::complete.cases(data[,cols,drop=FALSE])) || any(vapply(data[cols],function(z) is.numeric(z)&&any(!is.finite(z)),logical(1)))) stop("Complete finite model predictors required.",call.=FALSE)
  .nl_quantile_rhs(formula,data,b)
  list(b=b,y=y,n=n,p=length(b))
}
.nl_obs_vector <- function(z,data,label) {
  if(is.character(z)&&length(z)==1L&&!is.na(z)&&z%in%names(data)) z <- data[[z]]
  if(!is.numeric(z)||!is.null(dim(z))||!length(z)%in%c(1L,nrow(data))) stop(label," must be numeric, scalar, row-aligned or a numeric column name.",call.=FALSE)
  rep_len(z,nrow(data))
}
.nl_obs_sigma <- function(s) {
  if(!is.numeric(s)||length(s)!=1L||!is.finite(s)||s<=0) stop("sigma_start must be a single positive finite number.",call.=FALSE)
  invisible(s)
}
.nl_obs_loglik <- function(y,mu,sd,lo,up,status=NULL) {
  if(is.null(status)) return(stats::dnorm(y,mu,sd,log=TRUE)-.nl_normal_interval_logprob(lo,up,mu,sd))
  ll <- numeric(length(y)); i <- status=="none"; ll[i] <- stats::dnorm(y[i],mu[i],sd,log=TRUE)
  i <- status=="left"; ll[i] <- stats::pnorm(up[i],mu[i],sd,log.p=TRUE)
  i <- status=="right"; ll[i] <- stats::pnorm(lo[i],mu[i],sd,lower.tail=FALSE,log.p=TRUE)
  i <- status=="interval"; if(any(i)) ll[i] <- .nl_normal_interval_logprob(lo[i],up[i],mu[i],sd)
  ll
}
.nl_obs_fit <- function(formula,data,b,y,lo,up,status,sigma_start,control) {
  p <- length(b); n <- length(y); bad <- .Machine$double.xmax/100
  exact <- if(is.null(status)) rep(TRUE,n) else status=="none"
  ordinary <- if(is.null(status)) all(lo==-Inf & up==Inf) else all(exact)
  mu0 <- .nl_quantile_rhs(formula,data,b)
  if(is.null(sigma_start)) {
    r <- y[exact]-mu0[exact]; sigma_start <- if(length(r)) sqrt(mean(r^2)) else 1
    if(!is.finite(sigma_start)||sigma_start<=0) sigma_start <- 1
  }
  .nl_obs_sigma(sigma_start)
  eval_ll <- function(z) {
    mu <- .nl_quantile_rhs(formula,data,stats::setNames(z[seq_len(p)],names(b)))
    sd <- exp(z[p+1L]); if(!is.finite(sd)||sd<=0) stop("Invalid scale")
    .nl_obs_loglik(y,mu,sd,lo,up,status)
  }
  obj <- function(z) tryCatch({ll <- eval_ll(z); v <- -sum(ll); if(all(is.finite(ll))&&is.finite(v)&&v<bad) v else bad},error=function(e) bad)
  ss <- unique(sigma_start*c(1,.25,4,16)); ss <- ss[is.finite(ss)&ss>0]
  starts <- lapply(ss,function(s) c(b,log_sigma=log(s)))
  # Ordinary NLS is a reference only for fully observed, untruncated data.
  if(ordinary) {
    pre <- try(stats::nls(formula,data=data,start=as.list(b)),silent=TRUE)
    if(!inherits(pre,"try-error")) {
      bp <- stats::coef(pre)[names(b)]; sp <- sqrt(mean(stats::residuals(pre)^2))
      if(all(is.finite(bp))&&is.finite(sp)&&sp>0) starts <- c(starts,list(c(bp,log_sigma=log(sp))))
    }
  }
  fits <- lapply(starts,function(z) tryCatch(stats::optim(z,obj,method="BFGS",control=control),error=function(e) e))
  ok <- vapply(fits,.nl_optim_ok,logical(1))
  vals <- vapply(fits,function(z) if(.nl_optim_ok(z)) z$value else Inf,numeric(1))
  ledger <- data.frame(attempt=seq_along(starts),initial_sigma=vapply(starts,function(z) exp(z[p+1L]),numeric(1)),initial_objective=vapply(starts,obj,numeric(1)),convergence=vapply(fits,function(z) if(is.list(z)&&length(z$convergence)==1L) as.integer(z$convergence) else NA_integer_,integer(1)),objective=vapply(fits,function(z) if(is.list(z)&&length(z$value)==1L) as.numeric(z$value) else NA_real_,numeric(1)),eligible=ok)
  if(!any(ok)) stop("All observation-likelihood optimisation starts failed.",call.=FALSE)
  opt <- fits[[which.min(vals)]]; ll <- eval_ll(opt$par)
  if(any(!is.finite(ll)) || !isTRUE(all.equal(-sum(ll),opt$value,tolerance=1e-8))) stop("Final likelihood is invalid or inconsistent.",call.=FALSE)
  if(opt$value>min(ledger$initial_objective)+1e-6*max(1,abs(opt$value))) stop("Converged solution is worse than an evaluated start.",call.=FALSE)
  # Numerical Hessian may fail independently of optimization.
  opt$hessian <- tryCatch(stats::optimHess(opt$par,obj),error=function(e) NULL)
  beta <- stats::setNames(opt$par[seq_len(p)],names(b)); sd <- unname(exp(opt$par[p+1L]))
  Vlog <- .nl_hessian_covariance(opt)
  if(!is.null(Vlog)) dimnames(Vlog) <- list(c(names(b),"log_sigma"),c(names(b),"log_sigma"))
  list(coefficients=beta,sigma=sd,fitted=.nl_quantile_rhs(formula,data,beta),lower=lo,upper=up,optimization=opt,n_starts=length(starts),attempts=ledger,selected_attempt=which.min(vals),log_likelihood=sum(ll),log_likelihood_rows=ll,vcov=.nl_natural_sigma_cov(Vlog,beta,sd),vcov_log_sigma=Vlog,vcov_scale="natural sigma; local Hessian approximation",covariance_status=if(is.null(Vlog)) "unavailable: local curvature" else "local approximation; not coverage certified",estimand="latent Gaussian conditional mean",observation_contract=1L,row_id=seq_len(n))
}
.nl_obs_par_bounds <- function(z,b,label) {
  if(!is.numeric(z)||!is.null(dim(z))||!length(z)%in%c(1L,length(b))||anyNA(z)) stop(label," must be scalar or parameter-aligned numeric bounds.",call.=FALSE)
  if(!is.null(names(z))) {
    if(anyDuplicated(names(z))||!setequal(names(z),names(b))) stop(label," names must match start.",call.=FALSE)
    z <- z[names(b)]
  }
  rep_len(z,length(b))
}
