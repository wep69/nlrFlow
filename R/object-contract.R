# 01F.5: conservative nlrfit provenance and adapter contract.
.nl_builtin_engines <- function() c("nls","nlsLM","multistart","gnls","robust","quantile","nlme","saemix","brms","nlmixr2","gslnls","nlsr","drcte")
.nl_package_version <- function() {
  tryCatch(as.character(utils::packageVersion("nlrFlow")),error=function(e) NA_character_)
}
.nl_custom_validation <- function(object) {
  ad <- object$metadata$engine_adapter
  if(is.null(ad)) return(object)
  # No native convergence inference for a custom engine without a declaration.
  native <- object$fit_status
  object$fit_status$state <- if(native$state %in% c("invalid","nonconverged")) native$state else "unknown"
  object$fit_status$evidence <- "Custom adapter has not asserted convergence"
  if(is.null(ad$validate)) return(object)
  d <- ad$validate(object$fit)
  if(!is.list(d)) stop("Custom validate_fn must return a list.",call.=FALSE)
  flag <- d$converged
  if(!is.null(flag) && (!is.logical(flag) || length(flag)!=1L || is.na(flag)))
    stop("Custom validate_fn$converged must be a nonmissing scalar logical.",call.=FALSE)
  object$metadata$adapter_diagnostics <- d
  if(!is.null(flag) && !native$state %in% c("invalid","nonconverged")) {
    object$fit_status$state <- if(flag) "converged" else "nonconverged"
    object$fit_status$evidence <- "Custom adapter assertion; not independently validated"
  }
  object
}
.nl_stamp_fit <- function(object) {
  # Identity is a local execution identifier, not a cryptographic signature of
  # a model or a claim to have captured arbitrary closure environments.
  ad <- object$metadata$engine_adapter
  backend_version <- if(!is.null(ad)) ad$version else {
    pkg <- switch(object$engine,nls="stats",nlsLM="minpack.lm",multistart="nls.multstart",
                  gnls="nlme",robust="robustbase",quantile="quantreg",nlme="nlme",
                  saemix="saemix",brms="brms",nlmixr2="nlmixr2",
                  gslnls="gslnls",nlsr="nlsr",drcte="drcte",NULL)
    if(!is.null(object$backend_record)) object$backend_record$identity$version else
      if(is.null(pkg)) NA_character_ else tryCatch(as.character(utils::packageVersion(pkg)),error=function(e) NA_character_)
  }
  object$provenance <- list(schema_version=1L,fit_id=basename(tempfile("nlrfit-")),
    created_utc=format(Sys.time(),tz="UTC",usetz=TRUE),package_version=.nl_package_version(),
    R_version=R.version.string,engine=object$engine,backend_version=backend_version,
    data_sha256=digest::digest(object$data,algo="sha256",serialize=TRUE),
    sample=.nl_sample_contract(object),formula_environment="not frozen; external bindings may change",
    design_status="not inferred; independent units must be supplied explicitly")
  object$provenance$object_schema <- 1L
  object$provenance$backend_sha256 <- digest::digest(object$backend_record,algo="sha256",serialize=TRUE)
  object$provenance$formula_bindings <- .nl_formula_bindings(object)
  object$provenance$formula_text <- if(inherits(object$formula,"formula")) deparse(object$formula) else NULL
  object$provenance$lineage <- .nl_sample_lineage(object)
  object$provenance$lineage_sha256 <- digest::digest(object$provenance$lineage,algo="sha256",serialize=TRUE)
  object
}
.nl_check_provenance <- function(object) {
  p <- object$provenance
  if(!is.list(p) || !identical(p$schema_version,1L) || !identical(p$engine,object$engine) ||
     !is.character(p$fit_id) || length(p$fit_id)!=1L || is.na(p$fit_id) || !nzchar(p$fit_id) ||
     !identical(p$data_sha256,digest::digest(object$data,algo="sha256",serialize=TRUE)))
    stop("Fit provenance or input data changed; refit the model.",call.=FALSE)
  if(!is.list(p$sample) || !identical(p$sample$n_input,nrow(object$data)))
    stop("Invalid sample provenance.",call.=FALSE)
  if(!is.null(p$lineage_sha256) && !identical(p$sample$schema_version,2L))
    stop("Invalid sample provenance schema; refit the model.",call.=FALSE)
  if(identical(p$sample$schema_version,2L)) {
    if(!identical(p$formula_text,if(inherits(object$formula,"formula")) deparse(object$formula) else NULL) ||
       !identical(p$formula_bindings,.nl_formula_bindings(object)))
      stop("Tracked formula bindings changed; refit the model.",call.=FALSE)
    if(!identical(p$lineage_sha256,digest::digest(p$lineage,algo="sha256",serialize=TRUE)) ||
       !identical(p$lineage$input_row,seq_len(nrow(object$data))) || anyDuplicated(p$lineage$instance_id))
      stop("Sample lineage changed; refit the model.",call.=FALSE)
    if(!identical(p$sample,.nl_sample_contract(object)))
      stop("Estimation sample provenance no longer agrees with backend.",call.=FALSE)
  }
  .nl_check_design(object)
  invisible(TRUE)
}
