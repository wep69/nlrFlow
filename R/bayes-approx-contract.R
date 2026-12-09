# 08D: local Gaussian approximation in user-declared unconstrained coordinates.
# No automatic change of measure, no evidence/Bayes factor, no global mode claim.
.nl_local_laplace <- function(objective, start, gradient=NULL, control=list(),
                              level=.95, gradient_tol=1e-3) {
  if(!is.numeric(start)||!is.null(dim(start))||!length(start)||any(!is.finite(start))||
     is.null(names(start))||anyNA(names(start))||any(!nzchar(names(start)))||anyDuplicated(names(start)))
    stop("start must be a finite uniquely named numeric vector.",call.=FALSE)
  if(!is.null(gradient)&&!is.function(gradient)) stop("gradient must be NULL or a function.",call.=FALSE)
  if(!is.list(control)) stop("control must be a list.",call.=FALSE)
  if(!is.null(control$fnscale)&&(!is.numeric(control$fnscale)||length(control$fnscale)!=1L||!is.finite(control$fnscale)||control$fnscale<=0)) stop("fnscale must be positive.",call.=FALSE)
  .nl_level(level)
  if(!is.numeric(gradient_tol)||length(gradient_tol)!=1L||!is.finite(gradient_tol)||gradient_tol<=0)
    stop("gradient_tol must be positive and finite.",call.=FALSE)
  nm <- names(start); p <- length(start)
  fn <- function(z) {
    v <- objective(stats::setNames(z,nm))
    if(!is.numeric(v)||length(v)!=1L||!is.finite(v)) stop("Negative log posterior must be a finite scalar at evaluated coordinates.",call.=FALSE)
    as.numeric(v)
  }
  gr <- if(is.null(gradient)) NULL else function(z) {
    v <- gradient(stats::setNames(z,nm))
    if(!is.numeric(v)||!is.null(dim(v))||length(v)!=p||any(!is.finite(v))||(!is.null(names(v))&&!identical(names(v),nm)))
      stop("Invalid or misaligned gradient.",call.=FALSE)
    as.numeric(v)
  }
  time <- proc.time()[["elapsed"]]
  opt <- stats::optim(start,fn,gr,method="BFGS",control=control)
  if(!identical(as.integer(opt$convergence),0L)||any(!is.finite(opt$par))||!is.finite(opt$value))
    stop("Local posterior optimization did not converge.",call.=FALSE)
  mu <- stats::setNames(opt$par,nm)
  H <- stats::optimHess(mu,fn,gr,control=control[intersect(names(control),c("parscale","ndeps"))])
  H <- (H+t(H))/2
  if(any(!is.finite(H))) stop("Nonfinite local Hessian.",call.=FALSE)
  ev <- eigen(H,symmetric=TRUE,only.values=TRUE)$values
  if(min(ev)<=0||min(ev)/max(ev)<1e-12) stop("Local Hessian is not positive definite or is ill-conditioned.",call.=FALSE)
  V <- chol2inv(chol(H)); dimnames(V) <- dimnames(H) <- list(nm,nm)
  if(any(!is.finite(V))) stop("Nonfinite local covariance.",call.=FALSE)
  # Independently finite-difference the objective, even when an analytic gradient was supplied.
  h <- .Machine$double.eps^(1/3)*pmax(1,abs(mu))
  g <- vapply(seq_len(p),function(i) { a<-b<-mu; a[i]<-a[i]+h[i]; b[i]<-b[i]-h[i]; (fn(a)-fn(b))/(2*h[i]) },numeric(1))
  gn <- sqrt(drop(crossprod(g,V%*%g)))
  if(!is.finite(gn)||gn>gradient_tol) stop("Local mode stationarity check failed.",call.=FALSE)
  # Probe the log density along Cholesky directions at one and two local SDs.
  C <- t(chol(V)); base <- fn(mu)
  probes <- expand.grid(direction=seq_len(p),radius=c(-2,-1,1,2))
  probes$quadratic_error <- vapply(seq_len(nrow(probes)),function(i) {
    r <- probes$radius[i]; z <- mu+r*C[,probes$direction[i]]
    tryCatch(fn(z)-base-r^2/2,error=function(e) NA_real_)
  },numeric(1))
  se <- sqrt(diag(V)); q <- stats::qnorm((1+level)/2)
  structure(list(mode=mu,covariance=V,hessian=H,sd=se,
    interval=cbind(lower=mu-q*se,upper=mu+q*se),level=level,
    optimization=opt,diagnostics=list(scaled_gradient_norm=gn,gradient_tol=gradient_tol,
      hessian_condition=max(ev)/min(ev),probes=probes,
      max_abs_quadratic_error=if(anyNA(probes$quadratic_error)) NA_real_ else max(abs(probes$quadratic_error)),
      elapsed_seconds=proc.time()[["elapsed"]]-time),
    scope="local Gaussian on supplied unconstrained coordinates; not calibrated; no global mode or propriety check"),class="nlr_local_laplace")
}

.nl_approx_diagnostic <- function(fit) {
  f <- tryCatch(fit[["diagnose"]],error=function(e) NULL)
  if(!is.function(f)) return(list(status="unavailable",value=NULL,output=character()))
  ans <- tryCatch({out <- utils::capture.output(value <- f()); list(status="returned_uninterpreted",value=value,output=out)},
    error=function(e) list(status="failed",value=NULL,output=character(),error=conditionMessage(e)))
  ans
}

# Stable Euclidean row norm; nonrepresentable distances remain failed attempts.
.nl_abc_distance <- function(Z) {
  vapply(seq_len(nrow(Z)),function(i) {
    z <- Z[i,]; m <- max(abs(z))
    if(!is.finite(m)) return(Inf)
    if(m==0) return(0)
    m*sqrt(sum((z/m)^2))
  },numeric(1))
}
