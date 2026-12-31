# Phase D: automatic differentiation, approximate Bayes and uncertainty --------

#' Fit an RTMB automatic-differentiation objective
#'
#' Builds an `RTMB::MakeADFun` objective from an R negative log-likelihood and,
#' optionally, optimizes it with `stats::nlminb`. This is the low-level high-
#' performance route for nonlinear likelihoods, latent variables, and random
#' effects that are not covered by a dedicated nlrFlow backend.
#'
#' @param objective Function receiving the parameter list/vector and returning a
#'   scalar negative log-likelihood. It must use RTMB-compatible operations.
#' @param parameters Named list or vector of starting parameter values.
#' @param random Optional parameter names integrated by Laplace approximation.
#' @param optimize Logical; optimize the objective after constructing the AD tape.
#' @param control Control list passed to `stats::nlminb`.
#' @param silent Logical passed to `RTMB::MakeADFun`.
#' @param ... Additional arguments passed to `RTMB::MakeADFun`.
#' @return An `nlr_rtmb_fit` object containing the AD function, optimizer output,
#'   and `sdreport` when available.
#' @references
#' Kristensen, K., Nielsen, A., Berg, C. W., Skaug, H. and Bell, B. M. (2016).
#' TMB: automatic differentiation and Laplace approximation. *Journal
#' of Statistical Software*, 70(5), 1--21. \doi{10.18637/jss.v070.i05}
#'
#' Skaug, H. J. and Fournier, D. A. (2006). Automatic approximation of the
#' marginal likelihood in non-Gaussian hierarchical models.
#' *Computational Statistics and Data Analysis*, 51, 699--709.
#' @examples
#' # Example 1: Gaussian nonlinear growth likelihood by AD (requires RTMB)
#' library(nlrFlow)
#' d <- subset(nl_data("agronomy_growth"), cultivar == "C1")
#' if (requireNamespace("RTMB", quietly = TRUE)) {
#'   library(RTMB)
#'   obj <- function(p) {
#'     mu <- p$A / (1 + exp(-p$k * (d$day - p$tm)))
#'     -sum(RTMB::dnorm(d$biomass_Mg_ha, mu, exp(p$ls), log = TRUE))
#'   }
#'   nl_rtmb(obj, list(A = 18, k = 0.08, tm = 50, ls = log(1)))
#' }
#' # Example 2: Mitscherlich soil-fertility likelihood by AD (requires RTMB)
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' if (requireNamespace("RTMB", quietly = TRUE)) {
#'   library(RTMB)
#'   obj <- function(p) {
#'     mu <- p$A - p$d * exp(-p$k * f$P2O5_kg_ha)
#'     -sum(RTMB::dnorm(f$grain_yield_Mg_ha, mu, exp(p$ls), log = TRUE))
#'   }
#'   nl_rtmb(obj, list(A = 8, d = 5, k = 0.02, ls = 0))
#' }
#' # Example 3: log-constrained light-response parameters by AD (requires RTMB)
#' library(nlrFlow)
#' p <- subset(nl_data("plant_physiology_light"), water_regime == "WellWatered")
#' if (requireNamespace("RTMB", quietly = TRUE)) {
#'   library(RTMB)
#'   obj <- function(z) {
#'     a <- exp(z$la); A <- exp(z$lA)
#'     mu <- A * a * p$PAR_umol_m2_s / (A + a * p$PAR_umol_m2_s) - exp(z$lRd)
#'     -sum(RTMB::dnorm(p$A_umol_CO2_m2_s, mu, exp(z$ls), log = TRUE))
#'   }
#'   nl_rtmb(obj, list(la = log(0.05), lA = log(30), lRd = log(1), ls = 0))
#' }
#' @export
nl_rtmb <- function(objective, parameters, random = NULL, optimize = TRUE,
                    control = list(), silent = TRUE, ...) {
  .nl_require("RTMB", "automatic-differentiation nonlinear models")
  if (!is.function(objective)) stop("objective must be a function.", call. = FALSE)
  identity <- .nl_backend_identity("RTMB",method=if(isTRUE(optimize)) "nlminb" else "AD tape")
  run <- .nl_backend_call(RTMB::MakeADFun(objective, parameters, random = random, silent = silent, ...),identity)
  obj <- run$value
  opt <- NULL
  sdr <- NULL
  if (isTRUE(optimize)) {
    op <- .nl_backend_call(stats::nlminb(start = obj$par, objective = obj$fn, gradient = obj$gr,
                        control = control),identity)
    opt <- op$value
    run$warnings <- c(run$warnings,op$warnings)
    .nl_require_optim(opt)
    obj$fn(opt$par)
    sdr <- tryCatch(RTMB::sdreport(obj), error = function(e) e)
  }
  structure(list(adfun = obj, optimization = opt, sdreport = sdr,
                 parameters = parameters, random = random,
                 optimized = isTRUE(optimize), call = match.call(),
                 backend_record=.nl_backend_record(identity,execution=if(inherits(sdr,"error")) "partial" else "returned",convergence=if(isTRUE(optimize)) "converged" else "not_applicable",
                   evidence=if(isTRUE(optimize)) "nlminb status and finite objective/parameters checked" else "AD tape only",
                   warnings=run$warnings,details=list(sdreport_status=if(inherits(sdr,"error")) "failed" else if(is.null(sdr)) "not_run" else "returned"))),
            class = "nlr_rtmb_fit")
}

#' Evaluate an RTMB objective and its automatic gradient
#'
#' Provides an auditable derivative interface for nonlinear objectives. The
#' first derivative is obtained from RTMB automatic differentiation. A Hessian
#' can optionally be formed by `optimHess` from the AD gradient, which is useful
#' for local curvature checks but should not be confused with a symbolic Hessian.
#'
#' @param objective RTMB-compatible scalar objective function.
#' @param parameters Parameter list/vector used to construct the AD function.
#' @param at Optional numeric vector at which derivatives are evaluated.
#' @param hessian Logical; also calculate a local Hessian from the AD gradient.
#' @param ... Additional arguments to `RTMB::MakeADFun`.
#' @return A list with value, gradient, optional Hessian, and AD object.
#' @references
#' Griewank, A. and Walther, A. (2008). Evaluating Derivatives: Principles and
#' Techniques of Algorithmic Differentiation (2nd ed.). SIAM.
#'
#' Kristensen, K., Nielsen, A., Berg, C. W., Skaug, H. and Bell, B. M. (2016).
#' TMB: Automatic differentiation and Laplace approximation. Journal of
#' Statistical Software, 70(5), 1-21.
#' @examples
#' # Example 1: quadratic objective, value/gradient/Hessian at the start (RTMB optional).
#' library(nlrFlow)
#' if (requireNamespace("RTMB", quietly = TRUE)) {
#'   nl_ad(function(p) (p$a - 2)^2 + (p$b + 1)^2, list(a = 0, b = 0))
#' }
#'
#' # Example 2: log-scale asymptote and rate, gradient only.
#' library(nlrFlow)
#' if (requireNamespace("RTMB", quietly = TRUE)) {
#'   nl_ad(function(p) (log(p$A) - log(20))^2 + (p$k - 0.1)^2,
#'         list(A = 10, k = 0.05), hessian = FALSE)
#' }
#'
#' # Example 3: power-curve least squares, derivatives away from the start.
#' library(nlrFlow)
#' if (requireNamespace("RTMB", quietly = TRUE)) {
#'   nl_ad(function(p) sum((c(1, 2.8, 5.2, 8.1) - p$a * (1:4)^p$b)^2),
#'         list(a = 1, b = 1), at = c(1.1, 1.4))
#' }
#' @export
nl_ad <- function(objective, parameters, at = NULL, hessian = TRUE, ...) {
  .nl_require("RTMB", "automatic differentiation")
  obj <- RTMB::MakeADFun(objective, parameters, silent = TRUE, ...)
  x <- if (is.null(at)) obj$par else as.numeric(at)
  if (length(x) != length(obj$par)) stop("at must have the same length as the AD parameter vector.", call. = FALSE)
  names(x) <- names(obj$par)
  val <- obj$fn(x)
  grad <- obj$gr(x)
  H <- if (isTRUE(hessian)) tryCatch(stats::optimHess(x, obj$fn, obj$gr), error = function(e) NULL) else NULL
  structure(list(value = val, gradient = grad, hessian = H, at = x, adfun = obj),
            class = "nlr_ad_result")
}

#' Run inference for a BayesRTMB model
#'
#' Routes a pre-built `BayesRTMB` model to MAP/Laplace optimization, NUTS,
#' automatic-differentiation variational inference, or the package's classical
#' route. Model construction remains explicit so priors, constraints and latent
#' variables are visible and reproducible.
#'
#' @param model A `BayesRTMB` model object, usually returned by `rtmb_model()`.
#' @param method One of `optimize`, `sample`, `variational`, or `classic`.
#' @param ... Arguments passed to the selected model method.
#' @param backend_args Optional named list of native arguments, including a native `method` without collision with the routing argument.
#' @return An `nlr_bayesrtmb_fit` object.
#' @references
#' Hoffman, M. D. and Gelman, A. (2014). The No-U-Turn sampler: Adaptively
#' setting path lengths in Hamiltonian Monte Carlo. Journal of Machine Learning
#' Research, 15, 1351-1381.
#'
#' Kristensen, K., Nielsen, A., Berg, C. W., Skaug, H. and Bell, B. M. (2016).
#' TMB: Automatic differentiation and Laplace approximation. Journal of
#' Statistical Software, 70(5), 1-21.
#' @examples
#' # Example 1: synthetic crop growth, MAP/Laplace optimize route (BayesRTMB required).
#' library(nlrFlow)
#' set.seed(610)
#' x <- 1:20; y <- 12 / (1 + exp(-0.35 * (x - 8))) + rnorm(length(x), 0, 0.25)
#' d <- data.frame(x = x, y = y)
#' \dontrun{
#' library(BayesRTMB)
#' code <- BayesRTMB::rtmb_code(
#'   setup = {X <- .data$x; Y <- .data$y},
#'   parameters = {a <- Dim(); b <- Dim(); sigma <- Dim(lower = 0)},
#'   transform = {x <- X; mu <- exp(a) / (1 + exp(-exp(b) * (x - 8)))},
#'   model = {Y ~ normal(mu, sigma); a ~ normal(2.5, 0.5);
#'            b ~ normal(-1, 0.6); sigma ~ exponential(1)})
#' mdl <- BayesRTMB::rtmb_model(data = d, code = code)
#' nl_bayes_rtmb(mdl, method = "optimize")
#' }
#'
#' # Example 2: synthetic soil saturation, variational route (BayesRTMB required).
#' library(nlrFlow)
#' set.seed(611)
#' x <- 1:20; y <- 9 * x / (4 + x) + rnorm(length(x), 0, 0.25)
#' d <- data.frame(x = x, y = y)
#' \dontrun{
#' library(BayesRTMB)
#' code <- BayesRTMB::rtmb_code(
#'   setup = {X <- .data$x; Y <- .data$y},
#'   parameters = {a <- Dim(); b <- Dim(); sigma <- Dim(lower = 0)},
#'   transform = {x <- X; mu <- exp(a) * x / (exp(b) + x)},
#'   model = {Y ~ normal(mu, sigma); a ~ normal(2, 0.5);
#'            b ~ normal(1.4, 0.6); sigma ~ exponential(1)})
#' mdl <- BayesRTMB::rtmb_model(data = d, code = code)
#' nl_bayes_rtmb(mdl, method = "variational")
#' }
#'
#' # Example 3: synthetic physiological recovery, optimize route (BayesRTMB required).
#' library(nlrFlow)
#' set.seed(612)
#' x <- 1:20; y <- 7 * (1 - exp(-0.2 * x)) + rnorm(length(x), 0, 0.25)
#' d <- data.frame(x = x, y = y)
#' \dontrun{
#' library(BayesRTMB)
#' code <- BayesRTMB::rtmb_code(
#'   setup = {X <- .data$x; Y <- .data$y},
#'   parameters = {a <- Dim(); b <- Dim(); sigma <- Dim(lower = 0)},
#'   transform = {x <- X; mu <- exp(a) * (1 - exp(-exp(b) * x))},
#'   model = {Y ~ normal(mu, sigma); a ~ normal(2, 0.5);
#'            b ~ normal(-1.6, 0.6); sigma ~ exponential(1)})
#' mdl <- BayesRTMB::rtmb_model(data = d, code = code)
#' nl_bayes_rtmb(mdl, method = "optimize")
#' }
#' @export
nl_bayes_rtmb <- function(model, method = c("optimize", "sample", "variational", "classic"), ..., backend_args=list()) {
  method <- match.arg(method)
  if(!is.list(backend_args)) stop("backend_args must be a named list.",call.=FALSE)
  .nl_bayes_rtmb_run(model,method,c(list(...),backend_args),match.call())
}

.nl_bayes_rtmb_run <- function(model, method, args, call=NULL) {
  nm <- names(args)
  if(length(args)&&(is.null(nm)||anyNA(nm)||any(!nzchar(nm))||anyDuplicated(nm))) stop("Name native arguments uniquely.",call.=FALSE)
  .nl_require("BayesRTMB", "BayesRTMB nonlinear inference")
  fun <- tryCatch(model[[method]], error = function(e) NULL)
  if (!is.function(fun)) stop("model does not expose the requested BayesRTMB inference method.", call. = FALSE)
  identity <- .nl_backend_identity("BayesRTMB",method=method,backend=fun)
  run <- .nl_backend_call(do.call(fun,args),identity)
  diagnostic <- if(method %in% c("optimize","variational")) .nl_approx_diagnostic(run$value) else list(status="not_run")
  structure(list(fit = run$value, model = model, method = method, call = call, native_diagnostic=diagnostic,
    backend_record=.nl_backend_record(identity,evidence="Backend return only; approximation or sampling diagnostics not established",warnings=run$warnings,details=list(elapsed_seconds=run$elapsed_seconds,native_diagnostic_status=diagnostic$status))),
            class = "nlr_bayesrtmb_fit")
}

#' Fast approximate Bayesian inference
#'
#' Routes BayesRTMB optimization with random-effect Laplace integration or ADVI.
#' Alternatively, a negative log posterior function gives a local Gaussian
#' approximation in explicitly supplied unconstrained coordinates. These targets
#' are distinct; neither optimizer convergence nor ELBO stability certifies calibration.
#' The function route requires the user to include all prior and Jacobian terms.
#'
#' @param model A `BayesRTMB` model or a function returning a finite scalar negative log posterior.
#' @param method `laplace` or `advi`; the function route supports only `laplace`.
#' @param variational_family Optional native ADVI family (`meanfield`, `fullrank`, `hybrid`); only for ADVI.
#' @param ... Native backend arguments, or `start` (named unconstrained vector), `gradient`, `control`, `level`, and `gradient_tol` for the function route.
#' @return An `nlr_bayes_approx` object; function route contains local mode, covariance, intervals and curvature probes in `fit`.
#' @references
#' Kucukelbir, A., Tran, D., Ranganath, R., Gelman, A. and Blei, D. M. (2017).
#' Automatic differentiation variational inference. Journal of Machine
#' Learning Research, 18, 1-45.
#'
#' Tierney, L. and Kadane, J. B. (1986). Accurate approximations for posterior
#' moments and marginal densities. Journal of the American Statistical
#' Association, 81, 82-86.
#' @examples
#' # Example 1: conditional amplitude posterior for crop growth (known rate and residual SD).
#' library(nlrFlow)
#' x <- 1:6; y <- c(2, 4, 6, 7, 8, 9); g <- 1 - exp(-0.3 * x)
#' nl_bayes_approx(function(p) sum((y - p[1] * g)^2) / 2 + p[1]^2 / 200, start = c(A = 8))
#'
#' # Example 2: soil decay, log rate with a prior on the log rate (no extra Jacobian).
#' library(nlrFlow)
#' x <- 1:5; y <- c(0.9, 0.65, 0.5, 0.4, 0.25)
#' nl_bayes_approx(function(p) sum((y - exp(-exp(p[1]) * x))^2) / 0.02 + p[1]^2 / 2,
#'                 start = c(log_k = -1))
#'
#' # Example 3: correlated Gaussian posterior in two coordinates.
#' library(nlrFlow)
#' H <- matrix(c(4, 1, 1, 3), 2); m <- c(a = 2, b = 1)
#' nl_bayes_approx(function(p) drop(crossprod(p - m, H %*% (p - m))) / 2,
#'                 start = c(a = 0, b = 0))
#' @export
nl_bayes_approx <- function(model, method = c("laplace", "advi"), ..., variational_family=NULL) {
  method <- match.arg(method)
  if(!is.null(variational_family)) {
    if(method!="advi") stop("variational_family is only for ADVI.",call.=FALSE)
    variational_family <- match.arg(variational_family,c("meanfield","fullrank","hybrid"))
  }
  if(is.function(model)) {
    if(method!="laplace") stop("Function route supports local Laplace only; ADVI requires BayesRTMB.",call.=FALSE)
    z <- .nl_local_laplace(model,...)
    return(structure(list(fit=z,model=model,method=method,approximation_target="local Gaussian in supplied coordinates",
      validation_status="local numerical checks only; calibration not established",call=match.call()),class="nlr_bayes_approx"))
  }
  dots <- list(...)
  if(method=="laplace") {
    nm <- names(dots)
    if(length(dots)&&(is.null(nm)||anyNA(nm)||any(!nzchar(nm))||anyDuplicated(nm)||any(startsWith("laplace",nm))))
      stop("Name backend arguments uniquely; laplace is controlled by nl_bayes_approx.",call.=FALSE)
    z <- .nl_bayes_rtmb_run(model,"optimize",c(list(laplace=TRUE),dots),match.call())
    target <- "native MAP/ML with requested Laplace integration; not joint posterior draws"
  } else {
    if(!is.null(variational_family)) {
      if(length(dots)&&!is.null(names(dots))&&any(startsWith("method",names(dots)))) stop("Use variational_family rather than a partial native method argument.",call.=FALSE)
      dots$method <- variational_family
    }
    z <- .nl_bayes_rtmb_run(model,"variational",dots,match.call())
    target <- "native ADVI; variational family and marginalization governed by backend arguments"
  }
  structure(list(fit=z$fit,model=model,method=method,approximation_target=target,
    native_diagnostic=z$native_diagnostic,variational_family=variational_family,validation_status="backend approximation; calibration not established",
    backend_record=z$backend_record,call=match.call()),class="nlr_bayes_approx")
}

#' Deterministic uncertainty propagation by cubature-like sigma points
#'
#' Propagates approximately Gaussian parameter uncertainty through an arbitrary
#' nonlinear derived quantity using a spherical-radial cubature rule with
#' `2p` sigma points. It is a deterministic alternative to Monte Carlo for fast
#' uncertainty propagation and is especially useful for AGR, RGR, AUC and
#' response-at-dose calculations.
#'
#' @param estimate Named parameter estimate vector.
#' @param vcov Parameter covariance matrix.
#' @param fun Function mapping a named parameter vector to a numeric result.
#' @param level Confidence level for normal-approximation intervals.
#' @param jitter Relative tolerance for negative eigenvalues due to roundoff; no diagonal ridge is added.
#' @param method Cubature (default), independent Gaussian Monte Carlo (`mc`), or randomly shifted Halton (`qmc`).
#' @param n Points per simulation batch (ignored by cubature).
#' @param batches Independent batches or random shifts (at least four).
#' @param seed Integer simulation seed; caller RNG state is restored.
#' @param transform Deterministic map from Gaussian coordinates to named physical parameters. The supplied estimate and covariance must already be on the Gaussian coordinate scale.
#' @param domain Predicate returning TRUE for admissible physical parameters. Any invalid point aborts rather than silently conditioning the distribution.
#' @return An `nlr_propagation` object with transformed center, mean, covariance,
#'   standard errors and approximate intervals.
#' @references
#' Julier, S. J. and Uhlmann, J. K. (1997). A new extension of the Kalman
#' filter to nonlinear systems. *Proceedings of SPIE*, 3068, 182--193.
#'
#' McNamee, J. and Stenger, F. (1967). Construction of fully symmetric
#' numerical integration formulas. *Numerische Mathematik*, 10,
#' 327--344.
#' @examples
#' # Example 1: deterministic cubature for a Gompertz maximum growth rate
#' library(nlrFlow)
#' ok <- nl_data("okra_growth_means")
#' fit <- nl_fit(data = ok, model = "gompertz", response = "fruit_length",
#'               predictor = "day_after_flowering", engine = "nls")
#' nl_propagate(coef(fit), vcov(fit$fit), function(b) b["Asym"] * b["k"] / exp(1))
#' # Example 2: Gaussian Monte Carlo through a log transform (positive quantity)
#' library(nlrFlow)
#' nl_propagate(c(logK = 0), matrix(0.04, 1), identity, method = "mc", n = 128,
#'              seed = 7, transform = function(z) c(K = exp(unname(z[1]))))
#' # Example 3: shifted-Halton QMC for two derived quantities at once
#' library(nlrFlow)
#' nl_propagate(c(a = 2, b = 3), diag(c(0.1, 0.2)),
#'              function(z) c(sum = sum(z), product = prod(z)),
#'              method = "qmc", n = 128, seed = 8)
#' @export
nl_propagate <- function(estimate, vcov, fun, level = 0.95, jitter = 1e-10,
                         method=c("cubature","mc","qmc"), n=1024L, batches=8L,
                         seed=42L, transform=identity, domain=function(b) TRUE) {
  .nl_level(level); .nl_finite_vector(estimate,"estimate",named=TRUE)
  if(!is.function(fun)) stop("fun must be a function.",call.=FALSE)
  if(!is.numeric(jitter) || length(jitter)!=1L || !is.finite(jitter) || jitter<0 || jitter>1e-6)
    stop("jitter must be a relative roundoff tolerance in [0,1e-6].",call.=FALSE)
  mu <- estimate; p <- length(mu); cr <- .nl_covariance_root(vcov,mu,jitter)
  method <- match.arg(method)
  fun <- .nl_propagation_eval(fun,transform,domain)
  if(method!="cubature") return(.nl_propagation_sim(mu,cr,fun,method,level,n,batches,seed))
  pts <- matrix(NA_real_,2*p,p,dimnames=list(NULL,names(mu)))
  for(j in seq_len(p)) {
    step <- sqrt(p)*cr$root[,j]; pts[2*j-1L,] <- mu+step; pts[2*j,] <- mu-step
  }
  y0 <- fun(mu); .nl_finite_vector(y0,"transformed center")
  vals <- lapply(seq_len(nrow(pts)),function(i) {
    y <- fun(stats::setNames(pts[i,],names(mu))); .nl_finite_vector(y,"transformed sigma point")
    if(length(y)!=length(y0) || !identical(names(y),names(y0))) stop("fun must return aligned fixed-length results.",call.=FALSE)
    y
  })
  Y <- do.call(rbind,vals); mn <- colMeans(Y); D <- sweep(Y,2,mn,"-")
  CY <- crossprod(D)/(2*p); se <- sqrt(diag(CY)); z <- stats::qnorm((1+level)/2)
  if(any(!is.finite(CY))||any(!is.finite(mn))) stop("Nonfinite propagated moments.",call.=FALSE)
  structure(list(center=y0,mean=mn,covariance=CY,se=se,interval=cbind(lower=mn-z*se,upper=mn+z*se),
    level=level,sigma_points=pts,transformed_points=Y,weights=rep(1/(2*p),2*p),
    covariance_rank=cr$rank,clipped_eigenvalues=cr$clipped,method="spherical-radial cubature",
    interval_scope="normal approximation; not a calibrated confidence or credible interval"),class="nlr_propagation")
}

#' Approximate Bayesian computation for nonlinear simulators
#'
#' Implements a transparent rejection-ABC workflow for simulator-based models
#' whose likelihood is unavailable or intentionally avoided. Priors are sampled,
#' simulations are summarized, distances are calculated on standardized summary
#' statistics, and either a target fraction or a fixed epsilon is retained.
#' Failed simulations may bias the target; inspect diagnostics or use strict mode.
#' A small distance does not establish summary sufficiency or posterior calibration.
#'
#' @param observed Observed data object passed to `summary_fun`.
#' @param simulator Function of one named parameter vector returning simulated data.
#' @param prior_sampler Function taking integer `n` and returning an `n x p` matrix/data frame.
#' @param summary_fun Function returning a numeric summary vector.
#' @param n_sim Number of prior predictive simulations.
#' @param tolerance Target fraction of attempted simulations retained, in (0,1), unless epsilon is supplied; all cutoff ties are retained.
#' @param seed Random seed.
#' @param scale Optional positive scale vector for summary statistics. If `NULL`,
#'   robust scales are estimated from simulated summaries.
#' @param epsilon Optional finite nonnegative fixed distance cutoff; overrides fraction selection.
#' @param strict Logical; stop if any simulator or distance fails.
#' @return An `nlr_abc` object with accepted parameters, summaries and distances.
#' @references
#' Beaumont, M. A., Zhang, W. and Balding, D. J. (2002). Approximate Bayesian
#' computation in population genetics. Genetics, 162, 2025-2035.
#'
#' Sisson, S. A., Fan, Y. and Tanaka, M. M. (2007). Sequential Monte Carlo
#' without likelihoods. Proceedings of the National Academy of Sciences, 104,
#' 1760-1765.
#' @examples
#' # Example 1: Gompertz fruit growth, summary-statistic ABC (small n_sim for illustration).
#' library(nlrFlow)
#' set.seed(11)
#' obs <- 20 * exp(-exp(-0.4 * ((1:10) - 4))) + rnorm(10, 0, 0.4)
#' sim <- function(p) p["Asym"] * exp(-exp(-p["k"] * ((1:10) - p["xmid"]))) + rnorm(10, 0, 0.5)
#' prior <- function(n) cbind(Asym = runif(n, 15, 25), k = runif(n, 0.1, 1), xmid = runif(n, 1, 8))
#' fit <- nl_abc(obs, sim, prior, function(z) c(mean = mean(z), sd = sd(z), max = max(z)),
#'               n_sim = 500, tolerance = 0.05, seed = 11)
#' colMeans(fit$accepted)
#'
#' # Example 2: monomolecular saturation, full simulated vector as summary.
#' library(nlrFlow)
#' obs <- c(1.2, 2.1, 3.4, 4.6, 5.5, 6.1)
#' sim <- function(p) p["A"] * (1 - exp(-p["k"] * (1:6))) + rnorm(6, 0, 0.2)
#' prior <- function(n) cbind(A = runif(n, 5, 10), k = runif(n, 0.1, 1))
#' fit <- nl_abc(obs, sim, prior, function(z) z, n_sim = 500, tolerance = 0.05, seed = 12)
#' colMeans(fit$accepted)
#'
#' # Example 3: exponential decay with unknown noise scale, fixed summary scales.
#' library(nlrFlow)
#' obs <- c(0.82, 0.61, 0.45, 0.33, 0.25)
#' sim <- function(p) exp(-p["k"] * (1:5)) + rnorm(5, 0, p["sd"])
#' prior <- function(n) cbind(k = runif(n, 0.01, 1), sd = runif(n, 0.01, 0.3))
#' fit <- nl_abc(obs, sim, prior, function(z) c(mean(z), diff(range(z))),
#'               n_sim = 500, tolerance = 0.05, seed = 13, scale = c(0.2, 0.2))
#' colMeans(fit$accepted)
#' @export
nl_abc <- function(observed, simulator, prior_sampler, summary_fun,
                   n_sim = 10000, tolerance = 0.01, seed = 20260817,
                   scale = NULL, epsilon=NULL, strict=FALSE) {
  if (!is.function(simulator) || !is.function(prior_sampler) || !is.function(summary_fun)) stop("simulator, prior_sampler and summary_fun must be functions.", call. = FALSE)
  .nl_count(n_sim,"n_sim",100L); .nl_level(tolerance)
  if(!is.null(epsilon)&&(!is.numeric(epsilon)||length(epsilon)!=1L||!is.finite(epsilon)||epsilon<0)) stop("epsilon must be finite and nonnegative.",call.=FALSE)
  if(!is.logical(strict)||length(strict)!=1L||is.na(strict)) stop("strict must be a scalar logical.",call.=FALSE)
  if(!is.numeric(seed)||length(seed)!=1L||!is.finite(seed)||seed!=floor(seed)||seed<0||seed>.Machine$integer.max) stop("seed must be a nonnegative integer.",call.=FALSE)
  .nl_rng_saved <- .nl_rng_state(); on.exit(.nl_rng_restore(.nl_rng_saved), add = TRUE); set.seed(seed)
  pars <- as.matrix(prior_sampler(n_sim))
  if(!is.numeric(pars) || nrow(pars)!=n_sim || ncol(pars)<1L || any(!is.finite(pars))) stop("prior_sampler must return finite numeric draws with n_sim rows.",call.=FALSE)
  if(is.null(colnames(pars))) colnames(pars) <- paste0("par",seq_len(ncol(pars)))
  if(anyNA(colnames(pars)) || any(!nzchar(colnames(pars))) || anyDuplicated(colnames(pars))) stop("Invalid prior parameter names.",call.=FALSE)
  obs_s <- summary_fun(observed); .nl_finite_vector(obs_s,"observed summary")
  if(!is.null(names(obs_s))&&(anyNA(names(obs_s))||any(!nzchar(names(obs_s)))||anyDuplicated(names(obs_s)))) stop("Invalid summary names.",call.=FALSE)
  S <- matrix(NA_real_,n_sim,length(obs_s),dimnames=list(NULL,names(obs_s))); failure <- rep(NA_character_,n_sim)
  for(i in seq_len(n_sim)) {
    ss <- tryCatch(summary_fun(simulator(stats::setNames(pars[i,],colnames(pars)))),error=function(e)e)
    if(inherits(ss,"error")) { failure[i] <- conditionMessage(ss); next }
    if(!is.numeric(ss) || !is.null(dim(ss)) || length(ss)!=length(obs_s) || !identical(names(ss),names(obs_s)) || any(!is.finite(ss))) { failure[i] <- "Invalid or misaligned summary"; next }
    S[i,] <- ss
  }
  valid <- which(is.na(failure)); n_keep <- if(is.null(epsilon)) max(1L,ceiling(tolerance*n_sim)) else 1L
  if(length(valid)<max(2L,n_keep)) stop("Too few valid simulations for requested acceptance rule.",call.=FALSE)
  scale_source <- rep("supplied",length(obs_s))
  if(is.null(scale)) {
    scale <- apply(S[valid,,drop=FALSE],2,stats::mad); scale_source[] <- "MAD"; bad <- !is.finite(scale) | scale<=0
    if(any(bad)) { scale[bad] <- apply(S[valid,bad,drop=FALSE],2,stats::sd); scale_source[bad] <- "SD" }
    bad <- !is.finite(scale)|scale<=0; scale[bad] <- 1; scale_source[bad] <- "unit fallback"
  }
  if(!is.numeric(scale) || length(scale)!=length(obs_s) || any(!is.finite(scale)|scale<=0)) stop("scale must be positive, finite and match summary dimension.",call.=FALSE)
  if(!is.null(names(scale)) && !identical(names(scale),names(obs_s))) stop("scale names must match observed summary order.",call.=FALSE)
  Z <- sweep(sweep(S[valid,,drop=FALSE],2,obs_s,"-"),2,scale,"/"); dist <- rep(Inf,n_sim); dist[valid] <- .nl_abc_distance(Z)
  bad_dist <- valid[!is.finite(dist[valid])]; failure[bad_dist] <- "Distance overflow"; valid <- valid[is.finite(dist[valid])]
  if(length(valid)<n_keep) stop("Too few finite ABC distances.",call.=FALSE)
  # Include all ties at the cutoff rather than favoring early prior draws.
  if(strict&&any(!is.na(failure))) stop("Simulator or distance failures under strict ABC.",call.=FALSE)
  cutoff <- if(is.null(epsilon)) sort(dist[valid])[n_keep] else epsilon
  keep <- valid[dist[valid]<=cutoff]; keep <- keep[order(dist[keep])]
  if(!length(keep)) stop("No simulations accepted at the fixed epsilon.",call.=FALSE)
  structure(list(accepted=pars[keep,,drop=FALSE],distances=dist[keep],all_distances=dist,
    observed_summary=obs_s,simulated_summaries=S,scale=scale,scale_source=scale_source,tolerance=tolerance,cutoff=cutoff,
    epsilon=epsilon,acceptance_rule=if(is.null(epsilon)) "adaptive fraction" else "fixed epsilon",accepted_ids=keep,
    diagnostics=list(n_accepted=length(keep),n_cutoff_ties=sum(dist[valid]==cutoff),
      status=if(length(valid)<n_sim) "incomplete: simulator/distance failures may bias target" else "uncalibrated",
      constant_scale_fallback=which(scale_source=="unit fallback")),
    n_sim=n_sim,n_valid=length(valid),n_failed=n_sim-length(valid),failures=failure,seed=seed,
    acceptance_rate=length(keep)/n_sim,valid_acceptance_rate=length(keep)/length(valid),
    scope="approximate rejection ABC; invalid simulator draws excluded and ties retained"),class="nlr_abc")
}
