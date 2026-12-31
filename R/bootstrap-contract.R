# 06A: audited fixed-effect resampling. Independent rows/errors are assumptions,
# not properties inferred from the data. Hierarchical designs remain blocked.
.nl_boot_hash <- function(x) digest::digest(x,algo="sha256",serialize=TRUE)

.nl_boot_plan <- function(dat,resp,type,err,cl=NULL) {
  n <- nrow(dat); rows <- seq_len(n); d <- dat; draw <- NULL; noise <- NULL
  if(type=="case") rows <- sample.int(n,n,replace=TRUE)
  if(type=="cluster") {
    ids <- unique(cl); draw <- sample.int(length(ids),length(ids),replace=TRUE)
    rows <- unlist(lapply(draw,function(j) which(cl==ids[j])),use.names=FALSE)
  }
  d <- dat[rows,,drop=FALSE]
  if(type=="residual") {
    draw <- sample.int(n,n,replace=TRUE)
    noise <- err$centered[draw]/sqrt(err$weights)
  }
  if(type=="parametric") noise <- stats::rnorm(n,sd=err$sigma/sqrt(err$weights))
  if(type=="wild") {
    draw <- sample(c(-1,1),n,replace=TRUE)
    noise <- err$residuals*draw
  }
  if(!is.null(noise)) {
    d[[resp]] <- err$fitted + noise
    if(any(!is.finite(d[[resp]]))) stop("Nonfinite simulated response.",call.=FALSE)
  }
  list(data=d,rows=as.integer(rows),draw=draw,noise=noise)
}

.nl_boot_payload <- function(b) {
  # Parent fit is independently validated by .nl_boot_draws().
  b[c("contract_version","parent_fit_id","type","R","seed","error_model",
      "cluster_ids","coefficients","converged","failure_reason","n_attempted",
      "n_valid","failure_rate","attempts","resamples","rng","assumptions",
      "parent_sample_sha256","error_scale","scientific_validation","sampling_spec","dependent_spec")]
}

.nl_boot_rank <- function(object,n,p) {
  J <- object$fit$m$gradient()
  if(!is.matrix(J)||!is.numeric(J)||nrow(J)!=n||ncol(J)!=p||any(!is.finite(J)))
    stop("Native weighted Jacobian unavailable or misaligned.",call.=FALSE)
  .nl_jacobian_geometry(J)$rank
}

.nl_boot_preflight <- function(object,type,error_model,allow_design=FALSE) {
  if(allow_design) {
    .nl_refit_preflight(object,allow_design=TRUE)
    if(!inherits(object$fit,"nls")||!object$engine %in% c("nls","nlsLM","multistart")) stop("No fixed-effect NLS adapter.",call.=FALSE)
  } else .nl_nls_uncertainty(object)
  if(identical(object$fit_spec$args$algorithm,"plinear"))
    stop("Partially linear native NLS needs a dedicated resampling adapter.",call.=FALSE)
  if(any(vapply(object$provenance$formula_bindings,function(x)!identical(x$state,"scalar"),logical(1))))
    stop("Untracked formula bindings prevent resampling.",call.=FALSE)
  s <- .nl_require_sample(object); w <- s$rows$weight; n <- nrow(object$data)
  .nl_positive_weights(w,n)
  if(n<=length(.nl_coef(object))) stop("Positive residual degrees of freedom required.",call.=FALSE)
  # The parent and the accepted child must have an identifiable local gradient.
  rank <- .nl_boot_rank(object,n,length(.nl_coef(object)))
  if(rank!=length(.nl_coef(object))) stop("Parent weighted Jacobian is rank deficient.",call.=FALSE)
  err <- if(type %in% c("residual","parametric","wild","wild_cluster","moving_block","circular_block","stationary","parametric_hierarchical","reb")) .nl_error_model(object,error_model) else NULL
  if(!is.null(err) && (!is.finite(err$sigma)||err$sigma<=0 || any(!is.finite(err$centered))))
    stop("Positive finite residual scale required for error resampling.",call.=FALSE)
  list(sample=s,weights=w,error=err)
}

.nl_boot_integrity <- function(object,boot) {
  if(!identical(boot$parent_sample_sha256,.nl_boot_hash(object$provenance$sample)))
    stop("Bootstrap parent sample changed; regenerate draws.",call.=FALSE)
  if(!identical(boot$payload_sha256,.nl_boot_hash(.nl_boot_payload(boot))))
    stop("Bootstrap payload changed; regenerate draws.",call.=FALSE)
  a <- boot$attempts; ok <- boot$converged; B <- boot$coefficients
  if(!is.data.frame(a)||nrow(a)!=boot$R||!identical(a$replicate,seq_len(boot$R))||
     !identical(a$status=="accepted",ok)||!identical(boot$n_attempted,boot$R)||
     !isTRUE(all.equal(boot$n_valid,sum(ok)))||!isTRUE(all.equal(boot$failure_rate,mean(!ok)))||
     any(!is.na(B[!ok,,drop=FALSE]))||any(!is.na(boot$failure_reason[ok]))||
     anyNA(boot$failure_reason[!ok])) stop("Invalid bootstrap attempt ledger.",call.=FALSE)
  invisible(TRUE)
}
