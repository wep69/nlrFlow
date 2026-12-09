# 09D: local numerical evidence, not a formal structural certificate.
.nl_information_screen <- function(J, sigma=NULL, tol=1e-8) {
  g <- .nl_jacobian_geometry(J,tol)
  if(!is.null(sigma) && (!is.numeric(sigma)||length(sigma)!=1L||!is.finite(sigma)||sigma<=0))
    stop("sigma must be one positive finite known residual SD.",call.=FALSE)
  I <- if(is.null(sigma)) crossprod(J) else crossprod(J/sigma)
  if(any(!is.finite(I))) stop("Information matrix overflowed.",call.=FALSE)
  list(matrix=I, scale=if(is.null(sigma)) "unit residual variance; Gram matrix" else "conditional Gaussian information at supplied sigma",
       sigma=sigma, rank=g$rank, singular_values=g$singular_values,
       condition_number=g$condition_number, weakest_scaled_direction=stats::setNames(svd(g$scaled_jacobian,nu=0,nv=ncol(J))$v[,ncol(J)],colnames(J)),
       scope="independent Gaussian rows with fixed relative precision weights; mean parameters only; not observed Hessian or global proof")
}
.nl_step_screen <- function(J, fine, tol) {
  a <- .nl_jacobian_geometry(J,tol); b <- .nl_jacobian_geometry(fine,tol)
  rel <- vapply(seq_len(ncol(J)),function(j) {
    den <- max(abs(J[,j]),abs(fine[,j])); if(den==0) 0 else max(abs(J[,j]/den-fine[,j]/den))
  },numeric(1))
  names(rel) <- colnames(J)
  list(rank_coarse=a$rank,rank_fine=b$rank,relative_column_change=rel,
       stable=identical(a$rank,b$rank)&&all(rel<=1e-3),threshold=1e-3)
}
.nl_sobol_indices <- function(YA,YB,YAB) {
  center <- mean(c(YA,YB)); V <- stats::var(c(YA,YB))
  if(!is.finite(V)||V<=0) stop("Sobol indices are undefined for zero/nonfinite output variance.",call.=FALSE)
  S <- colMeans((YB-center)*(YAB-YA))/V
  ST <- colMeans((YA-YAB)^2)/(2*V)
  if(any(!is.finite(c(S,ST)))) stop("Nonfinite Sobol estimate.",call.=FALSE)
  cbind(S1=S,ST=ST)
}
.nl_sensitivity_boot <- function(n,B,estimator,point) {
  if(B==0L) return(NULL)
  draws <- lapply(seq_len(B),function(i) tryCatch(estimator(sample.int(n,n,replace=TRUE)),error=function(e) NULL))
  valid <- vapply(draws,function(x) is.matrix(x)&&identical(dim(x),dim(point))&&all(is.finite(x)),logical(1))
  se <- matrix(NA_real_,nrow(point),ncol(point),dimnames=dimnames(point))
  if(sum(valid)>=2L) {
    a <- array(unlist(draws[valid]),dim=c(dim(point),sum(valid)))
    se[] <- apply(a,c(1,2),stats::sd)
  }
  if(sum(valid)<B) warning("Some sensitivity bootstrap resamples failed; inspect valid/attempted.",call.=FALSE)
  list(mcse=se,valid=sum(valid),attempted=B,scope="conditional Monte Carlo bootstrap SD; complete paired rows or trajectories; not parameter uncertainty")
}
