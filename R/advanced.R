#' Fit robust nonlinear regression
#'
#' Fits resistant nonlinear regression through `robustbase::nlrob`, retaining the nlrFlow metadata contract.
#' @param formula Nonlinear formula.
#' @param data Data frame.
#' @param start Named starting values.
#' @param method Robust method supported by `nlrob`: `"M"`, `"MM"`, `"tau"`, `"CM"`, or `"mtl"`.
#' @param lower Lower bounds. Bounds are named from `names(start)`; scalar bounds are
#'   replicated to every parameter. The infinite defaults mean "unbounded".
#' @param upper Upper bounds.
#' @param ... Additional arguments to `robustbase::nlrob`.
#' @return An `nlrfit` with engine `robust`.
#' @details `robustbase::nlrob()` requires fully named bounds whenever bounds are
#'   supplied, and its global-search methods (`"MM"`, `"tau"`, `"CM"`, `"mtl"`)
#'   require *finite* bounds. Method `"M"` passes bounds to `stats::nls()`, which
#'   only honours them under `algorithm = "port"`, so that algorithm is selected
#'   automatically when finite bounds are given; unbounded `"M"` fits are run
#'   without bounds at all, which avoids the repeated "bounds ignored" warnings.
#' Complete explicitly selected model rows and finite named starts are required. Intrinsic positive weights are supported only for method M; they are not IRLS resistance weights. Point predictions use the native fit and formula agreement. Native status is not scientific validation. Generic Gaussian likelihood and uncertainty are unavailable.
#' @references
#' Yohai, V. J. (1987). High breakdown-point and high efficiency robust
#' estimates for regression. *Annals of Statistics*, 15, 642--656.
#'
#' Koller, M. and Stahel, W. A. (2011). Sharpening Wald-type inference in
#' robust regression for small samples. *Computational Statistics and
#' Data Analysis*, 55, 2504--2515.
#' @examples
#' # Example 1: M-estimation for Gompertz fruit growth (requires robustbase)
#' library(nlrFlow)
#' okra <- nl_data("okra_growth_means")
#' if (requireNamespace("robustbase", quietly = TRUE)) {
#'   nl_robust(fruit_length ~ Asym * exp(-exp(-k * (day_after_flowering - xmid))),
#'             okra, list(Asym = 18, k = 0.4, xmid = 4))
#' }
#' # Example 2: M-estimation for a Mitscherlich fertilizer response (requires robustbase)
#' library(nlrFlow)
#' fert <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' if (requireNamespace("robustbase", quietly = TRUE)) {
#'   nl_robust(grain_yield_Mg_ha ~ Asym - delta * exp(-k * P2O5_kg_ha), fert,
#'             list(Asym = 8, delta = 5, k = 0.02))
#' }
#' # Example 3: MM-estimation needs finite bounds, soil infiltration (requires robustbase)
#' library(nlrFlow)
#' soil <- subset(nl_data("soil_infiltration"), management == "NoTill")
#' if (requireNamespace("robustbase", quietly = TRUE)) {
#'   nl_robust(cumulative_infiltration_mm ~ Vmax * time_min / (Km + time_min), soil,
#'             list(Vmax = 130, Km = 30), method = "MM",
#'             lower = c(Vmax = 0, Km = 0), upper = c(Vmax = 300, Km = 200))
#' }
#' @export
nl_robust <- function(formula,data,start,method="M",lower=-Inf,upper=Inf,...) {
  .nl_quantile_input(formula,data,start)
  method <- match.arg(method,c("M","MM","tau","CM","mtl"))
  extra <- list(...)
  if(any(names(extra)%in%c("subset","na.action"))) stop("Select complete rows explicitly before fitting.",call.=FALSE)
  if(!is.null(extra$weights)) {
    if(method!="M") stop("Intrinsic weights are supported only for method M in this adapter.",call.=FALSE)
    .nl_positive_weights(extra$weights,nrow(data))
  }
  .nl_require("robustbase","robust nonlinear regression")
  if(length(start)&&is.null(names(start)))
    stop("`start` must be a fully named numeric vector or list so that its elements can be matched to the formula; e.g. start = list(a = 4, k = 0.02).",call.=FALSE)
  # robustbase::nlrob() errors out when bounds are supplied without names, but the
  # defaults here arrive unnamed: name (and replicate) them from the start values.
  bnd <- .nl_prepare_bounds(lower,upper,names(start))
  bounded <- length(bnd$lower)>0L && all(is.finite(bnd$lower)) && all(is.finite(bnd$upper))
  if (!bounded && any(is.finite(c(bnd$lower,bnd$upper)))) stop("Partial finite bounds are not supported by this robust adapter.",call.=FALSE)
  if(!bounded && !identical(method,"M"))
    stop("robustbase::nlrob() method '",method,"' requires finite `lower` and `upper` bounds for its global search; ",
         "the defaults (-Inf, Inf) are not usable. Supply plausible finite ranges, for example lower = c(",
         paste(paste0(names(start),"=",0),collapse=", "),") and matching finite upper bounds.",call.=FALSE)
  args <- .nl_merge_fit_args(list(formula=formula,data=data,method=method),list(...))
  if(bounded){args$lower <- bnd$lower;args$upper <- bnd$upper}
  if(identical(method,"M")){
    # Only method "M" uses `start`; the other methods warn when it is supplied.
    args$start <- start
    # nls() warns once per IRLS iteration that bounds are ignored outside "port".
    if(bounded && is.null(args$algorithm)) args$algorithm <- "port"
    if(bounded && !identical(args$algorithm,"port")) stop("Finite bounds require algorithm='port' for method M.",call.=FALSE)
  }
  .nl_run_recorded(robustbase::nlrob,args,"robust",formula,data,start,metadata=list(lower=bnd$lower,upper=bnd$upper,method=method,specialized_contract=1L,target="resistant regression functional"))
}
#' Fit nonlinear quantile regression
#'
#' Fits nonlinear conditional quantiles through `quantreg::nlrq`, useful when nonlinear effects differ across the response distribution.
#' @param formula Nonlinear formula.
#' @param data Data frame.
#' @param start Named starting values.
#' @param tau Quantile in (0,1).
#' @param ... Additional arguments to `quantreg::nlrq`.
#' @return An `nlrfit` with engine `quantile`.
#' @details Fit one quantile per call. Use complete explicitly selected rows and finite named starts. Only control, trace and method are accepted in additional arguments. Point predictions retain the conditional quantile target; nl_predict attaches descriptive pinball and tie-aware calibration scores when a response is supplied. No Gaussian uncertainty or likelihood substitution.
#' @references
#' Koenker, R. and Bassett, G. (1978). Regression quantiles.
#' *Econometrica*, 46, 33--50.
#'
#' Koenker, R. (2005). *Quantile Regression*. Cambridge University Press.
#' @examples
#' # Example 1: median Gompertz fruit growth (requires quantreg)
#' library(nlrFlow)
#' okra <- nl_data("okra_growth_raw")
#' if (requireNamespace("quantreg", quietly = TRUE)) {
#'   nl_quantile(fruit_length ~ Asym * exp(-exp(-k * (day_after_flowering - xmid))),
#'               okra, list(Asym = 18, k = 0.4, xmid = 4), tau = 0.5)
#' }
#' # Example 2: upper (0.9) quantile of a fertilizer response (requires quantreg)
#' library(nlrFlow)
#' fert <- subset(nl_data("soil_fertility_p"), soil_class == "Clayey")
#' if (requireNamespace("quantreg", quietly = TRUE)) {
#'   nl_quantile(grain_yield_Mg_ha ~ Asym - delta * exp(-k * P2O5_kg_ha), fert,
#'               list(Asym = 9, delta = 5, k = 0.03), tau = 0.9)
#' }
#' # Example 3: lower (0.1) quantile of soil infiltration (requires quantreg)
#' library(nlrFlow)
#' soil <- subset(nl_data("soil_infiltration"), management == "CoverCrop")
#' if (requireNamespace("quantreg", quietly = TRUE)) {
#'   nl_quantile(cumulative_infiltration_mm ~ Vmax * time_min / (Km + time_min), soil,
#'               list(Vmax = 145, Km = 34), tau = 0.1)
#' }
#' @export
nl_quantile <- function(formula,data,start,tau=.5,...) {
  .nl_quantile_tau(tau); .nl_quantile_input(formula,data,start)
  extra <- list(...)
  if(length(extra)&&!all(names(extra)%in%c("control","trace","method"))) stop("nlrq adapter accepts only control, trace and method in ...; no weights or subset.",call.=FALSE)
  .nl_require("quantreg","nonlinear quantile regression")
  args <- .nl_merge_fit_args(list(formula=formula,data=data,start=start,tau=tau),extra)
  .nl_run_recorded(quantreg::nlrq,args,"quantile",formula,data,start,
    metadata=list(tau=tau,specialized_contract=1L,target="conditional response quantile"))
}
#' Fit nonlinear mixed-effects models
#'
#' Fits nonlinear mixed-effects models through `nlme::nlme`, supporting qualitative fixed effects on nonlinear parameters, random effects, nested groups, variance functions, and residual correlation structures.
#' @param model Nonlinear response formula.
#' @param data Data frame. Character columns are converted to factors, as required by
#'   `nlme::nlme` for qualitative fixed effects; the converted names are recorded in
#'   `metadata$character_as_factor`.
#' @param fixed Fixed-effects parameter formula or list. Qualitative effects may be placed on
#'   nonlinear parameters, for example `list(Asym ~ cultivar, k ~ 1, xmid ~ 1)`.
#' @param random Random-effects parameter formula or list.
#' @param groups Optional grouping formula.
#' @param start Initial fixed-effect values.
#' @param correlation Optional `corStruct`.
#' @param weights Optional `varFunc`.
#' @param method ML or REML where supported.
#' @param ... Additional `nlme::nlme` arguments.
#' @return An `nlrfit` with engine `nlme`.
#' @details Native fitting remains general. `coef()` delegates to the native individual coefficients; `vcov(details=TRUE)` reports population fixed effects and random-effect covariance separately. `nl_predict()` requires an explicit mixed target (zero, marginal or conditional). The new mean prediction adapter is restricted to constant fixed parameters and one grouping level. Unlike a formula-only wrapper, character treatment columns are converted to factors before fitting, so qualitative fixed effects are estimable from the shipped data frames.
#' @references
#' Pinheiro JC, Bates DM (2000) Mixed-Effects Models in S and S-PLUS.
#' Springer, New York. doi:10.1007/b98882. Lindstrom MJ, Bates DM (1990)
#' Nonlinear Mixed Effects Models for Repeated Measures Data. Biometrics
#' 46(3):673-687.
#' @examples
#' # Example 1: agronomy, cultivar effects on Asym and k, block random
#' # effect
#' library(nlrFlow)
#' a <- nl_data("agronomy_growth")
#' m1 <- nl_mixed(biomass_Mg_ha ~ Asym/(1+exp(-k*(day-xmid))), a,
#'                fixed=list(Asym ~ cultivar, k ~ cultivar, xmid ~ 1),
#'                random=Asym ~ 1 | block,
#'                start=c(18, 1, 1, .09, .01, .01, 52))
#' nl_table(m1, type="parameters")
#' # Example 2: soil, management-specific infiltration parameters with
#' # block random effects
#' library(nlrFlow)
#' s <- nl_data("soil_infiltration")
#' m2 <- nl_mixed(cumulative_infiltration_mm ~ Vmax*time_min/(Km+time_min), s,
#'                fixed=list(Vmax ~ management, Km ~ management),
#'                random=Vmax ~ 1 | block,
#'                start=c(100, 20, 30, 25, 5, 5))
#' nl_table(m2, type="parameters")
#' # Example 3: physiology, water-regime effects with plant-level random
#' # Amax
#' library(nlrFlow)
#' p <- nl_data("plant_physiology_light")
#' m3 <- nl_mixed(A_umol_CO2_m2_s ~ Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s) - Rd, p,
#'                fixed=list(Amax ~ water_regime, alpha ~ water_regime,
#'                           Rd ~ 1),
#'                random=Amax ~ 1 | plant_id,
#'                start=c(30, -6, -14, .07, -.01, -.02, 1.3))
#' nl_table(m3, type="parameters")
#' @export
nl_mixed <- function(model,data,fixed,random,groups=NULL,start,correlation=NULL,weights=NULL,method="ML",...) {
  .nl_require("nlme","nonlinear mixed-effects models")
  if(!inherits(model,"formula")) stop("`model` must be a formula.",call.=FALSE)
  if(!is.data.frame(data)||!nrow(data)) stop("`data` must be a non-empty data frame.",call.=FALSE)
  if(missing(start)||is.null(start)) stop("`start` must supply initial fixed-effect values.",call.=FALSE)
  # nlme needs factors for qualitative fixed effects; the shipped data frames store
  # treatment/group columns as character, which made contrast construction fail.
  coerced <- names(data)[vapply(data,is.character,logical(1))]
  if(length(coerced)) data[coerced] <- lapply(data[coerced],factor)
  args<-.nl_merge_fit_args(list(model=model,data=data,fixed=fixed,random=random,groups=groups,start=start,correlation=correlation,weights=weights,method=method),list(...))
  if(is.null(args$groups)) args$groups <- NULL
  .nl_run_recorded(nlme::nlme,args,"nlme",model,data,start,metadata=list(fixed=fixed,random=random,groups=groups,method=method,character_as_factor=coerced))
}
#' Fit an SAEM nonlinear mixed-effects model
#'
#' Provides a transparent adapter to `saemix` for difficult nonlinear mixed-effects models. The user supplies the model function and mapping explicitly because SAEM parameterizations are study-specific.
#' @param model_function Function in the form expected by `saemixModel`.
#' @param data Data frame.
#' @param psi0 Initial population parameter matrix.
#' @param id Subject/group identifier column.
#' @param predictor Predictor column names.
#' @param response Response column.
#' @param parameter_names Parameter names.
#' @param covariate_model Optional covariate model matrix.
#' @param transform_par Parameter transformations.
#' @param ... Optional native `control` list; other arguments must use the explicit constructor lists.
#' @param covariates Explicit subject-level covariate column names.
#' @param model_options Named additional arguments for `saemixModel`.
#' @param data_options Named additional arguments for `saemixData`.
#' @details Parameter names are supplied at construction; file output is disabled by default. Explicit prediction targets are restricted to stored, aligned constant-error structural-model predictions. Convergence is not certified.
#' @return A fitted `saemix` object wrapped in `nlrfit`.
#' @references
#' Comets, E., Lavenu, A. and Lavielle, M. (2017). Parameter estimation in
#' nonlinear mixed effect models using saemix. *Journal of Statistical
#' Software*, 80(3), 1--41.
#'
#' Delyon, B., Lavielle, M. and Moulines, E. (1999). Convergence of a
#' stochastic approximation version of the EM algorithm. *Annals of
#' Statistics*, 27, 94--128.
#' @examples
#' # Example 1: repeated growth, log-normal amplitude and rate (dontrun: requires saemix)
#' library(nlrFlow)
#' d <- data.frame(id = rep(1:12, each = 8), x = rep(1:8, 12))
#' d$y <- exp(2 + 0.1 * sin(d$id)) * (1 - exp(-0.4 * d$x)) + 0.05 * cos(seq_len(nrow(d)))
#' fun <- function(psi, id, xidep) psi[id, 1] * (1 - exp(-psi[id, 2] * xidep[, 1]))
#' ctl <- list(seed = 42, save = FALSE, save.graphs = FALSE, displayProgress = FALSE)
#' \dontrun{
#' nl_saemix(fun, d, matrix(c(7, 0.4), 1), "id", "x", "y", c("A", "k"),
#'           transform_par = c(1, 1), control = ctl)
#' }
#' # Example 2: saturation, additive amplitude and positive half-saturation (dontrun: requires saemix)
#' library(nlrFlow)
#' s <- data.frame(id = rep(1:12, each = 8), x = rep(1:8, 12))
#' s$y <- (8 + 0.3 * sin(s$id)) * s$x / (3 + s$x) + 0.05 * cos(seq_len(nrow(s)))
#' fun <- function(psi, id, xidep) psi[id, 1] * xidep[, 1] / (psi[id, 2] + xidep[, 1])
#' ctl <- list(seed = 43, save = FALSE, save.graphs = FALSE, displayProgress = FALSE)
#' \dontrun{
#' nl_saemix(fun, s, matrix(c(8, 3), 1), "id", "x", "y", c("Vmax", "Km"),
#'           transform_par = c(0, 1), control = ctl)
#' }
#' # Example 3: exponential response with diagonal random covariance (dontrun: requires saemix)
#' library(nlrFlow)
#' e <- data.frame(id = rep(1:12, each = 8), x = rep(1:8, 12))
#' e$y <- exp(1 + 0.1 * sin(e$id) + 0.2 * e$x) + 0.05 * cos(seq_len(nrow(e)))
#' fun <- function(psi, id, xidep) exp(psi[id, 1] + psi[id, 2] * xidep[, 1])
#' ctl <- list(seed = 44, save = FALSE, save.graphs = FALSE, displayProgress = FALSE)
#' \dontrun{
#' nl_saemix(fun, e, matrix(c(1, 0.2), 1), "id", "x", "y", c("a", "b"),
#'           control = ctl, model_options = list(covariance.model = diag(2)))
#' }
#' @export
nl_saemix <- function(model_function,data,psi0,id,predictor,response,parameter_names,covariate_model=NULL,transform_par=rep(0,length(parameter_names)),...,covariates=NULL,model_options=list(),data_options=list()) {
  .nl_require("saemix","SAEM nonlinear mixed-effects models")
  if(!is.function(model_function)||!is.data.frame(data)||!nrow(data)||anyDuplicated(names(data))||
     !is.character(parameter_names)||!length(parameter_names)||anyNA(parameter_names)||any(!nzchar(parameter_names))||anyDuplicated(parameter_names)) stop("Invalid SAEM model or parameter names.",call.=FALSE)
  if((!is.null(covariates)&&!is.character(covariates))||!is.character(id)||length(id)!=1L||!is.character(response)||length(response)!=1L||!is.character(predictor)||!length(predictor)||
     anyNA(c(id,response,predictor,covariates))||anyDuplicated(c(id,response,predictor,covariates))||!all(c(id,response,predictor,covariates)%in%names(data))) stop("SAEM requires distinct explicit subject, response, predictor and covariate columns.",call.=FALSE)
  if(is.null(dim(psi0))) psi0 <- matrix(psi0,nrow=1L,dimnames=list(NULL,names(psi0)))
  if(!is.matrix(psi0)||!is.numeric(psi0)||ncol(psi0)!=length(parameter_names)||any(!is.finite(psi0))||
     length(transform_par)!=length(parameter_names)||anyNA(transform_par)||any(!transform_par%in%0:3)) stop("Invalid SAEM starting matrix or parameter transformations.",call.=FALSE)
  if(!is.null(colnames(psi0))&&!identical(colnames(psi0),parameter_names)) stop("SAEM psi0 column names disagree with parameter_names.",call.=FALSE)
  colnames(psi0) <- parameter_names
  if(!is.null(covariate_model)&&(is.null(covariates)||!is.matrix(covariate_model)||!identical(dim(covariate_model),c(length(covariates),length(parameter_names)))||anyNA(covariate_model)||any(!covariate_model%in%c(0,1)))) stop("SAEM covariate model must be a 0/1 matrix matching explicit covariates and parameters.",call.=FALSE)
  if(!is.list(model_options)||!is.list(data_options)) stop("SAEM model_options and data_options must be lists.",call.=FALSE)
  ma <- list(model=model_function,description="nlrFlow SAEM model",psi0=psi0,transform.par=transform_par,covariate.model=covariate_model,name.modpar=parameter_names)
  ma <- .nl_merge_fit_args(ma,model_options)
  if(is.null(ma$covariate.model)) ma$covariate.model <- NULL
  if(!"name.modpar"%in%names(formals(saemix::saemixModel))) ma$name.modpar <- NULL
  da <- .nl_merge_fit_args(list(name.data=data,name.group=id,name.predictors=predictor,name.response=response,name.covariates=covariates),data_options)
  if(is.null(da$name.covariates)) da$name.covariates <- NULL
  extra <- list(...)
  if(length(extra)==1L&&(is.null(names(extra))||identical(names(extra),""))) names(extra) <- "control"
  if(length(extra)&&!identical(names(extra),"control")) stop("SAEM ... accepts only control; use model_options or data_options for constructor arguments.",call.=FALSE)
  ctl <- extra$control %||% list()
  if(!is.list(ctl)||(length(ctl)&&(is.null(names(ctl))||anyNA(names(ctl))||any(!nzchar(names(ctl)))||anyDuplicated(names(ctl))))) stop("SAEM control must be a uniquely named list.",call.=FALSE)
  ctl <- utils::modifyList(list(save=FALSE,save.graphs=FALSE),ctl)
  identity <- .nl_backend_identity("saemix",backend=saemix::saemix)
  run <- .nl_backend_call({sm <- do.call(saemix::saemixModel,ma); sd <- do.call(saemix::saemixData,da); saemix::saemix(sm,sd,control=ctl)},identity)
  out <- .nl_wrap(run$value,"saemix",stats::reformulate(predictor,response),data,psi0,
    metadata=list(parameter_names=parameter_names,id=id,predictor=predictor,response=response,covariates=covariates,saem_contract=TRUE,transform_par=transform_par,control=ctl))
  out$fit_status <- list(state="unknown",evidence="SAEM native return; convergence and stochastic stability not verified",warnings=run$warnings)
  .nl_stamp_fit(.nl_attach_backend(out,identity,run$warnings,list(elapsed_seconds=run$elapsed_seconds)))
}
#' Fit Bayesian nonlinear models
#'
#' Fits nonlinear, multilevel, and distributional Bayesian models through `brms`.
#' Explicit prior declarations are required by default. Native resolved priors
#' and the post-fit prior table are retained; neither establishes joint propriety
#' or scientific adequacy. Define transformations in the formula on their intended
#' coefficient scale; no extra Jacobian is inserted by this wrapper.
#' @param formula A `brmsformula` or formula accepted by `brms::brm`.
#' @param data Data frame.
#' @param prior Explicit `brmsprior` specification, or NULL when `require_prior=FALSE`.
#' @param family Response family.
#' @param backend Stan backend, usually `rstan` (installed with `brms`) or `cmdstanr`, which requires a separate installation and CmdStan toolchain.
#' @param require_prior Require at least one nonempty explicit prior declaration.
#' @param ... Named arguments to `brms::brm`. Prior-only, cached, reused and empty fits are excluded; use brms directly for these.
#' @param scale_priors Optional data.frame of weakly informative priors by
#'   user-supplied scale: columns `parameter`, `scale` (finite, positive) and
#'   optionally `center` (0), `multiplier` (2.5) and `class` (`"nlpar"`).
#'   Generates `normal(center, multiplier*scale)` priors on the native
#'   coefficient scale, merged with `prior`; no scale is invented.
#' @param algorithm Optional estimation algorithm: `"sampling"` (default),
#'   `"pathfinder"` or `"laplace"`. Pathfinder and Laplace are approximations
#'   requiring `backend = "cmdstanr"` and a CmdStan toolchain; absence is a
#'   clear error, never a silent fallback. MCMC diagnostics do not apply.
#' @param pathfinder_init If TRUE with sampling on the cmdstanr backend, pass
#'   native `init = "pathfinder"` so Stan Pathfinder draws one starting value
#'   per chain before NUTS. Requires no user `init` in `...`.
#' @return An `nlrfit` with engine `brms` and prior audit metadata; posterior diagnostics remain unassessed.
#' @references
#' Burkner, P.-C. (2017). brms: An R package for Bayesian multilevel models
#' using Stan. Journal of Statistical Software, 80(1), 1-28.
#'
#' Carpenter, B. et al. (2017). Stan: A probabilistic programming language.
#' Journal of Statistical Software, 76(1), 1-32.
#'
#' Gelman, A., Simpson, D. and Betancourt, M. (2017). The prior can often only
#' be understood in the context of the likelihood. Entropy, 19, 555.
#' doi:10.3390/e19100555
#'
#' Zhang, L. et al. (2022). Pathfinder: Parallel quasi-Newton variational
#' inference. Journal of Machine Learning Research, 23, 1-49.
#' @examples
#' # Example 1: positive asymptote and rate in an okra Gompertz curve (brms/Stan required).
#' library(nlrFlow)
#' d <- nl_data("okra_growth_raw")
#' \dontrun{
#' f <- brms::bf(fruit_length ~ exp(la) * exp(-exp(-exp(lk) * (day_after_flowering - tm))),
#'               la + lk + tm ~ 1, nl = TRUE)
#' p <- c(brms::set_prior("normal(3,1)", nlpar = "la"),
#'        brms::set_prior("normal(-2,1)", nlpar = "lk"),
#'        brms::set_prior("normal(12,5)", nlpar = "tm"),
#'        brms::set_prior("exponential(1)", class = "sigma"))
#' fit1 <- nl_bayes(f, d, p, seed = 101)
#' }
#'
#' # Example 2: positive soil yield response, sandy subset only (brms/Stan required).
#' library(nlrFlow)
#' d2 <- subset(nl_data("soil_fertility_p"), soil_class == "Sandy")
#' \dontrun{
#' f2 <- brms::bf(grain_yield_Mg_ha ~ exp(lbase) + exp(lgain) * (1 - exp(-exp(lrate) * P2O5_kg_ha)),
#'                lbase + lgain + lrate ~ 1, nl = TRUE)
#' p2 <- c(brms::set_prior("normal(0.5,0.7)", nlpar = "lbase"),
#'         brms::set_prior("normal(1,0.7)", nlpar = "lgain"),
#'         brms::set_prior("normal(-4,1)", nlpar = "lrate"),
#'         brms::set_prior("exponential(2)", class = "sigma"))
#' fit2 <- nl_bayes(f2, d2, p2, seed = 102)
#' }
#'
#' # Example 3: positive light response, Student-t errors (brms/Stan required).
#' library(nlrFlow)
#' d3 <- subset(nl_data("plant_physiology_light"), water_regime == "WellWatered")
#' \dontrun{
#' f3 <- brms::bf(A_umol_CO2_m2_s ~ exp(lcap) * PAR_umol_m2_s / (exp(lhalf) + PAR_umol_m2_s) - exp(lrd),
#'                lcap + lhalf + lrd ~ 1, nl = TRUE)
#' p3 <- c(brms::set_prior("normal(3,0.7)", nlpar = "lcap"),
#'         brms::set_prior("normal(5,1)", nlpar = "lhalf"),
#'         brms::set_prior("normal(0,0.7)", nlpar = "lrd"),
#'         brms::set_prior("exponential(1)", class = "sigma"),
#'         brms::set_prior("gamma(2,0.1)", class = "nu"))
#' fit3 <- nl_bayes(f3, d3, p3, family = brms::student(), seed = 103)
#' }
#' @export
nl_bayes <- function(formula,data,prior=NULL,family=stats::gaussian(),backend="rstan",require_prior=TRUE,...,scale_priors=NULL,algorithm=NULL,pathfinder_init=FALSE) {
  .nl_require("brms","Bayesian nonlinear models")
  dots <- list(...)
  pathfinder_init <- .nl_phase_f_flag(pathfinder_init,"pathfinder_init")
  scale_spec <- .nl_scale_priors(scale_priors)
  if(!is.null(scale_spec)) prior <- if(is.null(prior)) scale_spec$priors else c(prior,scale_spec$priors)
  if(!is.null(algorithm)) {
    algorithm <- match.arg(algorithm,c("sampling","pathfinder","laplace"))
    if(!is.null(dots[["algorithm"]])&&!identical(dots[["algorithm"]],algorithm)) stop("Supply algorithm once, either as algorithm or in ....",call.=FALSE)
    dots[["algorithm"]] <- algorithm
  }
  if(is.null(dots[["algorithm"]])) dots[["algorithm"]] <- getOption("brms.algorithm","sampling")
  if(dots[["algorithm"]] %in% c("pathfinder","laplace")) .nl_cmdstanr_gate(dots[["algorithm"]],backend)
  if(pathfinder_init) {
    if(!identical(dots[["algorithm"]],"sampling")) stop("pathfinder_init only applies to algorithm = \"sampling\".",call.=FALSE)
    if(!is.null(dots[["init"]])||!is.null(dots[["inits"]])) stop("pathfinder_init conflicts with a user init in ....",call.=FALSE)
    .nl_cmdstanr_gate("pathfinder",backend)
    dots[["init"]] <- "pathfinder"
  }
  input <- .nl_bayes_prior_input(prior,require_prior,dots)
  identity <- .nl_backend_identity("brms",backend=brms::brm)
  args <- list(formula=formula,data=data,prior=prior,family=family)
  # Use the documented native resolver, including the model-building options that affect priors.
  opts <- dots[intersect(names(dots),c("data2","knots","drop_unused_levels"))]
  pre <- .nl_backend_call(do.call(brms::validate_prior,c(args,list(sample_prior=input$sample_prior),opts)),identity)
  resolved <- .nl_bayes_prior_table(pre$value)
  run <- .nl_backend_call(do.call(brms::brm,c(args,list(backend=backend),dots)),identity)
  actual <- .nl_backend_call(brms::prior_summary(run$value,all=TRUE),identity)
  audit <- list(schema_version=1L,requested=prior,explicit=input$explicit,
                sample_prior=input$sample_prior,preflight=resolved,
                fitted=.nl_bayes_prior_table(actual$value),
                table_identical=identical(resolved$table,as.data.frame(actual$value,stringsAsFactors=FALSE)),
                prior_predictive_status="not assessed",parameter_scale="native coefficient scale; formula transforms are deterministic",
                jacobian_policy="native backend owns density; no wrapper correction")
  warnings <- c(pre$warnings,run$warnings,actual$warnings)
  out <- .nl_wrap(run$value,"brms",formula,data,prior,metadata=list(family=family,backend=backend,prior_audit=audit,algorithm=dots[["algorithm"]],pathfinder_init=pathfinder_init,scale_priors=if(is.null(scale_spec)) NULL else scale_spec$spec,approximation=if(identical(dots[["algorithm"]],"sampling")) "none (MCMC sampling)" else paste0(dots[["algorithm"]]," approximation via cmdstanr; not MCMC, R-hat/ESS do not apply"),loo_fit_options=.nl_loo_fit_options(names(dots))))
  out$fit_status <- list(state="unknown",evidence="Posterior diagnostics not assessed by execution contract",warnings=warnings)
  .nl_stamp_fit(.nl_attach_backend(out,identity,warnings,list(requested_stan_backend=backend,reported_stan_backend=run$value$backend,elapsed_seconds=run$elapsed_seconds,prior_audit_schema=1L)))
}
#' Posterior predictive checks
#'
#' Routes to native brms replicated-observation checks (not expected responses).
#' Use multiple discrepancies and groups; a plot is not a convergence certificate.
#' @param object An `nlrfit` produced by `nl_bayes`.
#' @param ... Arguments to `brms::pp_check`, including type, stat, group and draw_ids.
#' @param seed Optional nonnegative integer seed; restores the caller RNG state.
#' @return A native posterior predictive-check plot object.
#' @references
#' Gelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A. and
#' Rubin, D. B. (2013). *Bayesian Data Analysis*, 3rd ed. CRC Press.
#'
#' Gabry, J., Simpson, D., Vehtari, A., Betancourt, M. and Gelman, A. (2019).
#' Visualization in Bayesian workflow. *Journal of the Royal Statistical
#' Society: Series A*, 182, 389--402.
#' @examples
#' # Example 1: density overlay for Gaussian crop growth (dontrun: requires brms and MCMC)
#' library(nlrFlow)
#' set.seed(301)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 12 / (1 + exp(-0.35 * (x - 8))) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) / (1 + exp(-exp(b) * (x - 8))), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2.5,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(-1,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"))
#' fit <- nl_bayes(f, d, pr, family = gaussian(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 401,
#'                 save_pars = brms::save_pars(all = TRUE))
#' nl_ppcheck(fit, type = "dens_overlay", ndraws = 50, seed = 101)
#' }
#' # Example 2: SD discrepancy for Gaussian soil saturation (dontrun: requires brms and MCMC)
#' library(nlrFlow)
#' set.seed(302)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 9 * x / (4 + x) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) * x / (exp(b) + x), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(1.4,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"))
#' fit <- nl_bayes(f, d, pr, family = gaussian(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 402,
#'                 save_pars = brms::save_pars(all = TRUE))
#' nl_ppcheck(fit, type = "stat", stat = "sd", ndraws = 200, seed = 102)
#' }
#' # Example 3: scatter-average check, Student-t recovery model (dontrun: requires brms and MCMC)
#' library(nlrFlow)
#' set.seed(303)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 7 * (1 - exp(-0.2 * x)) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) * (1 - exp(-exp(b) * x)), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(-1.6,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"),
#'         brms::set_prior("gamma(2,0.1)", class = "nu"))
#' fit <- nl_bayes(f, d, pr, family = brms::student(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 403,
#'                 save_pars = brms::save_pars(all = TRUE))
#' nl_ppcheck(fit, type = "scatter_avg", seed = 103)
#' }
#' @export
nl_ppcheck <- function(object,...,seed=NULL) {
  if(!inherits(object,"nlrfit")||!identical(object$engine,"brms")) stop("nl_ppcheck requires a brms-backed nlrfit",call.=FALSE)
  if(!is.null(seed)&&(!.nl_bayes_scalar(seed,0,TRUE)||seed>.Machine$integer.max)) stop("seed must be a nonnegative integer.",call.=FALSE)
  if(identical(object$metadata$prior_audit$sample_prior,"only")) stop("Prior-only fits are not posterior predictive checks.",call.=FALSE)
  .nl_require("brms")
  .nl_with_seed(seed,brms::pp_check(object$fit,...))
}

#' Diagnose Bayesian nonlinear sampling
#'
#' Uses posterior rank-normalized folded split R-hat, bulk/tail ESS and MCSE
#' of the mean, plus chain-specific NUTS diagnostics. Missing evidence never
#' passes the screen. Legacy relative ESS is retained for descriptive use only.
#' @param object An `nlrfit` produced by `nl_bayes`.
#' @param rhat_threshold Upper R-hat screening threshold.
#' @param ess_threshold Minimum bulk and tail ESS, total across chains.
#' @param ebfmi_threshold Minimum chain E-BFMI screening threshold.
#' @param sensitivity Optional `"priorsense"` power-scaling prior/likelihood
#'   sensitivity (opt-in, Suggests). Needs log-prior/log-likelihood in the
#'   draws, e.g. fits saved with `save_pars = brms::save_pars(all = TRUE)`;
#'   absence of priorsense or of those evaluations is a clear error.
#' @param sensitivity_args Named list forwarded to
#'   `priorsense::powerscale_sensitivity` (e.g. `prior_selection`).
#' @return An `nlr_bayes_diagnostic` list with parameter and chain tables, thresholds,
#' status (pass, warning, fail or incomplete), legacy fields and warnings. Pass
#' means only that the configured screen found no problem; PPC and scientific review remain separate.
#' @references
#' Kallioinen, N. et al. (2024). Detecting and diagnosing prior and likelihood
#' sensitivity with power-scaling. Statistics and Computing, 34, 57.
#' doi:10.1007/s11222-023-10366-5
#'
#' Vehtari, A., Gelman, A., Simpson, D., Carpenter, B. and Burkner, P.-C. (2021).
#' Rank-normalization, folding, and localization: An improved R-hat for
#' assessing convergence of MCMC. Bayesian Analysis, 16, 667-718.
#' @examples
#' # Example 1: crop growth, default thresholds (brms/Stan required; synthetic data).
#' library(nlrFlow)
#' set.seed(301)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 12 / (1 + exp(-0.35 * (x - 8))) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) / (1 + exp(-exp(b) * (x - 8))), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2.5,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(-1,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"))
#' fit <- nl_bayes(f, d, pr, family = gaussian(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 401,
#'                 save_pars = brms::save_pars(all = TRUE))
#' nl_bayes_diagnose(fit)
#' }
#'
#' # Example 2: soil saturation, stricter ESS threshold (brms/Stan required; synthetic data).
#' library(nlrFlow)
#' set.seed(302)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 9 * x / (4 + x) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) * x / (exp(b) + x), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(1.4,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"))
#' fit <- nl_bayes(f, d, pr, family = gaussian(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 402,
#'                 save_pars = brms::save_pars(all = TRUE))
#' nl_bayes_diagnose(fit, ess_threshold = 800)
#' }
#'
#' # Example 3: physiological recovery, Student-t errors (brms/Stan required; synthetic data).
#' library(nlrFlow)
#' set.seed(303)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 7 * (1 - exp(-0.2 * x)) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) * (1 - exp(-exp(b) * x)), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(-1.6,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"),
#'         brms::set_prior("gamma(2,0.1)", class = "nu"))
#' fit <- nl_bayes(f, d, pr, family = brms::student(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 403,
#'                 save_pars = brms::save_pars(all = TRUE))
#' nl_bayes_diagnose(fit, rhat_threshold = 1.01)
#' }
#' @export
nl_bayes_diagnose <- function(object,rhat_threshold=1.01,ess_threshold=400,ebfmi_threshold=0.3,sensitivity=c("none","priorsense"),sensitivity_args=list()) {
  sensitivity <- match.arg(sensitivity)
  if(!inherits(object,"nlrfit")||!identical(object$engine,"brms")) stop("nl_bayes_diagnose requires a brms-backed nlrfit.",call.=FALSE)
  if(!.nl_bayes_scalar(rhat_threshold,1)||!.nl_bayes_scalar(ess_threshold,1)||!.nl_bayes_scalar(ebfmi_threshold,0)||ebfmi_threshold==0) stop("Invalid diagnostic thresholds.",call.=FALSE)
  .nl_require("brms","Bayesian sampling diagnostics")
  .nl_require("posterior","Rank-normalized MCMC diagnostics")
  fit <- object$fit
  algorithm <- .nl_bayes_algorithm(fit,object$metadata)
  if(algorithm!="sampling"||identical(object$metadata$prior_audit$sample_prior,"only")) stop("MCMC diagnostics require an identified posterior sampling fit; approximation and unknown algorithms are unsupported.",call.=FALSE)
  draws <- posterior::as_draws_array(fit)
  nc <- posterior::nchains(draws); ni <- posterior::niterations(draws)
  if(nc<1L||ni<1L) stop("No retained posterior draws.",call.=FALSE)
  p <- as.data.frame(posterior::summarise_draws(draws, rhat=posterior::rhat,ess_bulk=posterior::ess_bulk,ess_tail=posterior::ess_tail,mcse_mean=posterior::mcse_mean))
  np <- tryCatch(brms::nuts_params(fit),error=function(e) NULL)
  ctl <- tryCatch(brms::control_params(fit),error=function(e) NULL)
  limit <- if(is.list(ctl)&&.nl_bayes_scalar(ctl$max_treedepth,1,TRUE)) ctl$max_treedepth else NA_real_
  chain_ids <- dimnames(draws)[[2L]]
  if(is.null(chain_ids)||length(chain_ids)!=nc) stop("Retained chain identity unavailable.",call.=FALSE)
  chain <- .nl_bayes_sampler(np,chain_ids,ni,limit)
  screen <- .nl_bayes_screen(p,chain,nc,rhat_threshold,ess_threshold,ebfmi_threshold)
  rh <- stats::setNames(p$rhat,p$variable)
  ne <- tryCatch(brms::neff_ratio(fit),error=function(e) numeric())
  structure(c(list(max_rhat=.nl_bayes_extreme(rh,max),min_neff_ratio=.nl_bayes_extreme(ne,min),
    divergences=.nl_bayes_extreme(chain$divergences,sum),max_treedepth_observed=.nl_bayes_extreme(chain$max_treedepth,max),
    rhat=rh,neff_ratio=ne,nuts_params=np,parameters=p,chains=chain,nchains=nc,iterations=ni,
    thresholds=list(rhat=rhat_threshold,ess=ess_threshold,ebfmi=ebfmi_threshold,max_treedepth=limit),
    algorithm=algorithm,backend_versions=c(brms=as.character(utils::packageVersion("brms")),posterior=as.character(utils::packageVersion("posterior"))),
    ppc_status="not assessed",sensitivity=if(identical(sensitivity,"priorsense")) .nl_priorsense(fit,sensitivity_args) else NULL,interpretation="screen only; no certification of posterior or scientific validity"),screen),class="nlr_bayes_diagnostic")
}

#' Compare Bayesian nonlinear models with PSIS-LOO
#'
#' Compare continuous univariate Gaussian/Student identity-link posterior fits
#' on identical, explicitly independent rows. Native data, Stan response and
#' reversed-data likelihood replay are checked. Ranking and weights are withheld
#' when Pareto-k or sampling evidence is failed or incomplete.
#' @param fits List of brms-backed nlrfit objects refitted using 08C or later.
#' @param method Predictive weighting method: `stacking` or `pseudobma` (Bayesian bootstrap).
#' @param moment_match Request native brms moment matching; usually needs save_pars(all=TRUE).
#' @param reloo Request native exact refits for problematic observations.
#' @param ... Named native LOO controls: cores and save_psis only.
#' @param independent_rows Explicit confirmation that each row is an independent predictive unit; named only.
#' @param seed Optional seed for predictive weighting, restoring caller RNG; named only.
#' @param kfold Optional integer K >= 2: also run native residual K-fold
#'   (`brms::kfold`) per model, the declared route when PSIS-LOO Pareto-k is
#'   unreliable. Opt-in because it refits; named only.
#' @return An `nlr_bayes_comparison` list with native LOO objects, estimates,
#' pointwise diagnostics, sampling evidence, comparison and weights (NULL if screened out).
#' @details Row-wise LOO is not leave-group-out or leave-future-out. No automatic assertion of independence, response units, model adequacy, or native repair success is made.
#' @references
#' Vehtari, A., Gelman, A. and Gabry, J. (2017). Practical Bayesian model
#' evaluation using leave-one-out cross-validation and WAIC. Statistics and
#' Computing, 27, 1413-1432. doi:10.1007/s11222-016-9696-4
#'
#' Yao, Y., Vehtari, A., Simpson, D. and Gelman, A. (2018). Using stacking to
#' average Bayesian predictive distributions. Bayesian Analysis, 13, 917-1003.
#' @examples
#' # Example 1: crop growth, stacking weights (brms/Stan required; synthetic data).
#' library(nlrFlow)
#' set.seed(301)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 12 / (1 + exp(-0.35 * (x - 8))) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) / (1 + exp(-exp(b) * (x - 8))), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2.5,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(-1,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"))
#' fit <- nl_bayes(f, d, pr, family = gaussian(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 401,
#'                 save_pars = brms::save_pars(all = TRUE))
#' f_alt <- brms::bf(y ~ exp(a) / (1 + exp(-exp(b) * (x - 8))) + c0, a + b + c0 ~ 1, nl = TRUE)
#' pr_alt <- c(pr, brms::set_prior("normal(0,0.5)", nlpar = "c0"))
#' fit_alt <- nl_bayes(f_alt, d, pr_alt, family = gaussian(), backend = "rstan",
#'                     chains = 4, iter = 2000, cores = 1, seed = 501,
#'                     save_pars = brms::save_pars(all = TRUE))
#' nl_bayes_compare(list(base = fit, offset = fit_alt), independent_rows = TRUE)
#' }
#'
#' # Example 2: soil saturation, pseudo-BMA weights (brms/Stan required; synthetic data).
#' library(nlrFlow)
#' set.seed(302)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 9 * x / (4 + x) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) * x / (exp(b) + x), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(1.4,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"))
#' fit <- nl_bayes(f, d, pr, family = gaussian(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 402,
#'                 save_pars = brms::save_pars(all = TRUE))
#' f_alt <- brms::bf(y ~ exp(a) * x / (exp(b) + x) + c0, a + b + c0 ~ 1, nl = TRUE)
#' pr_alt <- c(pr, brms::set_prior("normal(0,0.5)", nlpar = "c0"))
#' fit_alt <- nl_bayes(f_alt, d, pr_alt, family = gaussian(), backend = "rstan",
#'                     chains = 4, iter = 2000, cores = 1, seed = 502,
#'                     save_pars = brms::save_pars(all = TRUE))
#' nl_bayes_compare(list(base = fit, offset = fit_alt), method = "pseudobma",
#'                  independent_rows = TRUE, seed = 42)
#' }
#'
#' # Example 3: physiological recovery, Student-t, moment matching (brms/Stan required).
#' library(nlrFlow)
#' set.seed(303)
#' x <- rep(seq(1, 20, length.out = 20), each = 3)
#' d <- data.frame(x = x, y = 7 * (1 - exp(-0.2 * x)) + rnorm(length(x), 0, 0.25))
#' \dontrun{
#' f <- brms::bf(y ~ exp(a) * (1 - exp(-exp(b) * x)), a + b ~ 1, nl = TRUE)
#' pr <- c(brms::set_prior("normal(2,0.5)", nlpar = "a"),
#'         brms::set_prior("normal(-1.6,0.6)", nlpar = "b"),
#'         brms::set_prior("exponential(1)", class = "sigma"),
#'         brms::set_prior("gamma(2,0.1)", class = "nu"))
#' fit <- nl_bayes(f, d, pr, family = brms::student(), backend = "rstan",
#'                 chains = 4, iter = 2000, cores = 1, seed = 403,
#'                 save_pars = brms::save_pars(all = TRUE))
#' f_alt <- brms::bf(y ~ exp(a) * (1 - exp(-exp(b) * x)) + c0, a + b + c0 ~ 1, nl = TRUE)
#' pr_alt <- c(pr, brms::set_prior("normal(0,0.5)", nlpar = "c0"))
#' fit_alt <- nl_bayes(f_alt, d, pr_alt, family = brms::student(), backend = "rstan",
#'                     chains = 4, iter = 2000, cores = 1, seed = 503,
#'                     save_pars = brms::save_pars(all = TRUE))
#' nl_bayes_compare(list(base = fit, offset = fit_alt), moment_match = TRUE,
#'                  independent_rows = TRUE)
#' }
#' @export
nl_bayes_compare <- function(fits,method=c("stacking","pseudobma"),moment_match=FALSE,reloo=FALSE,...,independent_rows=FALSE,seed=NULL,kfold=NULL) {
  method <- match.arg(method)
  if(!is.list(fits)||length(fits)<2L) stop("fits must contain at least two Bayesian models.",call.=FALSE)
  if(is.null(names(fits))) names(fits) <- paste0("model",seq_along(fits))
  if(anyNA(names(fits))||any(!nzchar(names(fits)))||anyDuplicated(names(fits))) stop("Use unique nonempty model names.",call.=FALSE)
  if(!.nl_loo_flag(independent_rows)||!isTRUE(independent_rows)) stop("native brms likelihood-row identity requires explicit independent_rows=TRUE; use grouped or temporal validation otherwise.",call.=FALSE)
  if(!.nl_loo_flag(moment_match)||!.nl_loo_flag(reloo)) stop("Repair flags must be scalar logicals.",call.=FALSE)
  if(!is.null(seed)&&(!.nl_bayes_scalar(seed,0,TRUE)||seed>.Machine$integer.max)) stop("Invalid seed.",call.=FALSE)
  dots <- list(...)
  if(length(dots)&&(is.null(names(dots))||anyNA(names(dots))||anyDuplicated(names(dots))||!all(names(dots)%in%c("cores","save_psis")))) stop("Only cores and save_psis may be forwarded to LOO.",call.=FALSE)
  if(!is.null(dots$cores)&&!.nl_bayes_scalar(dots$cores,1,TRUE)) stop("Invalid cores.",call.=FALSE)
  if(!is.null(dots$save_psis)&&!.nl_loo_flag(dots$save_psis)) stop("Invalid save_psis.",call.=FALSE)
  if(!all(vapply(fits,function(z) inherits(z,"nlrfit")&&identical(z$engine,"brms"),logical(1)))) stop("All models must be brms-backed nlrfit objects.",call.=FALSE)
  .nl_require("brms"); .nl_require("loo"); .nl_require("posterior")
  for(z in fits[-1L]) .nl_loo_same_rows(fits[[1L]],z)
  audits <- lapply(fits,.nl_loo_preflight)
  if(!all(vapply(audits,function(a) identical(a$response,audits[[1L]]$response)&&identical(a$rows,audits[[1L]]$rows),logical(1)))) stop("Models must predict the same ordered response.",call.=FALSE)
  sampling <- lapply(fits,nl_bayes_diagnose)
  initial <- final <- diagnostics <- initial_diagnostics <- stats::setNames(vector("list",length(fits)),names(fits))
  repair_errors <- stats::setNames(rep(NA_character_,length(fits)),names(fits))
  native_warnings <- stats::setNames(vector("list",length(fits)),names(fits))
  for(i in seq_along(fits)) {
    a <- audits[[i]]; threshold <- .nl_loo_threshold(a$draws)
    args <- c(list(x=fits[[i]]$fit,compare=FALSE,k_threshold=threshold),dots)
    run <- function(a) withCallingHandlers(do.call(loo::loo,a),warning=function(w) native_warnings[[i]] <<- c(native_warnings[[i]],conditionMessage(w)))
    initial[[i]] <- run(args)
    initial_diagnostics[[i]] <- .nl_loo_result(initial[[i]],a$rows,threshold)
    final[[i]] <- initial[[i]]
    if(moment_match||reloo) {
      repaired <- tryCatch(run(c(args,list(moment_match=moment_match,reloo=reloo))),error=identity)
      if(inherits(repaired,"error")) repair_errors[i] <- conditionMessage(repaired) else final[[i]] <- repaired
    }
    diagnostics[[i]] <- .nl_loo_result(final[[i]],a$rows,threshold)
  }
  ok <- all(is.na(repair_errors)) && all(vapply(diagnostics,function(x) identical(x$status,"pass"),logical(1))) && all(vapply(sampling,function(x) x$status %in% c("pass","warning"),logical(1)))
  comparison <- weights <- NULL
  if(ok) {
    comparison <- loo::loo_compare(final)
    weights <- .nl_with_seed(seed,loo::loo_model_weights(final,method=method))
    if(!is.numeric(weights)||length(weights)!=length(fits)||any(!is.finite(weights)|weights<0)||abs(sum(weights)-1)>1e-6) stop("Invalid native predictive weights.",call.=FALSE)
  }
  structure(list(status=if(ok) "screen_pass" else "withheld",comparison=comparison,weights=weights,method=method,
    loo=final,initial_loo=initial,diagnostics=diagnostics,initial_diagnostics=initial_diagnostics,sampling=sampling,audit=audits,
    repair=list(moment_match=moment_match,reloo=reloo,errors=repair_errors),kfold=if(is.null(kfold)) NULL else .nl_bayes_kfold(fits,kfold,seed),native_warnings=native_warnings,
    backend_versions=c(brms=as.character(utils::packageVersion("brms")),loo=as.character(utils::packageVersion("loo"))),seed=seed,target="one independent observed response at its covariates",
    note="Predictive weights are not posterior model probabilities; sampling and Pareto screens do not establish scientific adequacy."),class="nlr_bayes_comparison")
}
