# Phase E: bootstrap coverage additions (audit items 26, 29, 31-35).
# Adapted definitively without breaking the public API: new choices and
# arguments are appended, defaults reproduce the previous behaviour, and
# every adaptation declares its scope in the returned object.
#
# - REB (random effect block, Chambers & Chandra 2013) is adapted to the
#   fixed-effect NLS contract of nl_boot(): the marginal residual of each
#   row is decomposed into a cluster mean (the nonparametric predicted
#   cluster effect) plus a within-cluster error. It is NOT an NLME random
#   -effects bootstrap and does not refit variance components.
# - The parametric hierarchical scheme simulates a Gaussian cluster
#   intercept plus Gaussian row errors with method-of-moments variance
#   components estimated from the marginal residuals (plug-in, declared).
# - Wild multipliers gain the Gaussian ("norm") and centred Gamma
#   ("gamma", W = V - 2 with V ~ Gamma(shape = 4, scale = 0.5), so
#   E[W] = 0, Var(W) = 1 and E[W^3] = 1; Liu 1988) distributions.
# - Warm starts, an opt-in fallback engine, a failure-rate alert and an
#   opt-in future-based parallel backend with per-replicate seeds.

.nl_phase_e_types <- c("parametric_hierarchical", "reb")

# Cluster decomposition of the marginal residuals, on the identity or the
# log scale. On the log scale the decomposition is additive in
# log(y) - log(fitted), which decorrelates multiplicative cluster effects
# from the fitted level; generated responses stay positive by construction.
.nl_reb_spec <- function(object, cluster, reb_type, reb_scale, err) {
  dat <- object$data
  if (!is.null(object$design))
    stop("REB and parametric hierarchical bootstrap require a dedicated declared-design adapter.", call. = FALSE)
  ids <- .nl_cluster_ids(dat, cluster)
  if (!is.null(dim(ids)) || (is.numeric(ids) && any(!is.finite(ids))) ||
      (is.character(ids) && any(!nzchar(trimws(ids)))))
    stop("Invalid cluster labels.", call. = FALSE)
  ids <- match(ids, unique(ids))
  g <- length(unique(ids))
  if (g < 3L) stop("At least three clusters are required.", call. = FALSE)
  resp <- .nl_response_column(object)
  y <- dat[[resp]]; fitted <- err$fitted
  if (reb_scale == "log") {
    if (any(y <= 0) || any(fitted <= 0))
      stop("reb_scale='log' requires strictly positive responses and fitted values.", call. = FALSE)
    r <- log(y) - log(fitted)
  } else {
    r <- y - fitted
  }
  if (any(!is.finite(r))) stop("Non-finite marginal residuals.", call. = FALSE)
  sizes <- tabulate(ids, g)
  b <- as.numeric(tapply(r, ids, mean))
  e <- r - b[ids]
  # Method-of-moments variance components of the marginal residuals
  # (one-way random intercept decomposition), plug-in and declared.
  n <- length(r); grand <- mean(r)
  ss_within <- sum(e^2); df_within <- n - g
  sigma2_within <- if (df_within > 0L) ss_within / df_within else NA_real_
  ms_between <- if (g > 1L) sum(sizes * (b - grand)^2) / (g - 1L) else NA_real_
  n0 <- if (g > 1L) (n - sum(sizes^2) / n) / (g - 1L) else NA_real_
  sigma2_between <- if (is.finite(ms_between) && is.finite(sigma2_within) && is.finite(n0) && n0 > 0)
    max(0, (ms_between - sigma2_within) / n0) else NA_real_
  list(cluster = ids, sizes = sizes, g = g, reb_type = reb_type,
       reb_scale = reb_scale, fitted = fitted, marginal = r,
       cluster_effect = b, within = e,
       sigma_between = sqrt(sigma2_between), sigma_within = sqrt(sigma2_within),
       variance_components = c(between = sigma2_between, within = sigma2_within),
       assumptions = paste0(
         "fixed-effect NLS mean; cluster mean of marginal residuals as nonparametric ",
         "predicted cluster effect (REB adaptation, not NLME); ",
         if (reb_scale == "log") "additive decomposition on log scale; " else "additive decomposition on identity scale; ",
         "plug-in method-of-moments variance components for the parametric hierarchical scheme"))
}

# REB residual quantities for one replicate. Type 0 resamples the raw
# quantities; type 1 zero-centres and rescales them before resampling
# (Chambers & Chandra variation 1); type 2 generates as type 0 and the
# post-hoc centring/scaling of the coefficient draws is applied by the
# caller and recorded (variation 2, adapted to coefficient draws).
.nl_reb_plan <- function(dat, resp, spec) {
  g <- spec$g; ids <- spec$cluster; sizes <- spec$sizes
  b <- spec$cluster_effect; e <- spec$within
  if (spec$reb_type == 1L) {
    # Centre and reflate: E[b_i] is shrunk towards zero and Var(e) is
    # deflated by the cluster-mean removal; rescale both to the
    # method-of-moments variance components when they are estimable.
    b <- b - mean(b)
    e <- e - mean(e)
    vb <- stats::var(b); ve <- sum(e^2) / max(1L, length(e) - g)
    tb <- spec$variance_components[["between"]]; te <- spec$variance_components[["within"]]
    if (is.finite(tb) && is.finite(vb) && vb > 0) b <- b * sqrt(tb / vb)
    if (is.finite(te) && is.finite(ve) && ve > 0) e <- e * sqrt(te / ve)
  }
  draw_b <- sample.int(g, g, replace = TRUE)
  draw_e <- sample.int(g, g, replace = TRUE)
  noise <- numeric(length(ids))
  for (i in seq_len(g)) {
    pool <- e[ids == draw_e[i]]
    noise[ids == i] <- b[draw_b[i]] + sample(pool, sizes[i], replace = TRUE)
  }
  if (spec$reb_scale == "log") {
    dat[[resp]] <- spec$fitted * exp(noise)
  } else {
    dat[[resp]] <- spec$fitted + noise
  }
  if (any(!is.finite(dat[[resp]]))) stop("Nonfinite simulated response.", call. = FALSE)
  list(data = dat, rows = seq_len(nrow(dat)),
       draw = list(cluster_effect = draw_b, within_block = draw_e), noise = noise)
}

.nl_parametric_hierarchical_plan <- function(dat, resp, spec) {
  if (!is.finite(spec$sigma_between) || !is.finite(spec$sigma_within) ||
      spec$sigma_within <= 0)
    stop("Parametric hierarchical bootstrap needs estimable positive within-cluster variance (at least one cluster with two or more rows).", call. = FALSE)
  ids <- spec$cluster
  b <- stats::rnorm(spec$g, sd = spec$sigma_between)
  noise <- b[ids] + stats::rnorm(length(ids), sd = spec$sigma_within)
  if (spec$reb_scale == "log") {
    dat[[resp]] <- spec$fitted * exp(noise)
  } else {
    dat[[resp]] <- spec$fitted + noise
  }
  if (any(!is.finite(dat[[resp]]))) stop("Nonfinite simulated response.", call. = FALSE)
  list(data = dat, rows = seq_len(nrow(dat)), draw = b, noise = noise)
}

# Opt-in fallback refit with a different engine. The fallback child is a
# fresh nl_fit() on the replicate data starting from the parent estimates;
# it does not inherit the parent lineage contract, so acceptance is based
# on coefficient identity, finiteness, numeric Jacobian rank and weighted
# RSS, all recorded in the attempt ledger. Absence of the fallback package
# is a clear recorded failure, never a silent substitution.
.nl_boot_fallback <- function(object, d, rows, engine, weights) {
  pkg <- switch(engine, nlsLM = "minpack.lm", gslnls = "gslnls", nlsr = "nlsr")
  if (!requireNamespace(pkg, quietly = TRUE))
    stop("Fallback engine '", engine, "' requires the optional package '", pkg,
         "', which is not installed.", call. = FALSE)
  cf <- .nl_coef(object)
  args <- list(data = d, formula = object$formula, start = as.list(cf), engine = engine)
  w <- object$fit_spec$args$weights
  if (is.numeric(w)) args$weights <- w[rows]
  child <- do.call(nl_fit, args)
  cc <- .nl_coef(child)
  if (!identical(names(cc), names(cf)) || any(!is.finite(cc)))
    stop("Fallback refit returned an invalid coefficient vector.", call. = FALSE)
  J <- .nl_local_jacobian(object$formula, d, cc, 1e-6)
  rank <- .nl_jacobian_geometry(J * sqrt(weights[rows]))$rank
  resp <- .nl_response_column(object)
  rss <- sum(weights[rows] * (d[[resp]] - as.numeric(fitted(child)))^2)
  list(coefficients = cc, rank = rank, weighted_rss = rss,
       child_fit_id = child$provenance$fit_id)
}
