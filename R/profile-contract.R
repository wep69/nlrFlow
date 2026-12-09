# 05C: conditional Gaussian likelihood profiles, finite-grid evidence only.
.nl_profile_context <- function(object) {
  cv <- .nl_covariance_report(object,"model")
  if(any(is.finite(c(object$fit_spec$args$lower,object$fit_spec$args$upper))))
    stop("Explicit optimizer bounds need a dedicated constrained profile adapter.",call.=FALSE)
  s <- .nl_require_sample(object); b <- .nl_coef(object)
  dat <- object$data[s$used_rows,,drop=FALSE]
  y <- dat[[.nl_response_column(object)]]; w <- s$rows$weight
  rss <- sum(s$rows$weighted_residual^2)
  if(!is.numeric(y)||length(y)!=nrow(dat)||any(!is.finite(y))||!is.finite(rss)||rss<=0)
    stop("Invalid profile response or residual scale.",call.=FALSE)
  scale <- pmax(abs(b),sqrt(diag(cv$matrix)))
  if(any(!is.finite(scale)|scale<=0)) stop("Invalid profile parameter scale.",call.=FALSE)
  eval <- function(par) .nl_prediction_draw(object,dat,par)
  ratio <- function(par) {
    r <- sqrt(w)*(y-eval(par))/sqrt(rss)
    if(any(!is.finite(r))) return(Inf)
    sum(r^2)
  }
  if(!isTRUE(all.equal(ratio(b),1,tolerance=1e-7))) stop("Profile baseline disagrees with native residuals.",call.=FALSE)
  list(b=b,scale=scale,ratio=ratio,n=length(y),rss=rss,dat=dat,w=w,eval=eval,
       df=length(y)-length(b),covariance=cv$matrix,parent_fit_id=object$provenance$fit_id)
}
.nl_profile_point <- function(ctx,fixed,maxit=1000L) {
  b <- ctx$b; b[names(fixed)] <- fixed; free <- setdiff(names(b),names(fixed))
  unpack <- function(z) {p <- b; p[free] <- ctx$b[free]+ctx$scale[free]*z; p}
  bad <- 1e100
  objective <- function(z) {v <- ctx$ratio(unpack(z)); if(is.finite(v)&&v<bad) v else bad}
  if(!length(free)) {
    v <- ctx$ratio(b)
    return(list(ratio=v,par=b,status=if(is.finite(v)&&v>0) "local_ok" else "invalid",attempts=list()))
  }
  q <- length(free); starts <- rbind(rep(0,q),diag(q)*.25,-diag(q)*.25)
  attempts <- lapply(seq_len(nrow(starts)),function(i) {
    z <- starts[i,]; warnings <- character()
    if(objective(z)>=bad) return(list(start=z,status="invalid_start",ratio=NA_real_))
    o <- tryCatch(withCallingHandlers(stats::optim(z,objective,method="BFGS",control=list(maxit=maxit,reltol=1e-12,ndeps=rep(1e-5,q))),
      warning=function(w) {warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")}),error=function(e)e)
    if(inherits(o,"error")) return(list(start=z,status="error",message=conditionMessage(o),ratio=NA_real_))
    v <- ctx$ratio(unpack(o$par)); h <- 1e-5
    grad <- vapply(seq_len(q),function(j) {d <- rep(0,q); d[j] <- h; (objective(o$par+d)-objective(o$par-d))/(2*h)},numeric(1))
    ok <- o$convergence==0L && is.finite(v) && v>0 && v<bad && all(is.finite(grad)) && max(abs(grad))<=1e-3*max(1,v) && !length(warnings)
    list(start=z,status=if(ok) "local_ok" else "unverified",ratio=v,par=unpack(o$par),code=o$convergence,gradient=grad,warnings=warnings)
  })
  good <- which(vapply(attempts,function(a) identical(a$status,"local_ok"),logical(1)))
  if(!length(good)) return(list(ratio=NA_real_,par=b*NA_real_,status="conditional_failure",attempts=attempts))
  best <- attempts[[good[which.min(vapply(attempts[good],function(a)a$ratio,numeric(1)))]]]
  # A failed attempt may nonetheless find a better feasible objective. Do not conceal it.
  vals <- vapply(attempts,function(a) if(is.null(a$ratio)) NA_real_ else a$ratio,numeric(1))
  if(any(vals < best$ratio-1e-6*max(1,best$ratio),na.rm=TRUE)) best$status <- "better_unverified_attempt"
  best$attempts <- attempts; best
}
.nl_profile_grid <- function(object,grid,level=.95,maxit=1000L) {
  .nl_level(level); .nl_count(maxit,"maxit")
  ctx <- .nl_profile_context(object); b <- ctx$b
  if(!is.list(grid)||!length(grid)||length(grid)>2L||is.null(names(grid))||anyNA(names(grid))||anyDuplicated(names(grid))||!all(names(grid)%in%names(b))||any(names(grid)%in%c("rss_ratio","LR","status","inside")))
    stop("grid must be a named list of one or two coefficient vectors.",call.=FALSE)
  for(nm in names(grid)) {
    .nl_finite_vector(grid[[nm]],"profile grid")
    if(length(unique(grid[[nm]]))<2L) stop("Each profile axis needs at least two distinct values.",call.=FALSE)
    grid[[nm]] <- sort(unique(c(grid[[nm]],b[[nm]])))
  }
  if(prod(lengths(grid))>2500L) stop("Profile grid exceeds 2500 points.",call.=FALSE)
  points <- expand.grid(grid,KEEP.OUT.ATTRS=FALSE,stringsAsFactors=FALSE)
  results <- lapply(seq_len(nrow(points)),function(i) .nl_profile_point(ctx,unlist(points[i,,drop=FALSE]),maxit))
  ratio <- vapply(results,function(a)a$ratio,numeric(1)); status <- vapply(results,function(a)a$status,character(1))
  lower <- is.finite(ratio)&ratio<1-1e-6
  status[lower] <- "better_than_parent"
  lr <- rep(NA_real_,length(ratio)); ok <- status=="local_ok"&is.finite(ratio)&ratio>0
  lr[ok] <- ctx$n*log(pmax(ratio[ok],1))
  critical <- stats::qchisq(level,length(grid))
  points$rss_ratio <- ratio; points$LR <- lr; points$status <- status; points$inside <- ifelse(ok,lr<=critical,NA)
  state <- if(any(lower)) "parent_not_minimum" else if(any(!ok)) "incomplete" else "complete_grid_local"
  list(schema_version=1L,grid=grid,points=points,conditional=results,level=level,critical=critical,
       df_interest=length(grid),parent_fit_id=ctx$parent_fit_id,estimate=b[names(grid)],status=state,
       scope="Gaussian ML scale profiled; fixed relative precision weights; local nuisance optima; finite grid, no global proof",
       scientific_validation="not_established")
}
.nl_profile_interval <- function(z) {
  if(z$df_interest!=1L) stop("Intervals require a one-dimensional profile.",call.=FALSE)
  out <- list(lower=NA_real_,upper=NA_real_,lower_bracket=c(NA_real_,NA_real_),upper_bracket=c(NA_real_,NA_real_),status=z$status)
  if(z$status!="complete_grid_local") return(out)
  x <- z$points[[names(z$grid)[1L]]]; v <- z$points$LR; inside <- which(z$points$inside)
  if(!length(inside)||!any(x[inside]==z$estimate)||any(diff(inside)>1L)) {out$status <- "disconnected_or_missing_component"; return(out)}
  a <- min(inside); b <- max(inside)
  cross <- function(i,j) x[i]+(z$critical-v[i])*(x[j]-x[i])/(v[j]-v[i])
  if(a>1L) {out$lower_bracket <- x[c(a-1L,a)]; out$lower <- cross(a-1L,a)}
  if(b<length(x)) {out$upper_bracket <- x[c(b,b+1L)]; out$upper <- cross(b,b+1L)}
  out$status <- if(a==1L||b==length(x)) "grid_limit_not_interval_endpoint" else "interpolated_local_grid_interval"
  out
}

# Local relative RMS curvatures: sphere moment identity, no random directions.
.nl_curvature_geometry <- function(J,H,sigma) {
  p <- ncol(J); n <- nrow(J); g <- .nl_jacobian_geometry(J)
  if(g$rank!=p||!identical(dim(H),c(n,p,p))||any(!is.finite(H))||!is.finite(sigma)||sigma<=0)
    stop("Curvature needs finite Hessians and full rank.",call.=FALSE)
  s <- svd(g$scaled_jacobian,nu=p,nv=p)
  L <- sweep(sweep(s$v,2,s$d,"/"),1,g$column_norms,"/")
  B <- matrix(0,n,p*p)
  for(i in seq_len(n)) B[i,] <- as.vector(crossprod(L,matrix(H[i,,],p,p)%*%L))
  T <- s$u %*% crossprod(s$u,B); N <- B-T
  rms <- function(A) {
    tr <- rowSums(A[,seq(1,p*p,by=p+1L),drop=FALSE]); sigma*sqrt(p)*sqrt((sum(tr^2)+2*sum(A^2))/(p*(p+2)))
  }
  c(intrinsic=rms(N),parameter_effects=rms(T))
}
.nl_local_curvature <- function(object,level,step) {
  ctx <- .nl_profile_context(object); b <- ctx$b; p <- length(b); n <- ctx$n
  if(!is.numeric(step)||length(step)!=1L||!is.finite(step)||step<=0||step>=.01) stop("curvature_step must be in (0,0.01).",call.=FALSE)
  pred <- object$metadata$model_predictor
  if(!is.null(pred)&&object$model %in% c("linear_plateau","quadratic_plateau")) stop("Nonsmooth plateau models need a dedicated curvature adapter.",call.=FALSE)
  f <- function(z) {y <- sqrt(ctx$w)*ctx$eval(b+ctx$scale*z); if(any(!is.finite(y))) stop("Curvature perturbation outside model domain.",call.=FALSE); y}
  zero <- rep(0,p); base <- f(zero); J <- object$fit$m$gradient()*rep(ctx$scale,each=n)
  hessian <- function(h) {
    H <- array(0,c(n,p,p))
    for(i in seq_len(p)) {
      a <- zero; a[i] <- h; H[,i,i] <- (f(a)-2*base+f(-a))/h^2
      if(i<p) for(j in seq.int(i+1L,p)) {d <- zero; d[j] <- h; H[,i,j] <- H[,j,i] <- (f(a+d)-f(a-d)-f(-a+d)+f(-a-d))/(4*h^2)}
    }; H
  }
  sigma <- sqrt(ctx$rss/ctx$df); a <- .nl_curvature_geometry(J,hessian(step),sigma); fine <- .nl_curvature_geometry(J,hessian(step/2),sigma)
  if(any(!is.finite(fine))||any(abs(a-fine)>1e-5+0.02*pmax(abs(a),abs(fine)))) stop("Curvature estimates unstable across derivative steps.",call.=FALSE)
  critical <- 1/sqrt(stats::qf(level,p,ctx$df))
  structure(list(rms_intrinsic=unname(fine[1]),rms_parameter_effects=unname(fine[2]),critical_curvature=critical,level=level,
    backend="local_weighted_RMS",step=step,step_check=a,df=ctx$df,parent_fit_id=ctx$parent_fit_id,
    scope="local smooth mean, independent Gaussian errors, fixed relative precision weights; not a global diagnostic"),class="nlr_curvature")
}
