# Phase F: Bayesian modernisation adapted without breaking the public API.
# Optional engines (cmdstanr, priorsense) stay in Suggests and are opt-in;
# absence is a clear error, never a silent fallback.

.nl_phase_f_flag <- function(x, name) {
  if (!is.logical(x) || length(x) != 1L || is.na(x))
    stop(name, " must be TRUE or FALSE.", call. = FALSE)
  x
}

# Weakly informative priors by user-supplied scale (audit item 20).
# scale_priors: data.frame with columns parameter, scale and optionally
# center (default 0), multiplier (default 2.5), class (default "nlpar").
# The generated prior is normal(center, multiplier * scale) on the native
# coefficient scale; no scale is invented by the package.
.nl_scale_priors <- function(scale_priors) {
  if (is.null(scale_priors)) return(NULL)
  if (!is.data.frame(scale_priors) || !nrow(scale_priors) ||
      !all(c("parameter", "scale") %in% names(scale_priors)))
    stop("scale_priors must be a data.frame with parameter and scale columns.",
         call. = FALSE)
  extra <- setdiff(names(scale_priors),
                   c("parameter", "scale", "center", "multiplier", "class"))
  if (length(extra))
    stop("Unknown scale_priors columns: ", paste(extra, collapse = ", "),
         call. = FALSE)
  parameter <- as.character(scale_priors$parameter)
  if (anyNA(parameter) || any(!nzchar(parameter)) || anyDuplicated(parameter))
    stop("scale_priors$parameter must be unique nonempty names.", call. = FALSE)
  scale <- scale_priors$scale
  if (!is.numeric(scale) || any(!is.finite(scale)) || any(scale <= 0))
    stop("scale_priors$scale must be finite and positive (user-supplied scale).",
         call. = FALSE)
  center <- if ("center" %in% names(scale_priors)) scale_priors$center else rep(0, length(parameter))
  multiplier <- if ("multiplier" %in% names(scale_priors)) scale_priors$multiplier else rep(2.5, length(parameter))
  class <- if ("class" %in% names(scale_priors)) as.character(scale_priors$class) else rep("nlpar", length(parameter))
  if (!is.numeric(center) || any(!is.finite(center)) ||
      !is.numeric(multiplier) || any(!is.finite(multiplier)) || any(multiplier <= 0) ||
      anyNA(class) || any(!nzchar(class)))
    stop("scale_priors center/multiplier/class are invalid.", call. = FALSE)
  sd <- multiplier * scale
  spec <- data.frame(parameter = parameter, center = center, scale = scale,
                     multiplier = multiplier, sd = sd, class = class,
                     prior = sprintf("normal(%s,%s)", format(center, digits = 15),
                                     format(sd, digits = 15)),
                     stringsAsFactors = FALSE)
  priors <- do.call(c, lapply(seq_len(nrow(spec)), function(i) {
    if (identical(spec$class[i], "nlpar"))
      brms::set_prior(spec$prior[i], nlpar = spec$parameter[i])
    else
      brms::set_prior(spec$prior[i], class = spec$class[i],
                      coef = spec$parameter[i])
  }))
  list(priors = priors, spec = spec,
       note = paste("Weakly informative normal(center, multiplier*scale) priors",
                    "on the native coefficient scale; scales supplied by the user,",
                    "none invented. Sensitivity remains a separate diagnostic."))
}

# cmdstanr gate for Pathfinder/Laplace (audit items 8-9).
.nl_cmdstanr_gate <- function(algorithm, backend) {
  if (!identical(backend, "cmdstanr"))
    stop("algorithm = \"", algorithm, "\" requires backend = \"cmdstanr\"; ",
         "the rstan backend does not provide it. No silent fallback.",
         call. = FALSE)
  .nl_require("cmdstanr", paste0("Stan ", algorithm, " approximation"))
  path <- tryCatch(cmdstanr::cmdstan_path(error_on_NA = FALSE),
                   error = function(e) NA_character_)
  if (length(path) != 1L || is.na(path) || !nzchar(path))
    stop("cmdstanr is installed but no CmdStan toolchain was found; ",
         "run cmdstanr::install_cmdstan() or set the CmdStan path. ",
         "No silent fallback to sampling.", call. = FALSE)
  path
}

# priorsense power-scaling sensitivity (audit item 21). Requires log-prior
# and log-likelihood evaluations in the draws (brms save_pars(all = TRUE));
# priorsense itself errors clearly when they are absent.
.nl_priorsense <- function(fit, sensitivity_args) {
  if (!is.list(sensitivity_args) ||
      (length(sensitivity_args) &&
       (is.null(names(sensitivity_args)) || anyNA(names(sensitivity_args)) ||
        any(!nzchar(names(sensitivity_args))) || anyDuplicated(names(sensitivity_args)))))
    stop("sensitivity_args must be a uniquely named list.", call. = FALSE)
  .nl_require("priorsense", "Power-scaling prior/likelihood sensitivity")
  result <- do.call(priorsense::powerscale_sensitivity,
                    c(list(x = fit), sensitivity_args))
  list(result = result,
       method = "priorsense power-scaling (cjs_dist gradient by default)",
       interpretation = paste("Prior/likelihood sensitivity values near or above",
                              "the priorsense diagnosis threshold flag potential",
                              "prior-likelihood conflict or weak data; they do not",
                              "by themselves prove a prior is wrong. Inspect",
                              "powerscale_sequence plots before changing priors."))
}

# Residual K-fold when PSIS-LOO is unreliable (audit item 13), via native
# brms::kfold on each fit; only run when explicitly requested.
.nl_bayes_kfold <- function(fits, K, seed) {
  if (!is.numeric(K) || length(K) != 1L || !is.finite(K) || K != round(K) || K < 2)
    stop("kfold must be an integer >= 2.", call. = FALSE)
  out <- lapply(fits, function(z)
    .nl_with_seed(seed, brms::kfold(z$fit, K = as.integer(K))))
  names(out) <- names(fits)
  out
}
