# Internal utilities --------------------------------------------------------
.nl_stop_missing <- function(pkg, feature = pkg) {
  stop(sprintf("%s requires optional package '%s'. Install it before using this backend.", feature, pkg), call. = FALSE)
}
.nl_require <- function(pkg, feature = pkg) {
  if (!requireNamespace(pkg, quietly = TRUE)) .nl_stop_missing(pkg, feature)
  invisible(TRUE)
}
.nl_response_name <- function(formula) all.vars(formula[[2L]])[1L]
.nl_predictor_names <- function(formula) setdiff(all.vars(formula), .nl_response_name(formula))
.nl_n <- function(object) {
  stats::nobs(object)
}
.nl_aicc <- function(object) {
  tryCatch({
    .nl_validation_response(object)
    if (!.nl_gaussian_nls(object)) return(NA_real_)
    unname(.nl_information(object)["AICc"])
  },error=function(e) NA_real_)
}
.nl_rmse <- function(obs, pred) .nl_legacy_error_metrics(obs,pred)[["RMSE"]]
.nl_mae <- function(obs, pred) .nl_legacy_error_metrics(obs,pred)[["MAE"]]
.nl_legacy_error_metrics <- function(obs,pred) {
  if(!is.numeric(obs)||!is.numeric(pred)||!is.null(dim(obs))||!is.null(dim(pred))||length(obs)!=length(pred))
    stop("Observed and predicted values must be aligned numeric vectors.",call.=FALSE)
  e <- as.double(obs)-as.double(pred); e <- e[!is.na(e)]
  if(!length(e)) return(c(RMSE=NaN,MAE=NaN))
  if(any(is.infinite(e))) return(c(RMSE=Inf,MAE=Inf))
  .nl_error_metrics(e)
}
.nl_rhs_eval <- function(formula, data, par) {
  rhs <- formula[[3L]]
  env <- list2env(c(as.list(data), as.list(par)), parent = environment(formula) %||% parent.frame())
  eval(rhs, envir = env)
}
`%||%` <- function(x, y) if (is.null(x)) y else x
.nl_mvrnorm <- function(n, mu, Sigma) {
  p <- length(mu)
  if (p == 1L) return(matrix(stats::rnorm(n, mu, sqrt(Sigma)), ncol = 1L, dimnames = list(NULL, names(mu))))
  ev <- eigen((Sigma + t(Sigma))/2, symmetric = TRUE)
  val <- pmax(ev$values, 0)
  A <- ev$vectors %*% diag(sqrt(val), p)
  z <- matrix(stats::rnorm(n * p), n, p)
  out <- sweep(z %*% t(A), 2, mu, `+`)
  colnames(out) <- names(mu)
  out
}
.nl_unwrap <- function(x) if (inherits(x, "nlrfit")) x$fit else x
.nl_wrap <- function(fit, engine, formula, data, start = NULL, model = NULL, call = NULL, metadata = list()) {
  out <- structure(list(fit = fit, engine = engine, formula = formula, data = data, start = start,
                 model = model, call = call, metadata = metadata), class = "nlrfit")
  .nl_stamp_fit(out)
}
.nl_extract_vcov <- function(object) {
  fit <- .nl_unwrap(object)
  tryCatch(stats::vcov(fit), error = function(e) NULL)
}
.nl_coef <- function(object) stats::coef(.nl_unwrap(object))
.nl_obs_pred <- function(object, newdata = NULL) {
  if (!inherits(object, "nlrfit")) stop("object must be an nlrfit object", call. = FALSE)
  dat <- newdata %||% object$data
  pred <- as.numeric(stats::predict(object, newdata = dat))
  list(data = dat, pred = pred)
}
