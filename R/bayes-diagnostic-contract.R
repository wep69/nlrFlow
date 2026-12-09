# 08B: diagnostics for retained NUTS draws. No inference certification.
.nl_bayes_scalar <- function(x, lower=0, integer=FALSE) {
  is.numeric(x) && length(x)==1L && is.finite(x) && x>=lower && (!integer || x==floor(x))
}
.nl_bayes_extreme <- function(x, fun) {
  if(!length(x) || any(!is.finite(x))) return(NA_real_)
  fun(x)
}
.nl_bayes_ebfmi <- function(e) {
  if(!is.numeric(e)||length(e)<2L||any(!is.finite(e))) return(NA_real_)
  v <- stats::var(e)
  if(!is.finite(v)||v<=0) return(NA_real_)
  ans <- mean(diff(e)^2)/v
  if(is.finite(ans)) ans else NA_real_
}
.nl_bayes_sampler <- function(np, chains, iterations, depth_limit=NA_real_) {
  out <- data.frame(chain=as.character(chains),divergences=NA_real_,max_treedepth=NA_real_,depth_hits=NA_real_,ebfmi=NA_real_)
  if(!is.data.frame(np)||!all(c('Chain','Iteration','Parameter','Value') %in% names(np))||
     anyNA(np$Chain)||any(!as.character(np$Chain) %in% out$chain)||!is.numeric(np$Iteration)||!is.numeric(np$Value)) return(out)
  for(i in seq_along(chains)) {
    d <- np[as.character(np$Chain)==out$chain[i],,drop=FALSE]
    # Each diagnostic must cover exactly the retained draw count, with unique iteration IDs.
    get <- function(k) {
      z <- d[!is.na(d$Parameter)&d$Parameter==k,,drop=FALSE]
      if(nrow(z)!=iterations||any(!is.finite(z$Iteration))||anyDuplicated(z$Iteration)||any(!is.finite(z$Value))) return(NULL)
      z[order(z$Iteration),c('Iteration','Value'),drop=FALSE]
    }
    div <- get('divergent__'); dep <- get('treedepth__'); eng <- get('energy__')
    keys <- Filter(Negate(is.null),list(div,dep,eng))
    if(length(keys)>1L && !all(vapply(keys,function(z) identical(z$Iteration,keys[[1L]]$Iteration),logical(1)))) next
    if(!is.null(div)&&all(div$Value %in% c(0,1))) out$divergences[i] <- sum(div$Value)
    if(!is.null(dep)&&all(dep$Value>=0 & dep$Value==floor(dep$Value))) {
      out$max_treedepth[i] <- max(dep$Value)
      if(.nl_bayes_scalar(depth_limit,1,TRUE)&&all(dep$Value<=depth_limit)) out$depth_hits[i] <- sum(dep$Value==depth_limit)
    }
    if(!is.null(eng)) out$ebfmi[i] <- .nl_bayes_ebfmi(eng$Value)
  }
  out
}
.nl_bayes_screen <- function(p,s,nchains,rhat_threshold,ess_threshold,ebfmi_threshold) {
  flags <- c(rhat=any(p$rhat>rhat_threshold,na.rm=TRUE),bulk=any(p$ess_bulk<ess_threshold,na.rm=TRUE),
    tail=any(p$ess_tail<ess_threshold,na.rm=TRUE),divergence=any(s$divergences>0,na.rm=TRUE),
    energy=any(s$ebfmi<ebfmi_threshold,na.rm=TRUE))
  unknown <- !nrow(p)||!nrow(s)||nchains<2L||any(!is.finite(as.matrix(p[,c('rhat','ess_bulk','ess_tail','mcse_mean'),drop=FALSE])))||
    any(!is.finite(as.matrix(s[,c('divergences','max_treedepth','depth_hits','ebfmi'),drop=FALSE])))
  efficiency <- any(s$depth_hits>0,na.rm=TRUE)||nchains<4L
  state <- if(any(flags)) 'fail' else if(unknown) 'incomplete' else if(efficiency) 'warning' else 'pass'
  messages <- c(rhat='R-hat exceeds threshold.',bulk='Bulk ESS below threshold.',tail='Tail ESS below threshold.',
    divergence='Divergent NUTS transitions detected.',energy='E-BFMI below threshold.')
  warn <- unname(messages[flags])
  if(unknown) warn <- c(warn,'Incomplete or undefined diagnostic evidence; do not infer successful sampling.')
  if(any(s$depth_hits>0,na.rm=TRUE)) warn <- c(warn,'Maximum tree depth reached; investigate sampler efficiency.')
  if(nchains<4L) warn <- c(warn,'Fewer than four chains; independent-chain evidence is limited.')
  list(status=state,warnings=warn,flags=flags,incomplete=unknown)
}
.nl_bayes_algorithm <- function(fit, metadata) {
  a <- fit$algorithm
  if(is.null(a)) a <- metadata$algorithm
  if(!is.character(a)||length(a)!=1L||is.na(a)) return('unknown')
  a
}
.nl_bayes_diagnostic_table <- function(d) {
  state <- if(is.null(d$status)) 'legacy: not assessed' else d$status
  ppc <- if(is.null(d$ppc_status)) 'not assessed' else d$ppc_status
  data.frame(metric=c('Maximum R-hat','Minimum relative ESS','Divergences','Maximum observed tree depth',
    'Minimum bulk ESS','Minimum tail ESS','Minimum chain E-BFMI','Tree depth hits'),
    value=c(d$max_rhat,d$min_neff_ratio,d$divergences,d$max_treedepth_observed,
      .nl_bayes_extreme(d$parameters$ess_bulk,min),.nl_bayes_extreme(d$parameters$ess_tail,min),
      .nl_bayes_extreme(d$chains$ebfmi,min),.nl_bayes_extreme(d$chains$depth_hits,sum)),
    sampling_screen=state,ppc_status=ppc,stringsAsFactors=FALSE)
}
