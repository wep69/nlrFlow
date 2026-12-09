# 06E: Gaussian-coordinate propagation with explicit, user-supplied maps.
.nl_halton <- function(n,p) {
  primes <- c(2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79,83,89,97,101,103,107,109,113,127,131)
  if(p>length(primes)) stop("Randomly shifted Halton supports at most 32 dimensions.",call.=FALSE)
  vapply(primes[seq_len(p)],function(base) {
    k <- seq_len(n); a <- numeric(n); f <- 1/base
    while(any(k>0)) {a <- a+f*(k%%base); k <- floor(k/base); f <- f/base}
    a
  },numeric(n))
}
.nl_propagation_eval <- function(fun,transform,domain) {
  if(!is.function(fun)||!is.function(transform)||!is.function(domain)) stop("fun, transform and domain must be functions.",call.=FALSE)
  function(x) {
    b <- transform(x); .nl_finite_vector(b,"transformed parameters",named=TRUE)
    if(!isTRUE(domain(b))) stop("Parameter domain rejected a point; no conditional resampling.",call.=FALSE)
    y <- fun(b); .nl_finite_vector(y,"transformed result"); y
  }
}
.nl_propagation_sim <- function(mu,cr,fun,method,level,n,batches,seed) {
  .nl_count(n,"n",32L); .nl_count(batches,"batches",4L)
  n <- as.double(n); batches <- as.double(batches)
  if(n*batches>1e6 || length(mu)*n*batches>1e7) stop("Simulation size exceeds memory guard.",call.=FALSE)
  if(!is.numeric(seed)||length(seed)!=1L||!is.finite(seed)||seed<0||seed>.Machine$integer.max||seed!=floor(seed)) stop("seed must be a nonnegative integer.",call.=FALSE)
  p <- length(mu); y0 <- fun(mu); q <- length(y0)
  if(q*n*batches>1e7) stop("Output size exceeds memory guard.",call.=FALSE)
  base <- if(method=="qmc") .nl_halton(n,p) else NULL
  Y <- matrix(NA_real_,n*batches,q,dimnames=list(NULL,names(y0)))
  P <- matrix(NA_real_,n*batches,p,dimnames=list(NULL,names(mu)))
  batch_means <- matrix(NA_real_,batches,q,dimnames=list(NULL,names(y0)))
  rng <- RNGkind()
  .nl_with_seed(seed, {
    for(j in seq_len(batches)) {
      Z <- if(method=="mc") matrix(stats::rnorm(n*p),n,p) else {
        u <- sweep(base,2,stats::runif(p),"+")%%1
        # Do not silently clip tails or redraw points.
        if(any(u<=0|u>=1)) stop("Halton shift reached a Gaussian quantile endpoint.",call.=FALSE)
        matrix(stats::qnorm(u),n,p)
      }
      rows <- (j-1L)*n+seq_len(n)
      P[rows,] <- sweep(Z%*%t(cr$root),2,mu,"+")
      for(i in rows) {
        y <- tryCatch(fun(stats::setNames(P[i,],names(mu))),error=function(e) stop("Propagation point ",i," of ",n*batches,": ",conditionMessage(e),call.=FALSE))
        if(length(y)!=q||!identical(names(y),names(y0))) stop("fun must return aligned fixed-length results.",call.=FALSE)
        Y[i,] <- y
      }
      batch_means[j,] <- colMeans(Y[rows,,drop=FALSE])
    }
  })
  mn <- colMeans(Y); D <- sweep(Y,2,mn,"-"); CY <- crossprod(D)/nrow(Y)
  if(any(!is.finite(CY))||any(!is.finite(mn))) stop("Nonfinite propagated moments.",call.=FALSE)
  alpha <- (1-level)/2
  limits <- t(vapply(seq_len(q),function(i) stats::quantile(Y[,i],c(alpha,1-alpha),names=FALSE,type=7),numeric(2)))
  dimnames(limits) <- list(names(y0),c("lower","upper"))
  structure(list(center=y0,mean=mn,covariance=CY,se=sqrt(diag(CY)),interval=limits,level=level,
    sigma_points=P,transformed_points=Y,weights=rep(1/nrow(Y),nrow(Y)),covariance_rank=cr$rank,clipped_eigenvalues=cr$clipped,
    method=if(method=="mc") "Gaussian Monte Carlo" else "randomly shifted Halton",
    interval_scope="marginal empirical quantiles of assumed input distribution; not calibrated confidence or credible intervals",
    n_attempted=nrow(Y),n_valid=nrow(Y),batches=batches,points_per_batch=n,batch_means=batch_means,
    mean_mcse=apply(batch_means,2,stats::sd)/sqrt(batches),seed=seed,rng_kind=rng),class="nlr_propagation")
}
