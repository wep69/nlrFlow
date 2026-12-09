# Engine registry for pluggable backends

# Internal environment for engine registry
.nl_engine_registry <- new.env(parent = emptyenv())

#' Register a custom fitting engine
#'
#' Adds a new backend engine that can be used with `nl_fit()`.
#'
#' @param name Engine name (e.g., "torch", "jax")
#' @param fit_fn Function(formula, data, start, lower, upper, weights, ...) that returns a fitted model object
#' @param predict_fn Function(object, newdata) that returns predictions
#' @param validate_fn Function(object) returning a diagnostic list with optional scalar logical `converged`, or NULL. The callback is an adapter assertion, not independent scientific validation.
#' @param version Adapter version string. The default "unspecified" records that no version was supplied.
#' @return TRUE invisibly on successful registration.
#' @details Built-in names and duplicate registrations are refused. Each new fit captures its adapter; existing objects do not consult the mutable registry for prediction.
#' @export
nl_register_engine <- function(name, fit_fn, predict_fn, validate_fn = NULL, version = "unspecified") {
  if (!is.character(name) || length(name)!=1L || is.na(name) || !grepl("^[A-Za-z][A-Za-z0-9_.-]*$",name)) stop("Engine name must be a non-empty scalar identifier.", call. = FALSE)
  if (!is.character(version) || length(version)!=1L || is.na(version) || !nzchar(version)) stop("version must be a non-empty scalar string.",call.=FALSE)
  if (name %in% .nl_builtin_engines() || .nl_has_engine(name)) stop("Engine name already reserved or registered: ",name,call.=FALSE)
  if (!is.function(fit_fn)) stop("fit_fn must be a function.", call. = FALSE)
  if (!is.function(predict_fn)) stop("predict_fn must be a function.", call. = FALSE)
  if (!is.null(validate_fn) && !is.function(validate_fn)) stop("validate_fn must be a function or NULL.", call. = FALSE)

  assign(name, list(name=name, version=version, fit = fit_fn, predict = predict_fn, validate = validate_fn),
         envir = .nl_engine_registry)
  message("Engine '", name, "' registered successfully.")
  invisible(TRUE)
}

#' List registered engines
#'
#' Returns built-in and registered custom engine names separately.
#'
#' @return Named list of character vectors, `builtin` and `custom`.
#' @export
nl_list_engines <- function() {
  custom <- ls(.nl_engine_registry, all.names = FALSE)
  builtin <- .nl_builtin_engines()[seq_len(6L)]
  list(builtin = builtin, custom = custom)
}

#' Check if a custom engine is registered
#' @param name Engine name
#' @return Logical
#' @keywords internal
.nl_has_engine <- function(name) {
  exists(name, envir = .nl_engine_registry, inherits = FALSE)
}

#' Get a custom engine
#' @param name Engine name
#' @return List with fit, predict, validate functions, or NULL
#' @keywords internal
.nl_get_engine <- function(name) {
  if (.nl_has_engine(name)) {
    get(name, envir = .nl_engine_registry, inherits = FALSE)
  } else {
    NULL
  }
}
