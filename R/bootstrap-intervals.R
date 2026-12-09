# 06D: interval construction and independent-unit deletion. The empirical
# quantile convention is R type 7; small tail counts are diagnostic, not coverage.
.nl_boot_interval <- function(b,estimate,level,method='percentile',j=NULL,se0=NULL,se=NULL) {
  .nl_level(level)
  if(!method %in% c('percentile','basic','bca','studentized')) stop('Unknown bootstrap interval.',call.=FALSE)
  if(!is.numeric(b)||length(estimate)!=1L||!is.numeric(estimate)) stop('Invalid scalar draws or estimate.',call.=FALSE)
  keep <- is.finite(b)
  if(method=='studentized') {
    if(!is.numeric(se)||length(se)!=length(b)||length(se0)!=1L||!is.finite(se0)||se0<=0)
      stop('Studentized intervals require positive parent and replicate standard errors.',call.=FALSE)
    keep <- keep & is.finite(se) & se>0
  }
  n <- sum(keep); alpha <- 1-level
  ans <- list(lower=NA_real_,upper=NA_real_,status='unavailable',reason='',n_valid=n,
              lower_prob=NA_real_,upper_prob=NA_real_,tail_expected=NA_real_,tail_resolution_low=NA,
              bias_correction=NA_real_,acceleration=NA_real_)
  if(!is.finite(estimate)) {ans$reason <- 'undefined_parent'; return(ans)}
  minimum <- if(method %in% c('bca','studentized')) 10L else 2L
  if(n<minimum) {ans$reason <- 'insufficient_draws'; return(ans)}
  x <- b[keep]; probs <- c(alpha/2,1-alpha/2)
  if(method=='bca') {
    if(n!=length(b)) {ans$reason <- 'BCa requires all estimands defined';return(ans)}
    if(!is.numeric(j)||length(j)<5L||any(!is.finite(j))) {ans$reason <- 'incomplete_jackknife';return(ans)}
    z <- tryCatch(.nl_bca_limits(x,estimate,j,level,details=TRUE),error=function(e)e)
    if(inherits(z,'error')) {ans$reason <- conditionMessage(z);return(ans)}
    q <- z$limits; probs <- z$probs; ans$bias_correction <- z$z0; ans$acceleration <- z$acceleration
  } else if(method=='studentized') {
    piv <- (x-estimate)/se[keep]
    if(any(!is.finite(piv))) {ans$reason <- 'nonfinite_pivot';return(ans)}
    q <- estimate-se0*rev(stats::quantile(piv,probs,names=FALSE,type=7))
  } else {
    q <- stats::quantile(x,probs,names=FALSE,type=7)
    if(method=='basic') q <- 2*estimate-rev(q)
  }
  if(any(!is.finite(q))||q[1]>q[2]) {ans$reason <- 'invalid_limits';return(ans)}
  ans$lower <- q[1]; ans$upper <- q[2]; ans$lower_prob <- probs[1]; ans$upper_prob <- probs[2]
  ans$tail_expected <- n*min(probs[1],1-probs[2])
  ans$tail_resolution_low <- ans$tail_expected<10
  ans$status <- if(q[1]==q[2]) 'degenerate_draws' else if(n<length(b)) 'conditional_on_defined' else if(ans$tail_resolution_low) 'low_tail_resolution' else 'computed'
  ans
}

.nl_boot_jackknife_units <- function(object,boot) {
  # Keep the v1 design schema: block keys are derived from the frozen data
  # and declared columns, not from row_keys (which stores only three roles).
  if(!boot$type %in% c('case','cluster')) stop('BCa requires case or independent whole-cluster bootstrap; stratified and multistage acceleration need dedicated adapters.',call.=FALSE)
  dat <- object$data; n <- nrow(dat)
  units <- if(boot$type=='cluster') boot$sampling_spec$keys[[1L]] else seq_len(n)
  valid_key <- function(x) is.atomic(x) && is.null(dim(x)) && length(x)==n &&
    !anyNA(x) && (!is.numeric(x) || all(is.finite(x))) &&
    (!is.character(x) || all(nzchar(trimws(x))))
  if(!valid_key(units)) stop('BCa jackknife requires a complete row-aligned sampling key.',call.=FALSE)
  if(!is.null(object$design)) {
    .nl_check_design(object)
    d <- object$design
    bad_design <- function() stop('BCa design jackknife currently requires a complete DBC and one independent unit per whole block.',call.=FALSE)
    if(!identical(d$type,'DBC') || boot$type!='cluster' ||
       !isTRUE(boot$sampling_spec$design_confirmed) ||
       !identical(d$independence,'declared_resampling_units') || length(d$flags) ||
       length(d$crossed) || length(d$spec$random) ||
       !valid_key(d$row_keys$experimental_unit) || anyDuplicated(d$row_keys$experimental_unit) ||
       length(boot$sampling_spec$keys)!=1L || !length(d$spec$block)) bad_design()
    block <- .nl_design_key(dat,d$spec$block)
    declared <- d$row_keys$resampling_unit
    # Equality of partitions, not literal labels: both split and merged
    # blocks are rejected, including composite keys and reordered rows.
    same_partition <- function(a,b) identical(match(a,unique(a)),match(b,unique(b)))
    if(!valid_key(block) || !valid_key(declared) ||
       !same_partition(units,block) || !same_partition(units,declared)) bad_design()
  }
  units
}

.nl_boot_jackknife <- function(object,boot) {
  dat <- object$data; cf <- .nl_coef(object); pnames <- names(cf)
  units <- .nl_boot_jackknife_units(object,boot)
  design <- !is.null(object$design)
  ids <- unique(units)
  if(length(ids)<5L||boot$n_valid<10L) stop('BCa jackknife requires at least five independent units and ten valid draws.',call.=FALSE)
  if(boot$n_valid!=boot$R) stop('BCa requires every bootstrap refit accepted; incomplete bootstrap acceleration not certified.',call.=FALSE)
  .nl_covariance_bounds(object,cf,dat)
  for(k in which(boot$converged)) .nl_covariance_bounds(object,boot$coefficients[k,],dat)
  J <- matrix(NA_real_,length(ids),length(cf),dimnames=list(as.character(ids),pnames))
  ledger <- data.frame(unit=as.character(ids),n_deleted=integer(length(ids)),status=rep('failed',length(ids)),reason=rep('',length(ids)),stringsAsFactors=FALSE)
  for(i in seq_along(ids)) {
    rows <- which(units!=ids[i]); ledger$n_deleted[i] <- nrow(dat)-length(rows)
    z <- tryCatch({
      child <- .nl_refit(object,dat[rows,,drop=FALSE],rows=rows,allow_design=design)
      cc <- .nl_coef(child)
      if(.nl_boot_rank(child,length(rows),length(cf))!=length(cf)||length(rows)<=length(cf)) stop('Jackknife refit is rank deficient or has no residual df.')
      .nl_covariance_bounds(child,cc,child$data)
      cc[pnames]
    },error=function(e)e)
    if(inherits(z,'error')) ledger$reason[i] <- conditionMessage(z) else {J[i,] <- z;ledger$status[i] <- 'accepted'}
  }
  list(estimates=J,attempts=ledger,unit=if(boot$type=='case') 'row' else if(design) 'block' else 'cluster',complete=all(is.finite(J)))
}

.nl_boot_studentize <- function(object,boot,B) {
  if(!is.null(object$design)||!boot$type %in% c('case','residual','parametric'))
    stop('Studentized intervals currently require independent-row case, residual or parametric bootstrap.',call.=FALSE)
  if(is.null(boot$resamples)) stop('Studentized intervals require keep_resamples=TRUE; regenerate bootstrap plans.',call.=FALSE)
  if(!is.null(object$fit_spec$args$weights)&&boot$error_model!='inverse_variance')
    stop('Studentized weighted intervals require explicit inverse_variance error model.',call.=FALSE)
  cv <- .nl_covariance_report(object,'model'); se0 <- sqrt(diag(cv$matrix))
  if(any(!is.finite(se0)|se0<=0)) stop('Studentized parent standard errors must be positive.',call.=FALSE)
  ids <- which(boot$converged); dat <- object$data; resp <- .nl_response_column(object)
  SE <- matrix(NA_real_,nrow(B),ncol(B),dimnames=dimnames(B))
  ledger <- data.frame(replicate=ids,status=rep('failed',length(ids)),reason=rep('',length(ids)),stringsAsFactors=FALSE)
  for(i in seq_along(ids)) {
    k <- ids[i]; plan <- boot$resamples[[k]]
    z <- tryCatch({
      rows <- plan$rows; d <- dat[rows,,drop=FALSE]; changed <- boot$type!='case'
      if(changed) d[[resp]] <- as.numeric(fitted(object))+plan$noise
      if(!identical(.nl_boot_hash(rows),boot$attempts$rows_sha256[k])||
         !identical(.nl_boot_hash(d[[resp]]),boot$attempts$response_sha256[k])) stop('Replay plan differs from the original resample.')
      child <- .nl_refit(object,d,rows=rows,response_changed=changed)
      if(!isTRUE(all.equal(unname(.nl_coef(child)),unname(B[i,]),tolerance=1e-8))) stop('Replay coefficients differ from accepted draw.')
      se <- sqrt(diag(.nl_covariance_report(child,'model')$matrix))[colnames(B)]
      if(any(!is.finite(se)|se<=0)) stop('Invalid replicate standard error.')
      se
    },error=function(e)e)
    if(inherits(z,'error')) ledger$reason[i] <- conditionMessage(z) else {SE[i,] <- z;ledger$status[i] <- 'accepted'}
  }
  list(se0=se0[colnames(B)],se=SE,attempts=ledger,assumptions='model-based local NLS standard errors; independent standardized errors with constant variance')
}

.nl_boot_parameter_intervals <- function(object,boot,B,cf,method,level) {
  jack <- if(method=='bca') .nl_boot_jackknife(object,boot) else NULL
  stu <- if(method=='studentized') .nl_boot_studentize(object,boot,B) else NULL
  if(!is.null(jack)&&!jack$complete) warning('BCa unavailable: incomplete independent-unit jackknife; no fallback.',call.=FALSE)
  limits <- lapply(seq_along(cf),function(j) .nl_boot_interval(B[,j],cf[j],level,method,
    j=if(!is.null(jack)) jack$estimates[,j] else NULL,se0=if(!is.null(stu)) stu$se0[j] else NULL,se=if(!is.null(stu)) stu$se[,j] else NULL))
  tab <- do.call(rbind,lapply(limits,as.data.frame,stringsAsFactors=FALSE)); names(tab)[names(tab)=='n_valid'] <- 'n_interval'
  tab <- cbind(data.frame(parameter=names(cf),estimate=unname(cf),method=paste0('bootstrap-',if(method=='bca') 'BCa' else method),n_attempted=boot$R,n_valid=nrow(B),row.names=NULL),tab)
  if(!is.null(jack)) {tab$n_jackknife <- nrow(jack$estimates);attr(tab,'jackknife') <- jack}
  if(!is.null(stu)) attr(tab,'studentization') <- stu
  tab$conditional_on_valid <- tab$n_interval<tab$n_attempted
  if(any(tab$tail_resolution_low,na.rm=TRUE)) warning('Bootstrap tail resolution is low (expected fewer than ten draws in a tail).',call.=FALSE)
  if(any(tab$conditional_on_valid)) warning('Intervals are conditional on accepted and usable draws; inspect denominators.',call.=FALSE)
  attr(tab,'scientific_validation') <- 'not_established'
  tab
}

# Estimand-specific diagnostics: scalar optimum is the earliest maximizer,
# and a flat optimum is not a unique solution. Fixed prices and support only.
.nl_derived_draw_status <- function(z,key) {
  group <- if(key %in% c('AONR','AONR_y')) 'agronomic' else if(key %in% c('EONR','EONR_y','EONR_margin')) 'economic' else if(key %in% c('plateau_x','plateau_y')) 'plateau' else if(key %in% c('peak_x','peak_y')) 'peak' else if(key %in% c('inflection_exact','AGRmax_exact','x_AGRmax_exact')) 'growth_exact' else key
  detail <- z$estimand_details[[group]]; v <- unname(z$summary[key]); status <- if(is.finite(v)) 'defined' else 'undefined'
  if(!is.null(detail$status)) status <- detail$status
  if(is.null(detail)&&key %in% c('inflection','t50','ED50')) {
    roots <- switch(key,inflection=z$inflections,t50=z$half_crossings,ED50=z$ed50_crossings)
    if(length(roots)>1L) status <- 'multiple'
  }
  # The detail describes the group, not necessarily every member (e.g. inflection).
  if(!is.finite(v)&&status %in% c('defined','interior','boundary','interval_earliest','unique','integrated','within_support')) status <- 'undefined'
  m <- if(!is.null(detail$maximizers)) unname(detail$maximizers) else c(NA_real_,NA_real_)
  list(value=v,status=status,maximizer_lower=m[1],maximizer_upper=m[2])
}
