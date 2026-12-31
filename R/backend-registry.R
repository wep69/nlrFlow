# 03C: backend identity and execution evidence, not scientific certification.
.nl_backend_registry <- function() {
  data.frame(engine=c("nls","nlsLM","multistart","gnls","robust","quantile",
    "nlme","saemix","brms","nlmixr2","deSolve","RTMB","BayesRTMB","ctsmTMB","qrNLMM","Julia","PySR",
    "gslnls","nlsr","drcte"),
    language=c(rep("R",15L),"Julia","Python/Julia",rep("R",3L)),
    package=c("stats","minpack.lm","nls.multstart","nlme","robustbase","quantreg",
      "nlme","saemix","brms","nlmixr2","deSolve","RTMB","BayesRTMB","ctsmTMB","qrNLMM",NA, "reticulate",
      "gslnls","nlsr","drcte"),
    entrypoint=c("nls","nlsLM","nls_multstart","gnls","nlrob","nlrq","nlme","saemix","brm",
      "nlmixr2","ode","MakeADFun","model method","estimate","QRNLMM","runner","PySRRegressor",
      "gsl_nls","nlxb","drmte"),
    stringsAsFactors=FALSE)
}
.nl_backend_version <- function(pkg) {
  if(length(pkg)!=1L || is.na(pkg)) return(NA_character_)
  tryCatch(if(isNamespaceLoaded(pkg)) as.character(getNamespaceVersion(pkg)) else as.character(utils::packageVersion(pkg)),error=function(e) NA_character_)
}
.nl_backend_identity <- function(engine, package=NULL, entrypoint=NULL, method=NULL,
                                 custom=NULL, backend=NULL) {
  row <- .nl_backend_registry(); row <- row[row$engine==engine,,drop=FALSE]
  if(!is.null(custom)) {
    return(list(engine=engine,language="R custom adapter",package=NA_character_,
      version=custom$version,entrypoint="registered fit callback",method=method,
      function_namespace=NA_character_))
  }
  if(!nrow(row)) stop("Unknown backend identity: ",engine,call.=FALSE)
  pkg <- package %||% row$package[[1L]]
  owner <- if(is.function(backend)) environmentName(environment(backend)) else NA_character_
  list(engine=engine,language=row$language[[1L]],package=pkg,
       version=.nl_backend_version(pkg),entrypoint=entrypoint %||% row$entrypoint[[1L]],
       method=method,function_namespace=owner)
}
.nl_backend_record <- function(identity, execution="returned", convergence="unknown",
                               evidence="No verified convergence adapter", warnings=character(),
                               details=list()) {
  if(!execution %in% c("returned","failed","not_run","partial") ||
     !convergence %in% c("converged","nonconverged","unknown","invalid","not_applicable"))
    stop("Invalid backend execution state.",call.=FALSE)
  list(schema_version=1L,identity=identity,execution=execution,convergence=convergence,
       evidence=evidence,warnings=as.character(warnings),details=details,
       scientific_validation="not_established",created_utc=format(Sys.time(),tz="UTC",usetz=TRUE))
}
# Preserve the native error classes/message and warnings; do not convert errors into fits.
.nl_backend_call <- function(expr, identity) {
  warnings <- character(); started <- proc.time()[["elapsed"]]
  value <- tryCatch(withCallingHandlers(force(expr),warning=function(w) {
    warnings <<- c(warnings,conditionMessage(w))
  }),error=function(e) {
    rec <- .nl_backend_record(identity,execution="failed",warnings=warnings,
      evidence=conditionMessage(e),details=list(elapsed_seconds=proc.time()[["elapsed"]]-started))
    err <- structure(list(message=conditionMessage(e),call=conditionCall(e),
      parent=e,backend_record=rec),class=unique(c("nlr_backend_error",class(e),"error","condition")))
    stop(err)
  })
  list(value=value,warnings=warnings,elapsed_seconds=proc.time()[["elapsed"]]-started)
}
.nl_attach_backend <- function(object, identity, warnings=character(), details=list()) {
  if(is.null(object$fit_status)) object$fit_status <- .nl_fit_status(object$fit,object$engine,warnings)
  s <- object$fit_status
  object$backend_record <- .nl_backend_record(identity,convergence=s$state,evidence=s$evidence,
    warnings=warnings,details=details)
  object
}
# Distinguish declared dependency, checked namespace, and method-specific support.
.nl_capability_evidence <- function(x) {
  x$dependency_available <- vapply(x$package,function(pkg) {
    if(pkg=="internal") TRUE else tryCatch(requireNamespace(pkg,quietly=TRUE),error=function(e) FALSE)
  },logical(1))
  x$package_version <- vapply(x$package,function(pkg) {
    if(pkg=="internal") .nl_package_version() else .nl_backend_version(pkg)
  },character(1))
  x$runtime_probe <- ifelse(x$package=="internal","not_required",ifelse(x$dependency_available,"namespace_loaded","namespace_unavailable"))
  x$implementation_status <- "implemented_restricted"
  x$available <- x$dependency_available
  x$availability_note <- "Dependency check only; method-specific assumptions and runtime validation required."
  x$availability_note[x$package=="internal"] <- "Internal entry point; input-specific restrictions apply."
  # These capabilities use a Julia-produced artifact or launch Julia; do not import or install Julia implicitly.
  sc <- x$capability %in% c("neural_ODE","universal_differential_equation","PINN","UDE_symbolic_discovery","dynamic_control")
  exe <- nzchar(.nl_sciml_julia())
  x$dependency_available[sc] <- NA
  x$package_version[sc] <- NA_character_
  x$runtime_probe[sc] <- if(exe) "executable_found_packages_not_checked" else "executable_unavailable"
  x$available[sc] <- FALSE
  x$availability_note[sc] <- if(exe) "Julia found; packages not checked. Call nl_sciml_available(check_packages=TRUE) explicitly." else "Julia executable not found. Dry-run specifications may be available."
  x$implementation_status[sc] <- "exploratory_restricted"
  py <- x$capability=="symbolic_regression"
  x$available[py] <- FALSE
  x$runtime_probe[py & x$dependency_available] <- "python_environment_not_checked"
  x$availability_note[py] <- "Reticulate namespace is not proof of PySR availability; Python is checked only at execution."
  x$implementation_status[py] <- "exploratory_restricted"
  blocked <- x$capability=="Bayesian_LOO"
  x$available[blocked] <- x$dependency_available[blocked] & requireNamespace("brms",quietly=TRUE) & requireNamespace("posterior",quietly=TRUE)
  x$implementation_status[blocked] <- "implemented_restricted"
  x$availability_note[blocked] <- "08C: independent continuous rows only; native R/Stan validation pending."
  external <- x$capability %in% c("agricultural_selfstarts","dose_response")
  x$available[external] <- FALSE
  x$implementation_status[external] <- "external_reference_not_integrated"
  x$availability_note[external] <- "External package reference; no direct fitting adapter established in this snapshot."
  fallback <- x$capability=="surrogate"
  x$available[fallback] <- TRUE
  x$availability_note[fallback] <- "Quadratic route is internal; GP route requires DiceKriging."
  x$scientific_validation <- "not_established"
  x
}
# ODE solvers can return a finite but truncated trajectory. Check requested grid.
.nl_ode_output_check <- function(sol,times,states) {
  if(!is.matrix(sol) || !is.numeric(sol) || nrow(sol)!=length(times) ||
     ncol(sol)<length(states)+1L || anyDuplicated(colnames(sol)) ||
     !identical(colnames(sol)[seq_len(length(states)+1L)],c("time",states)) || any(!is.finite(sol)) ||
     !isTRUE(all.equal(as.numeric(sol[,1L]),as.numeric(times),tolerance=1e-10,check.attributes=FALSE)))
    stop("Incomplete or invalid ODE trajectory; requested time grid and state columns must match.",call.=FALSE)
  invisible(TRUE)
}
