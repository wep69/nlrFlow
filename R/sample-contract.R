# 03B: estimation-row identity; native NLS scope only.
.nl_equal_numeric <- function(a,b) {
  is.numeric(a) && is.numeric(b) && is.null(dim(a)) && is.null(dim(b)) &&
    length(a)==length(b) && all(is.finite(c(a,b))) &&
    isTRUE(all.equal(as.numeric(a),as.numeric(b),tolerance=1e-8))
}
.nl_formula_bindings <- function(object) {
  if(!inherits(object$fit,"nls") || !is.null(object$metadata$engine_adapter)) return(NULL)
  f <- object$formula
  if(!inherits(f,"formula") || is.null(environment(f))) return(NULL)
  cf <- tryCatch(names(stats::coef(object$fit)),error=function(e) character())
  ext <- sort(setdiff(all.vars(f),c(names(object$data),cf)))
  vals <- lapply(ext,function(nm) {
    tryCatch({
      x <- get(nm,envir=environment(f),inherits=TRUE)
      if(is.atomic(x) && length(x)==1L && is.null(dim(x)))
        list(state="scalar",sha256=digest::digest(x,algo="sha256",serialize=TRUE))
      else list(state="untracked")
    },error=function(e) list(state="untracked"))
  })
  stats::setNames(vals,ext)
}
.nl_sample_contract <- function(object) {
  d <- object$data; fit <- object$fit
  n <- tryCatch(stats::nobs(fit),error=function(e) NA_integer_)
  if(!is.numeric(n) || length(n)!=1L || !is.finite(n) || n<0 || n!=floor(n)) n <- NA_integer_
  ans <- list(schema_version=2L,status="unknown",n_input=nrow(d),n_used=n,
              used_rows=NULL,excluded_rows=NULL,reason="no verified backend row adapter",rows=NULL)
  if(identical(object$engine,"gnls")) return(.nl_gnls_sample(object,ans))
  if(identical(object$engine,"nlme")) return(.nl_mixed_sample(object,ans))
  if(identical(object$engine,"saemix")) return(.nl_saem_sample(object,ans))
  if(is.null(object$fit_spec) || !is.null(object$metadata$engine_adapter) ||
     !inherits(fit,"nls") || !object$engine %in% c("nls","nlsLM","multistart","gslnls")) return(ans)
  if(!is.null(object$fit_spec$args$subset)) {
    ans$reason <- "backend subset not supported; select data explicitly"; return(ans)
  }
  if(!inherits(object$formula,"formula") || !is.symbol(object$formula[[2L]])) return(ans)
  response <- as.character(object$formula[[2L]])
  if(!response %in% names(d) || !is.numeric(d[[response]])) return(ans)
  if(anyDuplicated(names(d)) || anyDuplicated(rownames(d))) return(ans)
  omitted <- fit$na.action
  if(is.null(omitted)) {
    excluded <- integer(); used <- seq_len(nrow(d))
  } else {
    if(!inherits(omitted,c("omit","exclude")) || !is.numeric(omitted) || anyNA(omitted) ||
       any(!is.finite(omitted) | omitted!=floor(omitted) | omitted<1 | omitted>nrow(d)) || anyDuplicated(omitted)) return(ans)
    excluded <- sort(as.integer(omitted))
    if(is.null(names(omitted)) || !identical(names(omitted),rownames(d)[as.integer(omitted)])) return(ans)
    used <- setdiff(seq_len(nrow(d)),excluded)
  }
  if(is.na(n) || n!=length(used) || !length(used)) return(ans)
  # Require retained native model variables, not merely matching counts.
  mf <- fit$model
  vars <- intersect(all.vars(object$formula),names(d))
  if(!is.list(mf) || !all(vars %in% names(mf))) return(ans)
  if(is.data.frame(mf) && !identical(rownames(mf),rownames(d)[used])) return(ans)
  for(nm in vars) {
    a <- mf[[nm]]; b <- d[[nm]][used]
    if(!identical(unname(a),unname(b))) return(ans)
  }
  w <- object$fit_spec$args$weights
  if(is.null(w)) w <- rep(1,nrow(d))
  if(!is.numeric(w) || !is.null(dim(w)) || length(w)!=nrow(d) ||
     any(!is.finite(w[used]) | w[used]<=0)) return(ans)
  if(!is.null(names(w)) && !identical(names(w),rownames(d))) return(ans)
  bw <- fit$weights
  if(is.null(bw)) bw <- rep(1,length(used))
  if(!.nl_equal_numeric(bw,w[used])) return(ans)
  f <- tryCatch(fit$m$fitted(),error=function(e) NULL)
  r <- tryCatch(fit$m$resid(),error=function(e) NULL)
  pred <- tryCatch(stats::predict(fit,newdata=d[used,,drop=FALSE]),error=function(e) NULL)
  y <- d[[response]][used]
  if(!.nl_equal_numeric(f,pred) || !.nl_equal_numeric(r,sqrt(w[used])*(y-f))) return(ans)
  ans$status <- if(length(excluded)) "mapped_omission_nls" else "full_input_nls"
  ans$reason <- "native model variables, omission indices, weights, fitted and weighted residuals agree"
  ans$used_rows <- used; ans$excluded_rows <- excluded
  ans$rows <- data.frame(input_row=used,row_id=rownames(d)[used],response=as.numeric(y),
    weight=as.numeric(w[used]),fitted=as.numeric(f),residual=as.numeric(y-f),
    weighted_residual=as.numeric(r),stringsAsFactors=FALSE)
  ans
}
.nl_sample_lineage <- function(object) {
  p <- object$provenance
  data.frame(input_row=seq_len(nrow(object$data)),
    root_row_id=paste(p$data_sha256,rownames(object$data),sep=":"),
    instance_id=paste(p$fit_id,seq_len(nrow(object$data)),sep=":"),stringsAsFactors=FALSE)
}
.nl_require_sample <- function(object,full=FALSE) {
  .nl_validate_nlrfit(object)
  s <- object$provenance$sample
  if(is.null(s) || !identical(s$schema_version,2L) ||
     !s$status %in% c("full_input_nls","mapped_omission_nls") ||
     (full && !identical(s$status,"full_input_nls")))
    stop("Estimation-row alignment is not established for this operation; refit with complete, explicitly selected data.",call.=FALSE)
  s
}
