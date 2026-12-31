# 06C: fixed-design residual resampling, not null-imposed bootstrap tests.
.nl_wild_weights <- function(n, distribution) {
  # All multipliers have mean zero and unit variance. "gamma" is the
  # centred Gamma of Liu (1988): W = V - 2, V ~ Gamma(shape=4, scale=0.5),
  # which also matches E[W^3] = 1. "norm" is standard Gaussian.
  if (distribution == 'norm') return(stats::rnorm(n))
  if (distribution == 'gamma') return(stats::rgamma(n, shape=4, scale=0.5) - 2)
  v <- switch(distribution, rademacher=c(-1,1),
    mammen=c((1-sqrt(5))/2,(1+sqrt(5))/2),
    webb=c(-sqrt(3/2),-1,-sqrt(1/2),sqrt(1/2),1,sqrt(3/2)))
  prob <- if(distribution=='mammen') c((sqrt(5)+1)/(2*sqrt(5)),(sqrt(5)-1)/(2*sqrt(5))) else NULL
  sample(v,n,replace=TRUE,prob=prob)
}
.nl_dependent_spec <- function(object,type,cluster,wild_distribution,leverage,time,block_length,dependence_confirmed,pre) {
  wild <- type %in% c('wild','wild_cluster'); temporal <- type %in% c('moving_block','circular_block','stationary')
  if(!is.logical(dependence_confirmed)||length(dependence_confirmed)!=1L||is.na(dependence_confirmed)) stop('dependence_confirmed must be scalar logical.',call.=FALSE)
  if(!wild && (wild_distribution!='rademacher'||leverage!='none')) stop('Wild options require wild bootstrap.',call.=FALSE)
  if(!temporal && (!is.null(time)||!is.null(block_length))) stop('Time and block length require temporal bootstrap.',call.=FALSE)
  if(!temporal && type!='wild_cluster' && dependence_confirmed) stop('dependence_confirmed is reserved for dependent residual bootstrap.',call.=FALSE)
  if(!wild&&!temporal) return(NULL)
  if(!is.null(object$design)) stop('Dependent residual bootstrap requires a dedicated declared-design adapter.',call.=FALSE)
  n <- nrow(object$data); h <- NULL; ids <- NULL; L <- NULL; t <- NULL; automatic <- FALSE
  if(wild && leverage!='none') {
    J <- object$fit$m$gradient(); scales <- sqrt(colSums(J^2)); Q <- qr.Q(qr(sweep(J,2,scales,'/')))
    h <- rowSums(Q^2)
    if(any(!is.finite(h)|h<0|h>=1-1e-8)) stop('Leverage correction undefined near unit leverage.',call.=FALSE)
  }
  if(type=='wild_cluster') {
    if(!dependence_confirmed) stop('Explicitly confirm independent clusters.',call.=FALSE)
    z <- .nl_cluster_ids(object$data,cluster)
    if(!is.null(dim(z))||(is.numeric(z)&&any(!is.finite(z)))||(is.character(z)&&any(!nzchar(trimws(z))))) stop('Invalid cluster labels.',call.=FALSE)
    ids <- match(z,unique(z)); if(length(unique(ids))<3L) stop('At least three clusters required.',call.=FALSE)
    if(length(unique(ids))<20L) warning('Few independent clusters; wild percentile intervals may be unreliable.',call.=FALSE)
  }
  if(temporal) {
    if(!dependence_confirmed) stop('Explicitly confirm a single regularly spaced weakly stationary standardized error series.',call.=FALSE)
    if(!is.character(time)||length(time)!=1L||is.na(time)||!time %in% names(object$data)) stop('Supply a time column name.',call.=FALSE)
    z <- object$data[[time]]
    if(!is.numeric(z)&&!inherits(z,c('Date','POSIXct'))) stop('Time must be numeric, Date or POSIXct.',call.=FALSE)
    t <- as.numeric(z); dt <- diff(t)
    if(n<8L||any(!is.finite(t))||any(dt<=0)||max(abs(dt-dt[1L]))>1e-7*abs(dt[1L])) stop('Time must be strictly increasing and regularly spaced; at least eight rows.',call.=FALSE)
    automatic <- is.null(block_length); L <- if(automatic) max(2L,as.integer(round(n^(1/3)))) else block_length
    .nl_count(L,'block_length',2L); if(L>=n) stop('block_length must be smaller than n.',call.=FALSE)
    L <- as.integer(L)
    if(n/L<5) warning('Few effective blocks; assess sensitivity to block length.',call.=FALSE)
  }
  list(type=type,distribution=if(wild) wild_distribution else NULL,leverage=if(wild) leverage else NULL,h=h,cluster=ids,time=time,time_values=t,block_length=L,automatic_length=automatic,
    assumptions=if(temporal) 'fixed predictors; single weakly stationary standardized error series; regular spacing; plug-in block length' else if(type=='wild_cluster') 'independent clusters; one multiplier per cluster; local row leverage correction, not CR2/CR3; unrestricted percentile bootstrap' else 'independent rows; zero-mean multipliers; unrestricted percentile bootstrap')
}
.nl_block_indices <- function(n,L,type) {
  if(type=='stationary') {
    out <- integer(n); out[1L] <- sample.int(n,1L)
    for(i in 2:n) out[i] <- if(stats::runif(1)<1/L) sample.int(n,1L) else out[i-1L] %% n+1L
    return(out)
  }
  k <- ceiling(n/L); starts <- sample.int(if(type=='moving_block') n-L+1L else n,k,replace=TRUE)
  as.integer(unlist(lapply(starts,function(s) if(type=='moving_block') s+seq_len(L)-1L else (s+seq_len(L)-2L)%%n+1L),use.names=FALSE)[seq_len(n)])
}
.nl_dependent_plan <- function(dat,resp,err,spec) {
  n <- nrow(dat); rows <- seq_len(n)
  if(spec$type %in% c('wild','wild_cluster')) {
    ids <- if(is.null(spec$cluster)) rows else spec$cluster
    draw <- .nl_wild_weights(length(unique(ids)),spec$distribution)[ids]
    e <- err$residuals
    if(!is.null(spec$h)) e <- e/(1-spec$h)^(if(spec$leverage=='HC2') .5 else 1)
    noise <- e*draw
  } else {
    draw <- .nl_block_indices(n,spec$block_length,spec$type)
    # Moving-block endpoints have unequal selection probabilities. Center by
    # position within each sampled block so each generated error has mean zero.
    z <- err$centered
    if(spec$type=='moving_block') {
      L <- spec$block_length; m <- n-L+1L
      centers <- vapply(seq_len(L),function(j) mean(z[seq.int(j,length.out=m)]),numeric(1))
      noise <- (z[draw]-centers[(rows-1L)%%L+1L])/sqrt(err$weights)
    } else noise <- z[draw]/sqrt(err$weights)
  }
  dat[[resp]] <- err$fitted+noise
  if(any(!is.finite(dat[[resp]]))) stop('Nonfinite simulated response.',call.=FALSE)
  list(data=dat,rows=rows,draw=draw,noise=noise)
}
