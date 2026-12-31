# Internal fit/refit contract v1. Public signatures are unchanged.
.nl_merge_fit_args <- function(defaults, extra, override = character()) {
  if (!length(extra)) return(defaults)
  nm <- names(extra)
  if (is.null(nm) || anyNA(nm) || any(!nzchar(nm)) || anyDuplicated(nm))
    stop("Backend arguments in ... must be uniquely named.", call. = FALSE)
  collision <- intersect(names(defaults), nm)
  if (length(setdiff(collision, override)))
    stop("Duplicate backend arguments: ", paste(setdiff(collision, override), collapse=", "), call. = FALSE)
  defaults[nm] <- extra
  defaults
}

.nl_fit_status <- function(fit, engine, warnings = character()) {
  cf <- tryCatch(if(inherits(fit,"nlme")) nlme::fixef(fit) else stats::coef(fit), error=function(e) NULL)
  finite <- is.numeric(cf) && length(cf)>0L && all(is.finite(cf))
  if (!finite) return(list(state="invalid", evidence="Missing or non-finite coefficients", warnings=warnings))
  if(identical(engine,"robust")) {
    flag <- fit$status
    state <- if(identical(flag,"converged")) "converged" else "unknown"
    if(is.character(flag)&&length(flag)==1L&&!is.na(flag)&&grepl("failed|not converg|did not converg",flag,ignore.case=TRUE)) state <- "nonconverged"
    return(list(state=state,evidence=paste("nlrob native status:",paste(flag,collapse=" ")),warnings=warnings))
  }
  if(identical(engine,"quantile")) return(list(state="unknown",evidence="nlrq return does not certify convergence",warnings=warnings))
  if(identical(engine,"nlsr")) return(list(state="unknown",evidence="nlxb return does not certify convergence; ssquares/feval/jeval are in the native object",warnings=warnings))
  if(identical(engine,"drcte")) {
    flag <- fit$fit$convergence
    state <- if(isTRUE(flag)) "converged" else if(identical(flag,FALSE)) "nonconverged" else "unknown"
    return(list(state=state,evidence="drmte native fit$convergence",warnings=warnings))
  }
  if (inherits(fit,"nls")) {
    flag <- fit$convInfo$isConv
    state <- if (isTRUE(flag)) "converged" else if (identical(flag,FALSE)) "nonconverged" else "unknown"
    return(list(state=state,evidence="nls convInfo$isConv",warnings=warnings))
  }
  # Do not infer convergence merely from a returned object for other engines.
  list(state="unknown", evidence=paste("No verified convergence adapter for",engine), warnings=warnings)
}

.nl_run_recorded <- function(backend, args, engine, formula, data, start=NULL,
                             model=NULL, call=NULL, metadata=list()) {
  if (engine %in% c("nls","nlsLM","multistart","gslnls") && is.null(metadata$engine_adapter)) args$model <- TRUE
  identity <- .nl_backend_identity(engine,custom=metadata$engine_adapter,backend=backend,
    method=args$algorithm %||% args$method %||% args$tau)
  run <- .nl_backend_call(do.call(backend,args),identity)
  fit <- run$value
  warnings <- run$warnings
  out <- .nl_wrap(fit,engine,formula,data,start,model,call,metadata)
  # Keep evaluated arguments, not just a call that may reference ephemeral variables.
  args$data <- NULL
  out$fit_spec <- list(version=1L, backend=backend, args=args,
                       engine=engine, n_input=nrow(data),
                       row_names=rownames(data))
  out$fit_status <- .nl_fit_status(fit,engine,warnings)
  out <- .nl_custom_validation(out)
  out <- .nl_check_registered_fit(out)
  out <- .nl_attach_backend(out,identity,warnings,list(elapsed_seconds=run$elapsed_seconds))
  .nl_stamp_fit(out)
}

.nl_refit_preflight <- function(object, allow_design=FALSE) {
  if (!inherits(object,"nlrfit")) stop("Expected an nlrfit object.",call.=FALSE)
  sp <- object$fit_spec
  if (is.null(sp) || !identical(sp$version,1L))
    stop("No recorded fit specification; refit the original model with this version of nlrFlow.",call.=FALSE)
  .nl_validate_nlrfit(object)
  if(!allow_design) .nl_require_design_adapter(object)
  if (!is.null(object$metadata$engine_adapter)) stop("Custom-engine resampling requires a dedicated row-alignment/refit adapter.",call.=FALSE)
  if (!identical(sp$engine,object$engine) || !identical(sp$n_input,nrow(object$data)) ||
      !identical(sp$row_names,rownames(object$data)))
    stop("Fit specification and input rows no longer agree.",call.=FALSE)
  if (!is.null(sp$args$subset)) stop("Refitting with subset is not supported; fit explicitly subsetted data first.",call.=FALSE)
  n_used <- tryCatch(as.integer(stats::nobs(object$fit)),error=function(e) NA_integer_)
  if (length(n_used)!=1L || is.na(n_used) || n_used!=nrow(object$data))
    stop("Cannot verify alignment of estimation rows; fit complete, explicitly selected data first.",call.=FALSE)
  if (!identical(object$fit_status$state,"converged"))
    stop("Original fit convergence is not confirmed: ",object$fit_status$state,call.=FALSE)
  if (!identical(object$provenance$sample$schema_version,2L) || !identical(object$provenance$sample$status,"full_input_nls"))
    stop("Cannot verify alignment of estimation rows under the current sample contract.",call.=FALSE)
  invisible(sp)
}

.nl_refit <- function(object, data, rows=NULL, response_changed=FALSE, allow_design=FALSE, start_override=NULL) {
  sp <- .nl_refit_preflight(object,allow_design=allow_design)
  if (is.null(rows)) {
    if (identical(data,object$data)) rows <- seq_len(nrow(data))
    else stop("Explicit source-row indices are required for changed data.",call.=FALSE)
  }
  if (!is.numeric(rows) || length(rows)!=nrow(data) || anyNA(rows) ||
      any(!is.finite(rows) | rows!=floor(rows) | rows<1 | rows>sp$n_input))
    stop("Invalid source-row indices for refit.",call.=FALSE)
  if(!is.logical(response_changed) || length(response_changed)!=1L || is.na(response_changed))
    stop("response_changed must be a scalar logical.",call.=FALSE)
  if(!is.data.frame(data) || !identical(names(data),names(object$data))) stop("Refit columns changed.",call.=FALSE)
  if (!is.null(object$metadata$model_predictor))
    .nl_model_domain(object$model,data[[object$metadata$model_predictor]])
  cols <- names(data)
  if(response_changed) cols <- setdiff(cols,.nl_response_column(object))
  for(nm in cols) if(!identical(data[[nm]],object$data[[nm]][rows]))
    stop("Refit data disagree with declared source rows: ",nm,call.=FALSE)
  if(any(vapply(object$provenance$formula_bindings,function(x) identical(x$state,"untracked"),logical(1))))
    stop("Untracked external formula variables prevent row-safe refitting.",call.=FALSE)
  args <- sp$args
  # Known observation-level argument: case weights. Formula-based variance
  # structures remain intact; unclassified observation-length extras fail closed.
  w <- args$weights
  if (is.numeric(w)) {
    if (length(w)!=sp$n_input) stop("Weights cannot be aligned to source rows.",call.=FALSE)
    args$weights <- w[rows]
    if(!is.null(names(w))) names(args$weights) <- rownames(data)
  }
  known <- c("formula","model","start","lower","upper","weights","correlation","params",
             "fixed","random","groups","control","algorithm","method","tau","iter",
             "start_lower","start_upper","lhstype","supp_errors","convergence_count",
             "na.action","trace","model.frame","model.matrix","jac","subset","loss")
  # Unknown non-scalar extras may encode row-specific inputs; no silent recycling.
  for (nm in setdiff(names(args),known)) {
    x <- args[[nm]]
    if (length(x)>1L && !is.function(x) && !inherits(x,"formula"))
      stop("Cannot safely remap backend argument '",nm,"' during refit.",call.=FALSE)
  }
  args$data <- data
  start_used <- object$start
  if (!is.null(start_override)) {
    # Warm start (Phase E): start the refit at supplied estimates, typically
    # the parent coefficients. The recorded specification is otherwise
    # unchanged; multistart keeps its own search and refuses the override.
    if (identical(object$engine,"multistart"))
      stop("Warm start is not available for multistart refits; the recorded search is repeated instead.",call.=FALSE)
    cf <- .nl_coef(object)
    if (!is.numeric(start_override) || !identical(names(start_override),names(cf)) ||
        any(!is.finite(start_override)))
      stop("start_override must be a finite named numeric vector matching the parent coefficients.",call.=FALSE)
    args$start <- as.list(start_override)
    start_used <- as.list(start_override)
  }
  runner <- function() .nl_run_recorded(sp$backend,args,object$engine,object$formula,
                                      data,start_used,object$model,metadata=object$metadata)
  # Multistart retains the original search algorithm and seed, not a single LM fit.
  out <- if (identical(object$engine,"multistart")) .nl_with_seed(object$metadata$seed,runner()) else runner()
  if (!identical(out$fit_status$state,"converged"))
    stop("Refit convergence not confirmed: ",out$fit_status$state,call.=FALSE)
  .nl_refit_preflight(out)
  old <- stats::coef(object$fit); new <- stats::coef(out$fit)
  if (!identical(names(old),names(new)) || !identical(dim(old),dim(new)) || length(old)!=length(new))
    stop("Refit coefficient structure differs from original fit.",call.=FALSE)
  out$provenance$parent_fit_id <- object$provenance$fit_id
  out$provenance$source_rows <- as.integer(rows)
  out$provenance$lineage$root_row_id <- object$provenance$lineage$root_row_id[rows]
  out$provenance$lineage$parent_instance_id <- object$provenance$lineage$instance_id[rows]
  out$provenance$lineage_sha256 <- digest::digest(out$provenance$lineage,algo="sha256",serialize=TRUE)
  out
}

# Canonical solver-effort profile for the NLS engines (16M).
#
# Contract: these settings express how much numerical effort the backend may
# spend. They are not statistical acceptance tolerances, and they never replace
# the caller's convergence criteria.  The profile is centralised because the
# 0.12.0.9040 source duplicated it inconsistently: stats::nls received
# maxiter=500 while minpack.lm::nlsLM received no control at all (inheriting
# its 50-iteration default), and the supplementary NIST recovery driver
# imposed tol=1e-8 on stats::nls, which provably prevents convergence on
# solvable problems (the relative-offset test cannot be reached before the
# step factor collapses to minFactor).
#
# stats::nls keeps its documented relative-offset default tol (1e-6) and gains
# only a larger minimum step factor.  minpack.lm::nlsLM keeps its documented
# relative/absolute/orthogonality tolerances and gains an iteration budget
# comparable to the nls branch.
.nl_solver_control <- function(engine = c("nls", "nlsLM")) {
  engine <- match.arg(engine)
  if (identical(engine, "nls")) return(stats::nls.control(maxiter = 500, minFactor = 2^-20))
  .nl_require("minpack.lm", "Levenberg-Marquardt fitting")
  minpack.lm::nls.lm.control(maxiter = 500, maxfev = 10000)
}
