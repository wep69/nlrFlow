# 08C: narrow independent-row continuous likelihood comparison.
.nl_loo_flag <- function(x) is.logical(x) && length(x)==1L && !is.na(x)
.nl_loo_formula_safe <- function(f) {
  allowed <- c('~','+','-','*','/','^','(',':','I','exp','log','log1p','expm1','sqrt','plogis','sin','cos','abs')
  walk <- function(x) {
    if(is.call(x)) return(is.symbol(x[[1L]]) && as.character(x[[1L]]) %in% allowed && all(vapply(as.list(x)[-1L],walk,logical(1))))
    is.symbol(x) || (is.numeric(x) && all(is.finite(x)))
  }
  inherits(f,'formula') && walk(f)
}
.nl_loo_fit_options <- function(nm) {
  safe <- c('algorithm','sample_prior','chains','iter','warmup','thin','cores','seed','control','init','refresh','silent','save_pars','file_refit','file_compress')
  list(schema=1L, names=nm, unsupported=setdiff(nm,safe))
}
.nl_loo_native_rows <- function(d, native, sd, response) {
  if(!is.data.frame(d)||!is.data.frame(native)||nrow(d)<2L||anyDuplicated(names(d))||anyDuplicated(names(native))||
     !identical(rownames(d),rownames(native))||anyDuplicated(rownames(d))||!response %in% names(native)||
     !all(names(native) %in% names(d))||!all(vapply(names(native),function(nm) identical(native[[nm]],d[[nm]]),logical(1))))
    stop('Native brms likelihood-row identity: retained data differ from ordered input.',call.=FALSE)
  y <- d[[response]]
  # brms >= 2.20 returns standata()$Y as a one-dimensional array (dim = N), not a
  # plain vector: only >= 2 dimensions or a length mismatch make the mapping ambiguous.
  if(!is.numeric(y)||!is.null(dim(y))||any(!is.finite(y))||!is.list(sd)||!is.numeric(sd$N)||length(sd$N)!=1L||
     !isTRUE(sd$N==length(y))||!is.numeric(sd$Y)||length(dim(sd$Y))>1L||length(sd$Y)!=length(y)||
     !identical(as.numeric(sd$Y),as.numeric(y)))
    stop(paste0('Native brms likelihood-row identity: Stan response does not match the ordered input (N=',
      paste(sd$N,collapse=','),'; length(Y)=',length(sd$Y),'; dim(Y)=',
      paste(dim(sd$Y),collapse='x'),').'),call.=FALSE)
  # Fail closed for known row-dependent / modified likelihood data fields.
  if(any(grepl('^(J_|Z_|N_[0-9]|M_[0-9]|NC_|N_t|N_ar|N_ma|weights|cens|trunc|lb|ub|se$|sdy|mi_|Ymi|Lcov|Jloc|Kar|Kma|lags)',names(sd))))
    stop('Unsupported Stan data structure for independent-row LOO.',call.=FALSE)
  data.frame(row_id=rownames(d),response=as.numeric(y),stringsAsFactors=FALSE)
}
.nl_loo_preflight <- function(object) {
  if(!inherits(object,'nlrfit')||!identical(object$engine,'brms')||!inherits(object$fit,'brmsfit'))
    stop('Native brms likelihood-row identity unavailable; refit using nl_bayes.',call.=FALSE)
  .nl_validate_nlrfit(object)
  f <- object$fit; opt <- object$metadata$loo_fit_options
  if(!identical(opt$schema,1L)||length(opt$unsupported)) stop('Refit using 08C nl_bayes with supported fitting options; custom Stan/data arguments are not audited.',call.=FALSE)
  if(.nl_bayes_algorithm(f,object$metadata)!='sampling'||identical(object$metadata$prior_audit$sample_prior,'only')) stop('LOO requires posterior sampling fits.',call.=FALSE)
  if(!is.null(object$design)) stop('Declared designs require a design-specific validation adapter.',call.=FALSE)
  bf <- f$formula; main <- bf$formula; fam <- stats::family(f)
  if(!inherits(bf,'brmsformula')||!inherits(main,'formula')||length(main)!=3L||!is.symbol(main[[2L]])||
     !is.list(fam)||!isTRUE(fam$family %in% c('gaussian','student'))||!identical(fam$link,'identity')||
     !.nl_loo_formula_safe(main)||!all(vapply(bf$pforms,.nl_loo_formula_safe,logical(1)))||
     (!is.null(bf$autocor)&&!inherits(bf$autocor,"cor_empty"))||(!is.null(f$autocor)&&!inherits(f$autocor,"cor_empty")))
    stop('Only univariate Gaussian/Student identity-link models with simple independent formula terms are supported.',call.=FALSE)
  response <- as.character(main[[2L]])
  rows <- .nl_loo_native_rows(object$data,f$data,brms::standata(f),response)
  ll <- brms::log_lik(f)
  reverse_rows <- rev(seq_len(nrow(rows)))
  lr <- brms::log_lik(f,newdata=object$data[reverse_rows,,drop=FALSE])
  if(!is.matrix(ll)||!is.numeric(ll)||ncol(ll)!=nrow(rows)||nrow(ll)<10L||any(!is.finite(ll))||
     !is.matrix(lr)||!identical(dim(ll),dim(lr))||any(!is.finite(lr))||
     !isTRUE(all.equal(unname(ll),unname(lr[,reverse_rows,drop=FALSE]),tolerance=1e-8)))
    stop('Native brms likelihood-row identity: reversed-data likelihood replay failed.',call.=FALSE)
  list(rows=rows,response=response,draws=nrow(ll),likelihood_sha256=digest::digest(ll,algo='sha256'),
       row_check='native data + Stan N/Y + reversed likelihood replay')
}
.nl_loo_same_rows <- function(a,b) {
  if(!identical(a$data,b$data)) stop('Models must use the same ordered input data, including row IDs and covariates.',call.=FALSE)
}
.nl_loo_threshold <- function(S) min(1-1/log10(S),0.7)
.nl_loo_result <- function(x,rows,threshold) {
  est <- x$estimates; pw <- x$pointwise
  if(!is.matrix(est)||!all(c('elpd_loo','p_loo','looic') %in% rownames(est))||!all(c('Estimate','SE') %in% colnames(est))||
     !is.matrix(pw)||nrow(pw)!=nrow(rows)||!all(c('elpd_loo','looic','p_loo') %in% colnames(pw))||
     any(!is.finite(pw[,c('elpd_loo','looic','p_loo')]))||
     any(!is.finite(est[c('elpd_loo','p_loo','looic'),c('Estimate','SE')]))) stop('Invalid native LOO estimates or pointwise dimensions.',call.=FALSE)
  metrics <- c("elpd_loo","looic","p_loo")
  if(!isTRUE(all.equal(unname(colSums(pw[,metrics,drop=FALSE])),unname(est[metrics,"Estimate"]),tolerance=1e-7))||
     !isTRUE(all.equal(unname(pw[,"looic"]),unname(-2*pw[,"elpd_loo"]),tolerance=1e-7))) stop("Native LOO summary and pointwise scores disagree.",call.=FALSE)
  k <- loo::pareto_k_values(x)
  if(!is.numeric(k)||length(k)!=nrow(rows)) stop('Native Pareto-k row identity unavailable.',call.=FALSE)
  status <- if(any(k>=threshold,na.rm=TRUE)) 'fail' else if(any(!is.finite(k))) 'incomplete' else 'pass'
  list(estimates=est,pointwise=cbind(rows,as.data.frame(pw),pareto_k=k,threshold=threshold),status=status)
}
