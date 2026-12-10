# 01F.6: validated numerical inputs and local geometry.
.nl_finite_vector <- function(x, label, named=FALSE) {
  if(!is.numeric(x) || !length(x) || any(!is.finite(x)) || !is.null(dim(x)))
    stop(label," must be a nonempty finite numeric vector.",call.=FALSE)
  if(named && (is.null(names(x)) || anyNA(names(x)) || any(!nzchar(names(x))) || anyDuplicated(names(x))))
    stop(label," must have unique nonempty names.",call.=FALSE)
  invisible(TRUE)
}
.nl_covariance_root <- function(V, mu, tol=1e-10) {
  .nl_finite_vector(mu,"estimate",named=TRUE)
  V <- as.matrix(V); p <- length(mu)
  if(!is.numeric(V) || !identical(dim(V),c(p,p)) || any(!is.finite(V)))
    stop("Invalid covariance dimensions or entries.",call.=FALSE)
  if(!is.null(rownames(V)) || !is.null(colnames(V))) {
    if(anyDuplicated(rownames(V)) || anyDuplicated(colnames(V)) ||
       !setequal(rownames(V),names(mu)) || !setequal(colnames(V),names(mu)))
      stop("Covariance names must match estimate.",call.=FALSE)
    V <- V[names(mu),names(mu),drop=FALSE]
  }
  scale <- max(abs(V),.Machine$double.xmin)
  if(max(abs(V-t(V))) > tol*scale) stop("Covariance is asymmetric.",call.=FALSE)
  ev <- eigen((V+t(V))/2,symmetric=TRUE)
  if(min(ev$values) < -tol*scale) stop("Covariance is materially indefinite.",call.=FALSE)
  L <- sweep(ev$vectors,2,sqrt(pmax(ev$values,0)),"*")
  list(root=L,clipped=sum(ev$values<0),rank=sum(ev$values>tol*scale))
}
.nl_local_jacobian <- function(formula,data,b,rel_step) {
  .nl_finite_vector(b,"parameters",named=TRUE)
  if(!is.numeric(rel_step) || length(rel_step)!=1L || !is.finite(rel_step) || rel_step<=0 || rel_step>=1)
    stop("rel_step must be in (0,1).",call.=FALSE)
  if(!is.data.frame(data) || nrow(data)<1L) stop("A nonempty design is required.",call.=FALSE)
  if(any(names(b)%in%names(data))) stop("Parameter names overlap design columns.",call.=FALSE)
  eval_at <- function(z) {
    y <- .nl_rhs_eval(formula,data,z)
    if(is.numeric(y) && length(y)==1L) y <- rep(y,nrow(data))
    if(!is.numeric(y) || length(y)!=nrow(data) || any(!is.finite(y)))
      stop("Nonfinite or misaligned model output in Jacobian.",call.=FALSE)
    as.numeric(y)
  }
  eval_at(b)
  J <- matrix(0,nrow(data),length(b),dimnames=list(NULL,names(b)))
  for(j in seq_along(b)) {
    h <- rel_step*max(abs(b[j]),1); bp <- bm <- b; bp[j] <- bp[j]+h; bm[j] <- bm[j]-h
    J[,j] <- (eval_at(bp)-eval_at(bm))/(bp[j]-bm[j])
  }
  if(any(!is.finite(J))) stop("Nonfinite Jacobian.",call.=FALSE)
  J
}
.nl_jacobian_geometry <- function(J,tol=1e-8) {
  if(!is.numeric(tol) || length(tol)!=1L || !is.finite(tol) || tol<=0 || tol>=1)
    stop("tol must be in (0,1).",call.=FALSE)
  p <- ncol(J)
  # Column scaling makes the condition index independent of linear unit changes;
  # absolute sensitivity is still reported separately, and numerical rank depends on tol.
  norms <- apply(J,2,function(x) {m<-max(abs(x)); if(m==0) 0 else m*sqrt(sum((x/m)^2))})
  if(any(!is.finite(norms))) stop("Jacobian column norms overflowed.",call.=FALSE)
  scales <- ifelse(norms>0,norms,1)
  Z <- sweep(J,2,scales,"/")
  sv <- svd(Z,nu=0,nv=p)
  d <- c(sv$d,rep(0,p-length(sv$d)))
  rank <- sum(d>max(d)*tol)
  null_scaled <- if(rank<p) sv$v[,seq.int(rank+1L,p),drop=FALSE] else matrix(numeric(),p,0)
  null <- sweep(null_scaled,1,scales,"/")
  if(ncol(null)) null <- sweep(null,2,sqrt(colSums(null^2)),"/")
  rownames(null) <- rownames(null_scaled) <- colnames(J)
  list(rank=rank,nullity=p-rank,singular_values=d,raw_singular_values=svd(J,nu=0,nv=0)$d,
       condition_number=if(rank<p) Inf else max(d)/min(d),null_directions=null,
       scaled_null_directions=null_scaled,column_norms=norms,scaled_jacobian=Z,tolerance=tol)
}
.nl_optim_ok <- function(opt) {
  # stats::optim reports `value`; stats::nlminb (used by the RTMB adapter) reports
  # `objective`. Accept both contracts, never a missing or nonfinite objective.
  value <- if(is.list(opt)) { if(!is.null(opt$value)) opt$value else opt$objective } else NULL
  is.list(opt) && isTRUE(opt$convergence==0L) && is.numeric(value) && length(value)==1L &&
    is.finite(value) && value<.Machine$double.xmax/100 && length(opt$par)>0L && all(is.finite(opt$par))
}
.nl_require_optim <- function(opt) {
  if(!.nl_optim_ok(opt)) stop("Optimization did not return a finite converged solution.",call.=FALSE)
  invisible(TRUE)
}
.nl_hessian_covariance <- function(opt, tol=1e-10) {
  .nl_require_optim(opt)
  H <- opt$hessian
  if(!is.matrix(H) || !is.numeric(H) || !identical(dim(H),rep(length(opt$par),2L)) || any(!is.finite(H))) return(NULL)
  s <- max(abs(H),.Machine$double.xmin)
  if(max(abs(H-t(H)))>tol*s) return(NULL)
  H <- (H+t(H))/2; ev <- eigen(H,symmetric=TRUE,only.values=TRUE)$values
  if(min(ev)<=tol*max(abs(ev))) return(NULL)
  tryCatch(chol2inv(chol(H)),error=function(e) NULL)
}
.nl_natural_sigma_cov <- function(V,b,sd) {
  if(is.null(V)) return(NULL)
  nm <- c(names(b),"sigma"); J <- diag(c(rep(1,length(b)),sd)); W <- J %*% V %*% J
  dimnames(W) <- list(nm,nm); W
}
