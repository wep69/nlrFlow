# Phase D: optimal design, stochastic dynamics, GP discrepancy and surrogates --

.nl_prediction_gradient <- function(formula, data_row, parameters, rel_step=sqrt(.Machine$double.eps)) {
  b<-unlist(parameters);g<-numeric(length(b));names(g)<-names(b)
  for(j in seq_along(b)){h<-rel_step*max(abs(b[j]),1);bp<-bm<-b;bp[j]<-bp[j]+h;bm[j]<-bm[j]-h;g[j]<-(as.numeric(.nl_rhs_eval(formula,data_row,bp))[1]-as.numeric(.nl_rhs_eval(formula,data_row,bm))[1])/(2*h)}
  g
}
.nl_design_score <- function(M,criterion,c_vector=NULL,ridge=1e-10) {
  M<-(M+t(M))/2+diag(ridge,nrow(M));ev<-eigen(M,symmetric=TRUE,only.values=TRUE)$values
  if(criterion=="D") return(sum(log(pmax(ev,ridge))))
  if(criterion=="A") { iv<-tryCatch(solve(M),error=function(e)NULL); if(is.null(iv)) return(-Inf); return(-sum(diag(iv))) }
  if(criterion=="E") return(min(ev))
  if(criterion=="c") {if(is.null(c_vector))stop("c_vector is required for c-optimality.",call.=FALSE);iv<-tryCatch(solve(M),error=function(e)NULL);if(is.null(iv))return(-Inf);return(-as.numeric(t(c_vector)%*%iv%*%c_vector))}
  stop("Unknown criterion.",call.=FALSE)
}

#' Locally optimal nonlinear experimental design
#'
#' Selects candidate predictor values greedily using the Fisher information of
#' the nonlinear mean at nominal parameter values. D-, A-, E- and c-optimal
#' criteria are available. This is a local design and should be repeated across
#' plausible parameter scenarios when prior uncertainty is substantial.
#'
#' The greedy scoring rule uses a ridge; the unregularized rank is computed from the sensitivity rows before forming the information matrix. This does not establish global optimality.
#'
#' @param formula Nonlinear response formula.
#' @param data_template One-row data frame containing non-predictor covariates.
#' @param parameters Named nominal nonlinear parameter vector.
#' @param predictor Predictor column to vary.
#' @param candidates Numeric candidate predictor values.
#' @param n_points Number of distinct points selected.
#' @param criterion `D`, `A`, `E`, or `c`.
#' @param sigma Residual SD used to scale information.
#' @param c_vector Contrast vector for c-optimality.
#' @param existing Optional existing predictor values whose information is included.
#' @return An `nlr_design` object with selected points and information trajectory.
#' @references
#' Fedorov VV (1972) Theory of Optimal Experiments. Academic Press, New York.
#' Atkinson AC, Donev AN, Tobias RD (2007) Optimum Experimental Designs, with
#' SAS. Oxford University Press.
#' @examples
#' # Example 1: D-optimal sampling days for a Gompertz-type okra curve
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' nl_design(fruit_length ~ Asym*exp(-exp(-k*(day_after_flowering-xmid))),
#'           o[1, , drop=FALSE], c(Asym=18, k=.4, xmid=4),
#'           "day_after_flowering", 1:25, 6)
#' # Example 2: fertilizer doses for a Mitscherlich response (loamy soil)
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy")
#' nl_design(grain_yield_Mg_ha ~ Asym - delta*exp(-k*P2O5_kg_ha),
#'           f[1, , drop=FALSE], c(Asym=8, delta=5, k=.02),
#'           "P2O5_kg_ha", seq(0, 300, 10), 7)
#' # Example 3: PAR levels for a rectangular-hyperbola light response
#' library(nlrFlow)
#' p <- subset(nl_data("plant_physiology_light"), water_regime=="WellWatered")
#' nl_design(A_umol_CO2_m2_s ~ Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s) - Rd,
#'           p[1, , drop=FALSE], c(Amax=30, alpha=.06, Rd=1),
#'           "PAR_umol_m2_s", seq(0, 2000, 100), 7)
#' @export
nl_design <- function(formula,data_template,parameters,predictor,candidates,n_points,
                      criterion=c("D","A","E","c"),sigma=1,c_vector=NULL,existing=NULL) {
  criterion<-match.arg(criterion);b<-unlist(parameters);.nl_finite_vector(b,"parameters",named=TRUE);.nl_finite_vector(candidates,"candidates");.nl_count(n_points,"n_points");if(!is.null(existing)) .nl_finite_vector(existing,"existing");if(!is.numeric(sigma)||length(sigma)!=1L||!is.finite(sigma)||sigma<=0)stop("sigma must be positive and finite.",call.=FALSE);if(!is.data.frame(data_template)||nrow(data_template)!=1L)stop("data_template must have one row.",call.=FALSE);if(criterion=="c"){.nl_finite_vector(c_vector,"c_vector");if(length(c_vector)!=length(b))stop("c_vector must match parameters.",call.=FALSE);if(!is.null(names(c_vector))){if(anyDuplicated(names(c_vector))||!setequal(names(c_vector),names(b)))stop("c_vector names must match parameters.",call.=FALSE);c_vector<-c_vector[names(b)]}};if(!predictor%in%names(data_template))stop("predictor must be present in data_template.",call.=FALSE);cand<-sort(unique(as.numeric(candidates)));if(n_points<1||n_points>length(cand))stop("n_points must be between 1 and the number of unique candidates.",call.=FALSE);p<-length(b);M<-matrix(0,p,p);rownames(M)<-colnames(M)<-names(b)
  info_at<-function(x){d<-data_template[rep(1,1),,drop=FALSE];d[[predictor]]<-x;g<-as.numeric(.nl_local_jacobian(formula,d,b,sqrt(.Machine$double.eps)));tcrossprod(g)/sigma^2}
  if(!is.null(existing))for(x in existing)M<-M+info_at(x)
  remaining<-cand;sel<-numeric(0);traj<-data.frame(step=integer(),point=numeric(),score=numeric())
  for(k in seq_len(n_points)){scores<-vapply(remaining,function(x).nl_design_score(M+info_at(x),criterion,c_vector),numeric(1));j<-which.max(scores);x<-remaining[j];M<-M+info_at(x);sel<-c(sel,x);traj<-rbind(traj,data.frame(step=k,point=x,score=scores[j]));remaining<-remaining[-j]}
  all_points <- c(existing,sel)
  design_rows <- data_template[rep(1L,length(all_points)),,drop=FALSE]; design_rows[[predictor]] <- all_points
  J <- .nl_local_jacobian(formula,design_rows,b,sqrt(.Machine$double.eps))/sigma
  geometry <- .nl_jacobian_geometry(J)
  rank <- geometry$rank
  if(rank<p) warning("Selected design has rank-deficient unregularized information.",call.=FALSE)
  structure(list(selected=sel,information=M,trajectory=traj,criterion=criterion,parameters=b,predictor=predictor,candidates=cand,existing=existing,sigma=sigma,information_rank=rank,full_rank=rank==p,design_geometry=geometry,score_ridge=1e-10,scope="greedy local iid design; ridge used for scoring, not evidence of identifiability"),class="nlr_design")
}

#' Select the next informative nonlinear measurement
#'
#' Chooses one new predictor value by adding candidate Fisher information to an
#' existing local design. It is intended for sequential sampling after an
#' interim fit has updated the nominal parameters.
#'
#' @param formula Nonlinear response formula.
#' @param data_template One-row covariate template.
#' @param parameters Current named parameter estimates.
#' @param predictor Predictor column.
#' @param candidates Candidate new predictor values.
#' @param existing Existing predictor values.
#' @param criterion Optimality criterion.
#' @param sigma Residual SD.
#' @param c_vector Contrast for c-optimality.
#' @return The one-point `nlr_design` result.
#' @references
#' Atkinson, A. C., Donev, A. N. and Tobias, R. D. (2007). *Optimum
#' Experimental Designs, with SAS*. Oxford University Press.
#'
#' Pronzato, L. and Pazman, A. (2013). *Design of Experiments in
#' Nonlinear Models*. Springer.
#' @examples
#' # Example 1: next sampling day for Gompertz fruit growth (D-optimality)
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' nl_next_measurement(fruit_length ~ Asym * exp(-exp(-k * (day_after_flowering - xmid))),
#'                     o[1, , drop = FALSE], c(Asym = 18, k = 0.4, xmid = 4),
#'                     "day_after_flowering", 1:25, o$day_after_flowering)
#' # Example 2: next phosphorus dose for a Mitscherlich response
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' nl_next_measurement(grain_yield_Mg_ha ~ Asym - delta * exp(-k * P2O5_kg_ha),
#'                     f[1, , drop = FALSE], c(Asym = 8, delta = 5, k = 0.02),
#'                     "P2O5_kg_ha", seq(0, 300, 10), f$P2O5_kg_ha)
#' # Example 3: next light level for a photosynthesis curve
#' library(nlrFlow)
#' p <- subset(nl_data("plant_physiology_light"), water_regime == "WellWatered")
#' nl_next_measurement(A_umol_CO2_m2_s ~ Amax * alpha * PAR_umol_m2_s /
#'                       (Amax + alpha * PAR_umol_m2_s) - Rd,
#'                     p[1, , drop = FALSE], c(Amax = 30, alpha = 0.06, Rd = 1),
#'                     "PAR_umol_m2_s", seq(0, 2000, 100), p$PAR_umol_m2_s)
#' @export
nl_next_measurement <- function(formula,data_template,parameters,predictor,candidates,existing,
                                criterion=c("D","A","E","c"),sigma=1,c_vector=NULL) {
  nl_design(formula,data_template,parameters,predictor,candidates,n_points=1,
            criterion=match.arg(criterion),sigma=sigma,c_vector=c_vector,existing=existing)
}

#' Fit a continuous-time stochastic state-space model through ctsmTMB
#'
#' Retains native state and observation outputs without interchanging prior,
#' posterior and smoothed estimates. A returned object is not proof of convergence.
#' @param model A configured ctsmTMB R6 model, or a function that configures and returns one.
#' @param data Numeric data frame with strictly increasing finite t; NA observations are forwarded unchanged. Input-specific missingness is checked by the backend.
#' @param method Filtering/estimation method passed unchanged to model$estimate.
#' @param ... Additional arguments to model$estimate.
#' @return An nlr_state_space object with native fit, time grid, missingness and backend evidence.
#' @references
#' Kristensen, K., Nielsen, A., Berg, C. W., Skaug, H. and Bell, B. M.
#' (2016). TMB: Automatic differentiation and Laplace approximation.
#' \emph{Journal of Statistical Software}, 70(5), 1--21.
#' \doi{10.18637/jss.v070.i05}
#'
#' Vetter, P., Moller, J., Thygesen, U., Bacher, P. and Madsen, H. (2026).
#' ctsmTMB: Continuous Time Stochastic Modelling using TMB. R package.
#' \doi{10.32614/CRAN.package.ctsmTMB}
#'
#' Jazwinski, A. H. (1970). \emph{Stochastic Processes and Filtering
#' Theory}. Academic Press.
#' @examples
#' # Example 1: regular grid; data setup runs, ctsmTMB fit is declared
#' library(nlrFlow)
#' builder <- function(m) {
#'   m$addSystem(dx ~ theta * (mu - x) * dt + sigma_x * dw)
#'   m$addObs(y ~ x); m$setVariance(y ~ sigma_y^2)
#'   m$setParameter(theta = c(initial = 1, lower = .01, upper = 10), mu = 1,
#'                  sigma_x = c(initial = .2, lower = .001, upper = 2),
#'                  sigma_y = .1)
#'   m$setInitialState(list(mean = 1, cov = .04)); m
#' }
#' make_data <- function(t, seed, sx = .2, sy = .1) {
#'   set.seed(seed)
#'   x <- numeric(length(t)); x[1] <- rnorm(1, 1, .2)
#'   for (i in 2:length(t)) {
#'     a <- exp(-(t[i] - t[i - 1]))
#'     x[i] <- 1 + a * (x[i - 1] - 1) +
#'       rnorm(1, 0, sx * sqrt((1 - a^2)/2))
#'   }
#'   data.frame(t = t, y = x + rnorm(length(t), 0, sy))
#' }
#' regular <- make_data(seq(0, 12, by = .2), seed = 71)
#' head(regular)
#' \dontrun{
#' fit1 <- nl_state_space(builder, regular)
#' }
#' # Example 2: irregular sampling times, same Ornstein-Uhlenbeck system
#' library(nlrFlow)
#' builder <- function(m) {
#'   m$addSystem(dx ~ theta * (mu - x) * dt + sigma_x * dw)
#'   m$addObs(y ~ x); m$setVariance(y ~ sigma_y^2)
#'   m$setParameter(theta = c(initial = 1, lower = .01, upper = 10), mu = 1,
#'                  sigma_x = c(initial = .2, lower = .001, upper = 2),
#'                  sigma_y = .1)
#'   m$setInitialState(list(mean = 1, cov = .04)); m
#' }
#' make_data <- function(t, seed, sx = .2, sy = .1) {
#'   set.seed(seed)
#'   x <- numeric(length(t)); x[1] <- rnorm(1, 1, .2)
#'   for (i in 2:length(t)) {
#'     a <- exp(-(t[i] - t[i - 1]))
#'     x[i] <- 1 + a * (x[i - 1] - 1) +
#'       rnorm(1, 0, sx * sqrt((1 - a^2)/2))
#'   }
#'   data.frame(t = t, y = x + rnorm(length(t), 0, sy))
#' }
#' set.seed(72)
#' irregular <- make_data(c(0, cumsum(runif(60, .1, .4))), seed = 72)
#' head(irregular)
#' \dontrun{
#' fit2 <- nl_state_space(builder, irregular)
#' }
#' # Example 3: missing observations forwarded unchanged as NA
#' library(nlrFlow)
#' builder <- function(m) {
#'   m$addSystem(dx ~ theta * (mu - x) * dt + sigma_x * dw)
#'   m$addObs(y ~ x); m$setVariance(y ~ sigma_y^2)
#'   m$setParameter(theta = c(initial = 1, lower = .01, upper = 10), mu = 1,
#'                  sigma_x = c(initial = .2, lower = .001, upper = 2),
#'                  sigma_y = .1)
#'   m$setInitialState(list(mean = 1, cov = .04)); m
#' }
#' make_data <- function(t, seed, sx = .2, sy = .1) {
#'   set.seed(seed)
#'   x <- numeric(length(t)); x[1] <- rnorm(1, 1, .2)
#'   for (i in 2:length(t)) {
#'     a <- exp(-(t[i] - t[i - 1]))
#'     x[i] <- 1 + a * (x[i - 1] - 1) +
#'       rnorm(1, 0, sx * sqrt((1 - a^2)/2))
#'   }
#'   data.frame(t = t, y = x + rnorm(length(t), 0, sy))
#' }
#' gaps <- make_data(seq(0, 18, by = .3), seed = 73)
#' gaps$y[seq(8, 55, 7)] <- NA
#' sum(is.na(gaps$y))
#' \dontrun{
#' fit3 <- nl_state_space(builder, gaps)
#' }
#' @export
nl_state_space <- function(model,data,method="ekf",...) {
  .nl_ss_data(data)
  if(!is.character(method)||length(method)!=1L||is.na(method)||!nzchar(method)) stop("method must be one nonempty string.",call.=FALSE)
  .nl_require("ctsmTMB","continuous-time stochastic state-space models")
  m <- model
  if(is.function(model)) {
    ns <- asNamespace("ctsmTMB")
    ctor <- if(exists("newModel",envir=ns,inherits=FALSE)) get("newModel",envir=ns,inherits=FALSE) else NULL
    m <- if(is.function(ctor)) ctor() else get("ctsmTMB",envir=ns,inherits=FALSE)$new()
    m <- model(m)
  }
  if(!inherits(m,"ctsmTMB")||!is.function(m$estimate)) stop("model must be a configured ctsmTMB object or builder returning one.",call.=FALSE)
  identity <- .nl_backend_identity("ctsmTMB",method=method,backend=m$estimate)
  run <- .nl_backend_call(m$estimate(data,method=method,...),identity)
  f <- run$value; if(is.null(f)) stop("ctsmTMB returned no fit.",call.=FALSE)
  status <- .nl_ss_status(f)
  if(status$state!="converged") warning("State-space native convergence not established: ",status$state,call.=FALSE)
  structure(list(fit=f,model=m,data=data,method=method,call=match.call(),
    time=data$t,missing_by_column=colSums(is.na(data)),fit_status=status,
    state_scope="Native state outputs; prior, posterior and smoothed are distinct; no generic prediction intervals.",
    backend_record=.nl_backend_record(identity,convergence=status$state,evidence=status$evidence,
      warnings=run$warnings,details=list(elapsed_seconds=run$elapsed_seconds,native_code=status$code))),class="nlr_state_space")
}

#' Decompose process and observation uncertainty in a state-space fit
#'
#' Classifies explicitly named native noise parameters, without converting
#' diffusion coefficients into measurement variances or claiming variance shares.
#' Correlation is a practical confounding screen, not identifiability proof.
#' @param object An nlr_state_space object.
#' @param process_parameters Optional unique process-noise parameter names.
#' @param observation_parameters Optional unique observation-noise parameter names, disjoint from process names.
#' @param fixed_parameters Optional named numeric vector of known fixed values omitted by the backend; user-declared, not independently verified.
#' @return An nlr_error_decomposition object with parameter table, native covariance if usable, native states and innovations, and limitations.
#' @references
#' Durbin J, Koopman SJ (2012) Time Series Analysis by State Space Methods,
#' 2nd ed. Oxford University Press. Harvey AC (1989) Forecasting, Structural
#' Time Series Models and the Kalman Filter. Cambridge University Press.
#' Kristensen K, Nielsen A, Berg CW, Skaug H, Bell BM (2016) TMB: Automatic
#' Differentiation and Laplace Approximation. Journal of Statistical Software
#' 70(5):1-21. doi:10.18637/jss.v070.i05.
#' @examples
#' # Synthetic adapter fixtures (not fitted models).
#' # Example 1: process and observation SDs both estimated by the backend
#' library(nlrFlow)
#' f <- structure(list(fit=list(par.fixed=c(sx=.2, sy=.1), nll=2,
#'                 convergence=0)), class="nlr_state_space")
#' nl_error_decompose(f, "sx", "sy")
#' # Example 2: observation SD known/fixed and declared by the user
#' library(nlrFlow)
#' g <- structure(list(fit=list(par.fixed=c(sx=.3), nll=3,
#'                 convergence=0)), class="nlr_state_space")
#' nl_error_decompose(g, "sx", "sy", fixed_parameters=c(sy=.1))
#' # Example 3: partial classification, process parameter only
#' library(nlrFlow)
#' f <- structure(list(fit=list(par.fixed=c(sx=.2, sy=.1), nll=2,
#'                 convergence=0)), class="nlr_state_space")
#' nl_error_decompose(f, process_parameters="sx")
#' @export
nl_error_decompose <- function(object,process_parameters=NULL,observation_parameters=NULL,fixed_parameters=NULL) {
  if(!inherits(object,"nlr_state_space")) stop("object must be returned by nl_state_space.",call.=FALSE)
  out <- .nl_ss_decompose(object$fit,process_parameters,observation_parameters,fixed_parameters)
  out$fit <- object$fit
  structure(out,class="nlr_error_decomposition")
}

#' Diagnose mechanistic-model discrepancy with a Gaussian process
#'
#' Fits a Gaussian-process emulator to residual structure after a nonlinear
#' mechanistic fit. This is deliberately a *sequential discrepancy diagnostic*:
#' it reveals systematic residual structure without silently letting a flexible
#' GP redefine mechanistic parameters.
#'
#' @param object An `nlrfit`.
#' @param predictors Character vector of columns used as GP inputs.
#' @param newdata Optional prediction grid.
#' @param covtype Covariance type passed to `DiceKriging::km`.
#' @param ... Additional arguments to `DiceKriging::km`.
#' @return An `nlr_gp_discrepancy` object with GP fit and corrected predictions.
#' @references
#' Kennedy MC, O'Hagan A (2001) Bayesian Calibration of Computer Models.
#' Journal of the Royal Statistical Society B 63(3):425-464.
#' doi:10.1111/1467-9868.00294. Rasmussen CE, Williams CKI (2006) Gaussian
#' Processes for Machine Learning. MIT Press, Cambridge. Roustant O,
#' Ginsbourger D, Deville Y (2012) DiceKriging, DiceOptim: Two R Packages for
#' the Analysis of Computer Experiments by Kriging-Based Metamodeling and
#' Optimization. Journal of Statistical Software 51(1):1-55.
#' doi:10.18637/jss.v051.i01.
#' @examples
#' # Example 1: Gompertz fit to okra means (GP step needs DiceKriging)
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' fo <- nl_fit(data=o, model="gompertz", response="fruit_length",
#'              predictor="day_after_flowering", engine="nls")
#' \dontrun{
#' nl_gp_discrepancy(fo, "day_after_flowering")
#' }
#' # Example 2: Mitscherlich fit on loamy soil (GP step needs DiceKriging)
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy")
#' ff <- nl_fit(data=f, model="mitscherlich", response="grain_yield_Mg_ha",
#'              predictor="P2O5_kg_ha", engine="nls")
#' \dontrun{
#' nl_gp_discrepancy(ff, "P2O5_kg_ha")
#' }
#' # Example 3: van Genuchten retention curve, clayey texture
#' # (GP step needs DiceKriging)
#' library(nlrFlow)
#' s <- subset(nl_data("soil_water_retention"), texture=="Clayey")
#' fs <- nl_fit(data=s, model="van_genuchten",
#'              response="water_content_cm3_cm3",
#'              predictor="pressure_head_kPa", engine="nls")
#' \dontrun{
#' nl_gp_discrepancy(fs, "pressure_head_kPa")
#' }
#' @details Requires verified NLS estimation rows; uses aligned raw residuals.
#' @export
nl_gp_discrepancy <- function(object,predictors,newdata=NULL,covtype="matern5_2",...) {
  .nl_require("DiceKriging","Gaussian-process discrepancy diagnostics");if(!inherits(object,"nlrfit"))stop("object must be an nlrfit.",call.=FALSE);if(!all(predictors%in%names(object$data)))stop("All predictors must be columns in fitted data.",call.=FALSE);s<-.nl_require_sample(object);.nl_require_design_adapter(object);r<-s$rows$residual;X<-as.data.frame(object$data[s$used_rows,predictors,drop=FALSE]);gp<-DiceKriging::km(design=X,response=r,covtype=covtype,nugget.estim=TRUE,control=list(trace=FALSE),...);nd<-newdata%||%object$data[s$used_rows,,drop=FALSE];mech<-as.numeric(stats::predict(object,newdata=nd));pg<-stats::predict(gp,newdata=as.data.frame(nd[,predictors,drop=FALSE]),type="UK",se.compute=TRUE,cov.compute=FALSE);structure(list(gp=gp,mechanistic=mech,discrepancy=as.numeric(pg$mean),discrepancy_se=as.numeric(pg$sd),corrected=mech+as.numeric(pg$mean),predictors=predictors,training_row_map=s$rows,newdata=nd,method="sequential mechanistic + GP discrepancy diagnostic"),class="nlr_gp_discrepancy")
}

#' Fit a surrogate for an expensive nonlinear simulator
#'
#' Trains a Gaussian-process or polynomial-response-surface emulator from a
#' parameter design and simulator outputs. Surrogates should be validated on
#' held-out simulator runs before use inside bootstrap, MCMC or optimization.
#'
#' @param parameters Matrix/data frame of simulator input parameters.
#' @param response Numeric simulator output or scalar summary.
#' @param method `gp` or `quadratic`.
#' @param ... Additional backend arguments.
#' @return An `nlr_surrogate` object.
#' @references
#' Rasmussen, C. E. and Williams, C. K. I. (2006). \emph{Gaussian
#' Processes for Machine Learning}. MIT Press.
#'
#' Roustant, O., Ginsbourger, D. and Deville, Y. (2012). DiceKriging,
#' DiceOptim: Two R packages for the analysis of computer experiments by
#' kriging-based metamodeling and optimization. \emph{Journal of
#' Statistical Software}, 51(1), 1--55. \doi{10.18637/jss.v051.i01}
#'
#' Box, G. E. P. and Draper, N. R. (2007). \emph{Response Surfaces,
#' Mixtures, and Ridge Analyses}. 2nd ed. Wiley.
#' @examples
#' # Example 1: quadratic response surface for a growth-rate summary
#' library(nlrFlow)
#' X <- expand.grid(A = seq(15, 22, length.out = 8),
#'                  k = seq(.2, .7, length.out = 8))
#' nl_surrogate(X, with(X, A * k/exp(1)), "quadratic")
#' # Example 2: quadratic surrogate for Langmuir sorption at fixed solution P
#' library(nlrFlow)
#' set.seed(44)
#' X2 <- data.frame(qmax = runif(50, 300, 800), K = runif(50, .02, .5))
#' nl_surrogate(X2, with(X2, qmax * K * 10/(1 + K * 10)), "quadratic")
#' # Example 3: Gaussian-process surrogate (DiceKriging declared in dontrun)
#' library(nlrFlow)
#' set.seed(45)
#' X3 <- data.frame(Amax = runif(50, 10, 50), alpha = runif(50, .01, .2))
#' y3 <- with(X3, Amax * alpha * 1000/(Amax + alpha * 1000))
#' head(data.frame(X3, y3))
#' \dontrun{
#' nl_surrogate(X3, y3, "gp")
#' }
#' @export
nl_surrogate <- function(parameters,response,method=c("gp","quadratic"),...) {
  method<-match.arg(method);X<-as.data.frame(parameters);y<-as.numeric(response);if(nrow(X)!=length(y))stop("parameters rows and response length differ.",call.=FALSE);if(any(!vapply(X,is.numeric,logical(1))))stop("All surrogate inputs must be numeric.",call.=FALSE)
  if(method=="gp"){.nl_require("DiceKriging","Gaussian-process surrogates");fit<-DiceKriging::km(design=X,response=y,covtype="matern5_2",nugget.estim=TRUE,control=list(trace=FALSE),...);predfun<-function(newdata){z<-stats::predict(fit,newdata=as.data.frame(newdata),type="UK",se.compute=TRUE,cov.compute=FALSE);data.frame(.prediction=as.numeric(z$mean),.se=as.numeric(z$sd))}}
  else {nm<-names(X);terms<-c(nm,paste0("I(",nm,"^2)"));if(length(nm)>1)terms<-c(terms,combn(nm,2,FUN=function(z)paste(z,collapse="*")));frm<-stats::as.formula(paste(".y ~",paste(terms,collapse=" + ")));dd<-X;dd$.y<-y;fit<-stats::lm(frm,data=dd);predfun<-function(newdata){p<-stats::predict(fit,newdata=as.data.frame(newdata),se.fit=TRUE);data.frame(.prediction=as.numeric(p$fit),.se=as.numeric(p$se.fit))}}
  structure(list(fit=fit,method=method,parameters=X,response=y,predict=predfun,call=match.call()),class="nlr_surrogate")
}

#' Validate a nonlinear surrogate on independent simulator runs
#'
#' Computes prediction error and empirical interval coverage where surrogate
#' standard errors are available.
#'
#' @param object An `nlr_surrogate`.
#' @param parameters Validation parameter matrix/data frame.
#' @param response True simulator outputs.
#' @param level Nominal normal-approximation prediction level.
#' @return A data frame of validation metrics and predictions.
#' @references
#' Rasmussen, C. E. and Williams, C. K. I. (2006). \emph{Gaussian
#' Processes for Machine Learning}. MIT Press.
#'
#' Roustant, O., Ginsbourger, D. and Deville, Y. (2012). DiceKriging,
#' DiceOptim: Two R packages for the analysis of computer experiments by
#' kriging-based metamodeling and optimization. \emph{Journal of
#' Statistical Software}, 51(1), 1--55. \doi{10.18637/jss.v051.i01}
#'
#' Sacks, J., Welch, W. J., Mitchell, T. J. and Wynn, H. P. (1989). Design
#' and analysis of computer experiments. \emph{Statistical Science},
#' 4(4), 409--423.
#' @examples
#' # Example 1: quadratic surrogate on a distinct test grid
#' library(nlrFlow)
#' X <- expand.grid(A = seq(15, 22, length.out = 8),
#'                  k = seq(.2, .7, length.out = 8))
#' s <- nl_surrogate(X, with(X, A * k/exp(1)), "quadratic")
#' V <- expand.grid(A = c(15.5, 19.5, 21.5), k = c(.23, .45, .68))
#' nl_surrogate_validate(s, V, with(V, A * k/exp(1)))
#' # Example 2: quadratic sorption surrogate, new in-domain combinations
#' library(nlrFlow)
#' set.seed(45)
#' X <- data.frame(qmax = runif(50, 300, 800), K = runif(50, .02, .5))
#' s <- nl_surrogate(X, with(X, qmax * K * 10/(1 + K * 10)), "quadratic")
#' V <- data.frame(qmax = c(420, 570, 740), K = c(.08, .18, .37))
#' nl_surrogate_validate(s, V, with(V, qmax * K * 10/(1 + K * 10)))
#' # Example 3: GP extrapolation stress test (DiceKriging in dontrun)
#' library(nlrFlow)
#' set.seed(46)
#' X <- data.frame(Amax = runif(50, 10, 50), alpha = runif(50, .01, .2))
#' y <- with(X, Amax * alpha * 1000/(Amax + alpha * 1000))
#' V <- data.frame(Amax = c(55, 60, 65), alpha = c(.12, .17, .23))
#' head(data.frame(X, y))
#' \dontrun{
#' s <- nl_surrogate(X, y, "gp")
#' nl_surrogate_validate(s, V, with(V, Amax * alpha * 1000/(Amax + alpha * 1000)))
#' }
#' @export
nl_surrogate_validate <- function(object,parameters,response,level=.95) {
  if(!inherits(object,"nlr_surrogate"))stop("object must be returned by nl_surrogate.",call.=FALSE);pr<-object$predict(parameters);y<-as.numeric(response);if(length(y)!=nrow(pr))stop("response length is incompatible with predictions.",call.=FALSE);z<-stats::qnorm(1-(1-level)/2);lo<-pr$.prediction-z*pr$.se;up<-pr$.prediction+z*pr$.se;metrics<-data.frame(RMSE=.nl_rmse(y,pr$.prediction),MAE=.nl_mae(y,pr$.prediction),Bias=mean(pr$.prediction-y),Coverage=mean(y>=lo&y<=up,na.rm=TRUE),Level=level);structure(list(metrics=metrics,predictions=data.frame(observed=y,pr,lower=lo,upper=up)),class="nlr_surrogate_validation")
}
