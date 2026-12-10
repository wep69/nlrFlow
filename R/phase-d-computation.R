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
#' @examples
#' \dontrun{
#' # RTMB overrides the likelihood functions for automatic-differentiation types,
#' # so it must be attached before the objective is evaluated.
#' library(RTMB)
#' # Agronomy: Gaussian nonlinear growth likelihood.
#' d <- subset(nl_data("agronomy_growth"), cultivar == "C1")
#' obj <- function(p) { mu <- p$A/(1+exp(-p$k*(d$day-p$tm))); -sum(RTMB::dnorm(d$biomass_Mg_ha,mu,exp(p$ls),log=TRUE)) }
#' nl_rtmb(obj, list(A=18,k=.08,tm=50,ls=log(1)))
#' # Soil fertility: nonlinear Mitscherlich likelihood.
#' f <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' obj2 <- function(p) { mu <- p$A-p$d*exp(-p$k*f$P2O5_kg_ha); -sum(RTMB::dnorm(f$grain_yield_Mg_ha,mu,exp(p$ls),log=TRUE)) }
#' nl_rtmb(obj2, list(A=8,d=5,k=.02,ls=0))
#' # Plant physiology: arbitrary constrained parameterization in the objective.
#' p <- subset(nl_data("plant_physiology_light"), water_regime == "WellWatered")
#' obj3 <- function(z) { a<-exp(z$la); A<-exp(z$lA); mu<-A*a*p$PAR_umol_m2_s/(A+a*p$PAR_umol_m2_s)-exp(z$lRd); -sum(RTMB::dnorm(p$A_umol_CO2_m2_s,mu,exp(z$ls),log=TRUE)) }
#' nl_rtmb(obj3, list(la=log(.05),lA=log(30),lRd=log(1),ls=0))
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
#' @examples
#' \dontrun{
#' nl_ad(function(p) (p$a-2)^2 + (p$b+1)^2, list(a=0,b=0))
#' nl_ad(function(p) (log(p$A)-log(20))^2 + (p$k-.1)^2, list(A=10,k=.05))
#' nl_ad(function(p) sum((c(1,2,3)-p$a*c(1,2,3)^p$b)^2), list(a=1,b=1))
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
#' @examples
#' \dontrun{
#' # Dim() is exported by BayesRTMB, not by RTMB >= 2.0.
#' library(BayesRTMB)
#' # Synthetic crop growth: optimize.
#' set.seed(610)
#' x <- 1:20; y <- 12/(1+exp(-.35*(x-8)))+rnorm(length(x),0,.25)
#' code <- BayesRTMB::rtmb_code(
#'   setup={X <- .data$x; Y <- .data$y},
#'   parameters={a <- Dim(); b <- Dim(); sigma <- Dim(lower=0)},
#'   transform={x <- X; mu <- exp(a)/(1+exp(-exp(b)*(x-8)))},
#'   model={Y ~ normal(mu,sigma); a ~ normal(2.5,0.5);
#'           b ~ normal(-1,0.6); sigma ~ exponential(1)})
#' mdl <- BayesRTMB::rtmb_model(data=data.frame(x=x,y=y),code=code)
#' nl_bayes_rtmb(mdl,method="optimize")
#' 
#' # Synthetic soil saturation: variational.
#' set.seed(611)
#' x <- 1:20; y <- 9*x/(4+x)+rnorm(length(x),0,.25)
#' code <- BayesRTMB::rtmb_code(
#'   setup={X <- .data$x; Y <- .data$y},
#'   parameters={a <- Dim(); b <- Dim(); sigma <- Dim(lower=0)},
#'   transform={x <- X; mu <- exp(a)*x/(exp(b)+x)},
#'   model={Y ~ normal(mu,sigma); a ~ normal(2,0.5);
#'           b ~ normal(1.4,0.6); sigma ~ exponential(1)})
#' mdl <- BayesRTMB::rtmb_model(data=data.frame(x=x,y=y),code=code)
#' nl_bayes_rtmb(mdl,method="variational")
#' 
#' # Synthetic physiological recovery: optimize.
#' set.seed(612)
#' x <- 1:20; y <- 7*(1-exp(-.2*x))+rnorm(length(x),0,.25)
#' code <- BayesRTMB::rtmb_code(
#'   setup={X <- .data$x; Y <- .data$y},
#'   parameters={a <- Dim(); b <- Dim(); sigma <- Dim(lower=0)},
#'   transform={x <- X; mu <- exp(a)*(1-exp(-exp(b)*x))},
#'   model={Y ~ normal(mu,sigma); a ~ normal(2,0.5);
#'           b ~ normal(-1.6,0.6); sigma ~ exponential(1)})
#' mdl <- BayesRTMB::rtmb_model(data=data.frame(x=x,y=y),code=code)
#' nl_bayes_rtmb(mdl,method="optimize")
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
#' @examples
#' # Conditional amplitude posterior for crop growth (known rate and residual SD).
#' x <- 1:6; y <- c(2,4,6,7,8,9); g <- 1-exp(-.3*x)
#' nl_bayes_approx(function(p) sum((y-p[1]*g)^2)/2+p[1]^2/200, start=c(A=8))
#' # Soil: log rate with a prior on log rate (no additional Jacobian).
#' x <- 1:5; y <- c(.9,.65,.5,.4,.25)
#' nl_bayes_approx(function(p) sum((y-exp(-exp(p[1])*x))^2)/.02+p[1]^2/2, start=c(log_k=-1))
#' # Physiology: correlated Gaussian posterior in two coordinates.
#' H <- matrix(c(4,1,1,3),2); m <- c(a=2,b=1)
#' nl_bayes_approx(function(p) drop(crossprod(p-m,H%*%(p-m)))/2, start=c(a=0,b=0))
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
#' @examples
#' ok <- nl_data("okra_growth_means"); fit <- nl_fit(data=ok,model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls")
#' nl_propagate(coef(fit),vcov(fit$fit),function(b) b["Asym"]*b["k"]/exp(1))
#' f <- subset(nl_data("soil_fertility_p"),soil_class=="Loamy"); sf <- nl_fit(data=f,model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls")
#' nl_propagate(coef(sf),vcov(sf$fit),function(b) -log(.5)/b["k"])
#' s <- subset(nl_data("soil_infiltration"),management=="NoTill"); si <- nl_fit(data=s,model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls")
#' nl_propagate(coef(si),vcov(si$fit),function(b) b["Vmax"]*.5)
#' nl_propagate(c(a=2),matrix(.04,1),identity,method="mc",n=128)
#' nl_propagate(c(logK=0),matrix(.04,1),identity,method="qmc",n=128,
#'   transform=function(z)c(K=exp(unname(z[1]))))
#' nl_propagate(c(a=2,b=3),diag(c(.1,.2)),function(z)c(sum=sum(z),product=prod(z)))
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
#' @examples
#' \dontrun{
#' obs <- nl_data("okra_growth_means")$fruit_length
#' prior <- function(n) cbind(Asym=runif(n,15,25),k=runif(n,.1,1),xmid=runif(n,1,8))
#' sim <- function(p) p["Asym"]*exp(-exp(-p["k"]*((1:10)-p["xmid"]))) + rnorm(10,0,.5)
#' nl_abc(obs,sim,prior,function(z)c(mean=mean(z),sd=sd(z),max=max(z)),n_sim=2000)
#' nl_abc(c(1,2,4,7),function(p)p[1]*(1-exp(-p[2]*(1:4))),function(n)cbind(A=runif(n,5,10),k=runif(n,.1,1)),function(z)c(z),n_sim=1000)
#' nl_abc(c(.4,.3,.2),function(p)exp(-p[1]*(1:3))+rnorm(3,0,p[2]),function(n)cbind(k=runif(n,.01,2),sd=runif(n,.01,.3)),function(z)c(mean(z),diff(range(z))),n_sim=1000)
#' }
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
