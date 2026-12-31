# 03E: explicit migration. Never restamp an old execution as a new fit.
.nl_fit_shape <- function(object) {
  if (!inherits(object, "nlrfit") || !is.list(object) || is.null(object$fit) ||
      !is.character(object$engine) || length(object$engine)!=1L || is.na(object$engine) ||
      !is.data.frame(object$data) || is.null(object$formula) || !is.list(object$metadata))
    stop("Malformed nlrfit object.", call.=FALSE)
  invisible(TRUE)
}
.nl_check_backend_contract <- function(object) {
  r <- object$backend_record; p <- object$provenance; s <- object$fit_status
  if (!is.list(r) || !identical(r$schema_version,1L) || !is.list(r$identity) ||
      !identical(r$identity$engine,object$engine) || !is.list(s) ||
      !identical(r$identity$version,p$backend_version) ||
      !identical(r$execution,"returned") ||
      !identical(r$convergence,s$state) || !identical(r$evidence,s$evidence) ||
      !identical(r$scientific_validation,"not_established"))
    stop("Backend record is incomplete or inconsistent; refit the model.",call.=FALSE)
  if (!identical(p$R_version,R.version.string))
    stop("R version differs from the original execution; refit the model.",call.=FALSE)
  if (is.null(object$metadata$engine_adapter)) {
    pkg <- r$identity$package; v <- .nl_backend_version(pkg)
    if (length(v)!=1L || is.na(v) || !identical(v,r$identity$version))
      stop("Backend version differs or cannot be verified; refit the model.",call.=FALSE)
  }
  invisible(TRUE)
}
.nl_check_object_schema <- function(object) {
  p <- object$provenance
  if (!is.list(p) || !identical(p$object_schema,1L))
    stop("Legacy fit: alignment is not established; alignment of estimation rows requires explicit migration with nl_migrate_fit() or refitting.",call.=FALSE)
  if (!identical(p$sample$schema_version,2L) || is.null(p$lineage_sha256))
    stop("Current sample contract is missing; refit the model.",call.=FALSE)
  .nl_check_provenance(object)
  .nl_check_backend_contract(object)
  if (!identical(p$backend_sha256,digest::digest(object$backend_record,algo="sha256",serialize=TRUE)))
    stop("Backend record changed; refit the model.",call.=FALSE)
  invisible(TRUE)
}

#' Migrate a supported legacy nonlinear fit
#'
#' Validate an existing current fit or explicitly migrate a fit from 03C/03D.
#' Only recorded built-in NLS fits with verified sample mapping and matching
#' R/backend versions can be migrated. No model is refitted, no missing evidence
#' is invented, and the original fit identity and execution date are retained.
#' @param object A trusted nlrfit object, for example from a local RDS file.
#' @return An nlrfit with the current object schema, or an error requiring refit.
#' @references
#' Peng RD (2011) Reproducible Research in Computational Science. Science
#' 334(6060):1226-1227. doi:10.1126/science.1213847. Wickham H et al. (2019)
#' Welcome to the Tidyverse. Journal of Open Source Software 4(43):1686.
#' doi:10.21105/joss.01686.
#' @examples
#' # Example 1: validate a current fit in memory (no refit)
#' library(nlrFlow)
#' d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15))
#' f <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls")
#' nl_migrate_fit(f)
#' # Example 2: round-trip through a local RDS file, then migrate
#' library(nlrFlow)
#' d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15))
#' f <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls")
#' path <- tempfile(fileext=".rds")
#' saveRDS(f, path)
#' restored <- nl_migrate_fit(readRDS(path)); unlink(path)
#' restored
#' # Example 3: fit carrying explicit design metadata
#' library(nlrFlow)
#' d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15))
#' d$id <- seq_len(nrow(d))
#' g <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls",
#'             design=list(type="custom", experimental_unit="id",
#'                         observational_unit="id", resampling_unit="id"))
#' nl_migrate_fit(g)
#' @export
nl_migrate_fit <- function(object) {
  .nl_fit_shape(object)
  p <- object$provenance
  if (is.list(p) && identical(p$object_schema,1L)) {
    .nl_validate_nlrfit(object)
    return(object)
  }
  if (!is.list(p) || !is.null(p$object_schema) ||
      !isTRUE(p$package_version %in% c("0.3.2.9003","0.3.2.9004")) ||
      !identical(p$sample$schema_version,2L) ||
      !isTRUE(p$sample$status %in% c("full_input_nls","mapped_omission_nls")) ||
      !object$engine %in% c("nls","nlsLM","multistart") ||
      !inherits(object$fit,"nls") || !is.null(object$metadata$engine_adapter) ||
      !identical(object$fit_spec$version,1L))
    stop("Unsupported legacy schema or insufficient original evidence; refit the model.",call.=FALSE)
  .nl_check_provenance(object)
  .nl_check_backend_contract(object)
  expected <- .nl_backend_registry()
  if (!identical(object$backend_record$identity$package,expected$package[expected$engine==object$engine]))
    stop("Legacy backend package is inconsistent; refit the model.",call.=FALSE)
  sp <- object$fit_spec
  if (!identical(sp$engine,object$engine) || !identical(sp$n_input,nrow(object$data)) ||
      !identical(sp$row_names,rownames(object$data)) || !identical(sp$args$formula,object$formula))
    stop("Legacy fit specification is inconsistent; refit the model.",call.=FALSE)
  native <- .nl_fit_status(object$fit,object$engine)
  if (!identical(native$state,object$fit_status$state) || !identical(native$state,"converged"))
    stop("Legacy convergence is not confirmed; refit the model.",call.=FALSE)
  if (any(vapply(p$formula_bindings,function(x) !identical(x$state,"scalar"),logical(1))))
    stop("Untracked formula bindings prevent migration; refit the model.",call.=FALSE)
  # Only the schema marker and a migration record are added. Source identity,
  # sample, design, native fit and source package version are never replaced.
  object$provenance$object_schema <- 1L
  object$provenance$backend_sha256 <- digest::digest(object$backend_record,algo="sha256",serialize=TRUE)
  object$provenance$migration <- list(from_package=p$package_version,
    to_package=.nl_package_version(),created_utc=format(Sys.time(),tz="UTC",usetz=TRUE),
    policy="verified existing evidence only; no refit or scientific certification")
  .nl_validate_nlrfit(object)
  object
}
