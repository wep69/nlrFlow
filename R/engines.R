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
#' @references
#' Chambers, J. M. (2016). *Extending R*. CRC Press.
#'
#' Wickham, H. (2019). *Advanced R*, 2nd ed. CRC Press.
#' @examples
#' # Example 1: register a minimal linear adapter and fit through nl_fit
#' library(nlrFlow)
#' nm1 <- basename(tempfile("demoEngine"))
#' nl_register_engine(nm1,
#'                    function(formula, data, start, lower, upper, weights, ...)
#'                      stats::lm(formula, data = data),
#'                    function(object, newdata)
#'                      as.numeric(stats::predict(object, newdata = newdata)))
#' f1 <- nl_fit(y ~ x, data.frame(x = 1:5, y = c(1, 2, 4, 4, 6)), engine = nm1)
#' predict(f1, newdata = data.frame(x = 6))
#' # Example 2: adapter with a validate_fn assertion and a version string
#' library(nlrFlow)
#' nm2 <- basename(tempfile("demoEngine"))
#' nl_register_engine(nm2,
#'                    function(formula, data, start, lower, upper, weights, ...)
#'                      stats::lm(formula, data = data),
#'                    function(object, newdata)
#'                      as.numeric(stats::predict(object, newdata = newdata)),
#'                    validate_fn = function(object) list(converged = TRUE),
#'                    version = "demo-1.0")
#' nl_fit(y ~ x, data.frame(x = 1:5, y = c(2, 3, 5, 6, 8)), engine = nm2)$fit_status$state
#' # Example 3: reserved and duplicate names are refused
#' library(nlrFlow)
#' fit_fn <- function(formula, data, start, lower, upper, weights, ...)
#'   stats::lm(formula, data = data)
#' pred_fn <- function(object, newdata)
#'   as.numeric(stats::predict(object, newdata = newdata))
#' try(nl_register_engine("nls", fit_fn, pred_fn))
#' nm3 <- basename(tempfile("demoEngine"))
#' nl_register_engine(nm3, fit_fn, pred_fn)
#' try(nl_register_engine(nm3, fit_fn, pred_fn))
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
#' Returns built-in, opt-in optional and registered custom engine names
#' separately. Optional engines (`gslnls`, `nlsr`, `drcte`) are accepted by
#' `nl_fit(engine = ...)` only when explicitly requested and their Suggests
#' package is available; they are never defaults or silent fallbacks.
#'
#' @return Named list of character vectors, `builtin`, `optional` and `custom`.
#' @references
#' Nash JC, Bhattacharjee A (2023) A Comparison of R Tools for Nonlinear
#' Least Squares Modeling. The R Journal 15(4). Bates DM, Watts DG (1988)
#' Nonlinear Regression Analysis and Its Applications. Wiley.
#' doi:10.1002/9780470316757.
#' @examples
#' # Example 1: unchanged default (built-in) engine set
#' library(nlrFlow)
#' nl_list_engines()$builtin
#' # Example 2: opt-in optional engines, never silent fallbacks
#' library(nlrFlow)
#' nl_list_engines()$optional
#' # Example 3: custom engines registered in this session (none by default)
#' library(nlrFlow)
#' nl_list_engines()$custom
#' @export
nl_list_engines <- function() {
  custom <- ls(.nl_engine_registry, all.names = FALSE)
  builtin <- .nl_builtin_engines()[seq_len(6L)]
  list(builtin = builtin, optional = .nl_optional_engines(), custom = custom)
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
