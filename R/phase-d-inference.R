# Phase D: distributional, quantile, conformal and identifiability inference ----

#' Nonlinear quantile mixed-effects regression through qrNLMM
#'
#' Fits one or several conditional quantiles in a nonlinear mixed-effects model
#' using the SAEM/asymmetric-Laplace implementation in `qrNLMM`. The model
#' expression and initial parameter structure are kept explicit because they are
#' study-specific.
#'
#' @param y Response vector.
#' @param x Finite numeric longitudinal predictor vector accepted by `qrNLMM::QRNLMM`.
#' @param groups Group/subject identifier.
#' @param initial Initial values accepted by `QRNLMM`.
#' @param exprNL Nonlinear expression expected by `QRNLMM`.
#' @param covar Optional covariates.
#' @param tau One or more quantiles in (0,1).
#' @param ... Additional arguments to `qrNLMM::QRNLMM`.
#' @return An `nlr_quantile_mixed` object retaining the backend fit and quantiles.
#' @details Use a finite longitudinal predictor vector and aligned groups/covariates. Native quantile identity and order are checked; original arguments and initial RNG state are recorded. Returned SAEM output is not proof of convergence; native fitted-row order and marginal quantiles are not certified.
#' @references
#' Koenker, R. (2005). *Quantile Regression*. Cambridge University Press.
#'
#' Geraci, M. and Bottai, M. (2014). Linear quantile mixed models.
#' *Statistics and Computing*, 24, 461--479.
#' @examples
#' # Example 1: median biomass growth with a random asymptote (dontrun: requires qrNLMM; SAEM takes minutes)
#' library(nlrFlow)
#' a <- nl_data("agronomy_growth")
#' e <- expression((fixed[1] + random[1]) / (1 + exp((fixed[2] - x) / fixed[3])))
#' \dontrun{
#' nl_quantile_mixed(a$biomass_Mg_ha, a$day, interaction(a$cultivar, a$block),
#'                   c(18, 50, 12), e, tau = 0.5)
#' }
#' # Example 2: lower quartile of a light-response curve by plant (dontrun: requires qrNLMM)
#' library(nlrFlow)
#' p <- nl_data("plant_physiology_light")
#' e <- expression((fixed[1] + random[1]) * x / (fixed[2] + x) - fixed[3])
#' \dontrun{
#' nl_quantile_mixed(p$A_umol_CO2_m2_s, p$PAR_umol_m2_s, p$plant_id,
#'                   c(30, 400, 1), e, tau = 0.25)
#' }
#' # Example 3: three quantiles of soil infiltration by unit (dontrun: requires qrNLMM)
#' library(nlrFlow)
#' s <- nl_data("soil_infiltration")
#' e <- expression((fixed[1] + random[1]) * x / (fixed[2] + x))
#' \dontrun{
#' nl_quantile_mixed(s$cumulative_infiltration_mm, s$time_min,
#'                   interaction(s$management, s$block), c(140, 30), e,
#'                   tau = c(0.25, 0.5, 0.75))
#' }
#' @export
nl_quantile_mixed <- function(y, x, groups, initial, exprNL, covar = NA, tau = 0.5, ...) {
  .nl_qmixed_inputs(y,x,groups,initial,exprNL,covar,tau)
  .nl_require("qrNLMM", "nonlinear quantile mixed-effects regression")
  groups <- droplevels(factor(groups))
  extra <- list(...)
  args <- .nl_merge_fit_args(list(y=y,x=x,groups=groups,initial=initial,exprNL=exprNL,covar=covar,p=tau),extra)
  identity <- .nl_backend_identity("qrNLMM",method=tau,backend=qrNLMM::QRNLMM)
  rng <- .nl_rng_state()
  run <- .nl_backend_call(do.call(qrNLMM::QRNLMM,args),identity)
  native <- if(length(tau)==1L) list(run$value) else run$value
  if(!is.list(native)||length(native)!=length(tau)) stop("Native quantile result count differs from request.",call.=FALSE)
  returned <- vapply(native,function(z) {
    v <- z$res$p
    if(!is.numeric(v)||length(v)!=1L||!is.finite(v)) stop("Native quantile identity unavailable.",call.=FALSE)
    v
  },numeric(1))
  if(!isTRUE(all.equal(unname(returned),as.numeric(tau),tolerance=1e-12))) stop("Native quantile identity/order differs from request.",call.=FALSE)
  structure(list(fit=run$value,tau=tau,groups=groups,call=match.call(),
    input=list(y=y,x=x,groups=groups,covar=covar,initial=initial,exprNL=exprNL),
    input_sha256=digest::digest(args,algo="sha256",serialize=TRUE),
    backend_arguments=args,rng_before=rng,rng_kind=RNGkind(),
    target="native conditional quantile mixed model; not a marginal quantile",
    row_alignment="input order recorded; native fitted-value ordering not certified",
    backend_record=.nl_backend_record(identity,warnings=run$warnings,details=list(elapsed_seconds=run$elapsed_seconds))),
    class="nlr_quantile_mixed")
}

# Internal smooth pinball loss. Linear tails preserve bounded influence in y.
.nl_softplus <- function(z) log1p(exp(-abs(z))) + pmax(z, 0)
.nl_smooth_pinball <- function(u, tau, delta) {
  .nl_pinball(u,tau) + delta * log1p(exp(-abs(u)/delta))
}

#' Robust penalized nonlinear quantile mixed-effects sensitivity fit
#'
#' Fits a transparent penalized nonlinear quantile model with group-specific
#' random deviations on selected nonlinear parameters. It uses a smooth pinball
#' loss and Gaussian ridge penalty on random effects. This is an experimental
#' sensitivity estimator, not an implementation of the contaminated-GAL model;
#' use it to assess whether conclusions depend strongly on mean-based NLMEMs or
#' extreme observations.
#'
#' The inverse penalized curvature is not a frequentist covariance; vcov is unavailable.
#'
#' @param formula Nonlinear formula.
#' @param data Data frame.
#' @param start Named fixed-effect starting values.
#' @param group Grouping column name.
#' @param random_params Parameter names receiving group-specific deviations.
#' @param tau Target quantile.
#' @param lambda Positive random-effect penalty strength.
#' @param smooth Positive smoothing width for the pinball loss.
#' @param method Optimization method passed to `stats::optim`.
#' @param control Optimizer control list.
#' @return An `nlr_quantile_mixed_robust` object.
#' @details Requires at least two groups, complete rows, named parameters and a positive penalty and smoothing width. The objective components and descriptive quantile scores are retained. Nonconverged optimizations are refused. Penalty scale depends on parameter units. No marginal quantile, sampling covariance or calibrated interval is provided.
#' @references
#' Koenker, R. (2005). *Quantile Regression*. Cambridge University Press.
#'
#' Geraci, M. and Bottai, M. (2014). Linear quantile mixed models.
#' *Statistics and Computing*, 24, 461--479.
#' @examples
#' # Example 1: median growth, random asymptote and rate across plots
#' library(nlrFlow)
#' set.seed(51)
#' d1 <- expand.grid(day = c(10, 25, 40, 55, 70, 85), plot = 1:6)
#' d1$y <- (16 + d1$plot) / (1 + exp(-0.07 * (d1$day - 50))) + rnorm(nrow(d1), 0, 0.4)
#' nl_quantile_mixed_robust(y ~ Asym / (1 + exp(-k * (day - xmid))), d1,
#'                          c(Asym = 19, k = 0.07, xmid = 50), "plot", c("Asym", "k"))
#' # Example 2: upper quantile (0.9) of a saturation curve, random Vmax by unit
#' library(nlrFlow)
#' set.seed(52)
#' d2 <- expand.grid(x = c(1, 2, 4, 8, 16, 32), unit = 1:6)
#' d2$y <- (10 + d2$unit) * d2$x / (5 + d2$x) + rnorm(nrow(d2), 0, 0.3)
#' nl_quantile_mixed_robust(y ~ Vmax * x / (Km + x), d2, c(Vmax = 13, Km = 5),
#'                          "unit", c("Vmax"), tau = 0.9)
#' # Example 3: stronger penalty (lambda) as a sensitivity check at the median
#' library(nlrFlow)
#' set.seed(53)
#' d3 <- expand.grid(t = 0:8, block = 1:5)
#' d3$y <- (12 + d3$block) * (1 - exp(-0.3 * d3$t)) + rnorm(nrow(d3), 0, 0.35)
#' nl_quantile_mixed_robust(y ~ a * (1 - exp(-b * t)), d3, c(a = 15, b = 0.3),
#'                          "block", c("a"), tau = 0.5, lambda = 10)
#' @export
nl_quantile_mixed_robust <- function(formula, data, start, group, random_params = names(start),
                                     tau = 0.5, lambda = 1, smooth = 0.05,
                                     method = "BFGS", control = list()) {
  start <- .nl_quantile_input(formula,data,start); .nl_quantile_tau(tau)
  if(!is.character(group)||length(group)!=1L||is.na(group)||!group%in%names(data)) stop("group must name one grouping column.",call.=FALSE)
  if(!is.character(random_params)||!length(random_params)||anyNA(random_params)||anyDuplicated(random_params)||!all(random_params%in%names(start))) stop("random_params must be distinct names in start.",call.=FALSE)
  for(v in list(lambda,smooth)) if(!is.numeric(v)||length(v)!=1L||!is.finite(v)||v<=0) stop("lambda and smooth must be positive finite scalars.",call.=FALSE)
  if(!is.character(method)||length(method)!=1L||is.na(method)||!method%in%c("BFGS","Nelder-Mead","CG")) stop("Use an unconstrained BFGS, Nelder-Mead or CG optimizer.",call.=FALSE)
  if(!is.list(control)||length(control)&&(!is.null(control$fnscale)&&!identical(as.numeric(control$fnscale),1))) stop("control must describe minimization (fnscale=1).",call.=FALSE)
  ids <- data[[group]]
  if(!is.atomic(ids)||!is.null(dim(ids))||anyNA(ids)||any(!nzchar(as.character(ids)))||(is.numeric(ids)&&any(!is.finite(ids)))) stop("Missing or invalid grouping identifiers.",call.=FALSE)
  g <- factor(ids); gi <- as.integer(g); ng <- nlevels(g); q <- length(random_params); p <- length(start)
  if(ng<2L) stop("At least two groups required.",call.=FALSE)
  y <- data[[.nl_response_name(formula)]]
  evaluate <- function(theta) {
    fixed <- stats::setNames(theta[seq_len(p)],names(start))
    b <- matrix(theta[p+seq_len(ng*q)],nrow=ng,ncol=q,byrow=TRUE,dimnames=list(levels(g),random_params))
    pred <- numeric(nrow(data))
    for(k in seq_len(ng)) {
      idx <- which(gi==k); par <- fixed; par[random_params] <- par[random_params]+b[k,]
      pred[idx] <- .nl_quantile_rhs(formula,data[idx,,drop=FALSE],par)
    }
    list(fixed=fixed,b=b,pred=pred,loss=sum(.nl_smooth_pinball(y-pred,tau,smooth)),penalty=.5*lambda*sum(b^2))
  }
  objective <- function(theta) {z<-evaluate(theta); z$loss+z$penalty}
  theta0 <- c(start,rep(0,ng*q))
  opt <- stats::optim(theta0,objective,method=method,control=control,hessian=TRUE)
  .nl_require_optim(opt)
  z <- evaluate(opt$par)
  if(!isTRUE(all.equal(z$loss+z$penalty,opt$value,tolerance=1e-8))) stop("Optimizer objective differs from recomputed objective.",call.=FALSE)
  V <- .nl_hessian_covariance(opt)
  structure(list(coefficients=z$fixed,random_effects=z$b,fitted=z$pred,residuals=y-z$pred,
    tau=tau,lambda=lambda,smooth=smooth,group=group,formula=formula,data=data,
    row_ids=rownames(data),data_sha256=digest::digest(data,algo="sha256",serialize=TRUE),
    optimization=opt,vcov=NULL,penalized_curvature_inverse=if(is.null(V)) NULL else V[seq_len(p),seq_len(p),drop=FALSE],
    objective_components=c(smooth_pinball=z$loss,penalty=z$penalty,total=opt$value),
    quantile_scores=.nl_quantile_scores(y,z$pred,tau),
    scientific_validation="not_established",target="penalized group-conditional sensitivity; not a marginal quantile",
    method="penalized smooth pinball sensitivity estimator",call=match.call()),
    class="nlr_quantile_mixed_robust")
}

#' Split conformal prediction for nonlinear regression
#'
#' Creates finite-sample split-conformal prediction intervals by refitting an
#' `nlrfit` on a proper training subset and calibrating absolute residual scores
#' on held-out observations. The returned interval concerns future observations,
#' not uncertainty of the conditional mean curve. Too few calibration scores
#' produce unbounded intervals. A nominal coverage claim requires a prespecified
#' training procedure and exchangeability; predictions on original rows are not
#' independent coverage assessments.
#'
#' @param object Refit-capable `nlrfit` object.
#' @param newdata Data frame for prediction; defaults to the original data.
#' @param alpha Miscoverage probability.
#' @param calibration_fraction Fraction allocated to calibration.
#' @param seed Random seed controlling the split.
#' @param indices Optional explicit calibration-row indices chosen independently of outcomes.
#' @param prespecified Analyst declaration that model choices and preprocessing were fixed independently of held-out outcomes; exchangeability is additionally required.
#' @return An `nlr_conformal` object containing predictions and intervals.
#' @references
#' Lei, J., G'Sell, M., Rinaldo, A., Tibshirani, R. J. and Wasserman, L. (2018).
#' Distribution-free predictive inference for regression. Journal of the
#' American Statistical Association, 113, 1094-1111.
#'
#' Vovk, V., Gammerman, A. and Shafer, G. (2005). Algorithmic Learning in a
#' Random World. Springer.
#' @examples
#' # Example 1: independent simulated plants, split-conformal interval.
#' library(nlrFlow)
#' set.seed(41)
#' x <- rep(1:20, each = 5)
#' d <- data.frame(x = x, y = 12 / (1 + exp(-0.3 * (x - 10))) + rnorm(length(x), 0, 0.4))
#' f <- nl_fit(y ~ a / (1 + exp(-k * (x - tm))), d, list(a = 11, k = 0.25, tm = 9), engine = "nls")
#' nl_conformal(f, newdata = data.frame(x = c(5, 10, 15)), alpha = 0.1, prespecified = TRUE)
#'
#' # Example 2: independent simulated soil cores, deliberately small calibration set.
#' library(nlrFlow)
#' set.seed(42)
#' x <- 1:24
#' d <- data.frame(x = x, y = 8 * x / (4 + x) + rnorm(length(x), 0, 0.15))
#' f <- nl_fit(y ~ a * x / (b + x), d, list(a = 7, b = 3), engine = "nls")
#' nl_conformal(f, newdata = data.frame(x = 12), alpha = 0.05, indices = 1:5,
#'              prespecified = TRUE)
#'
#' # Example 3: independent simulated plots, fixed calibration rows chosen by design.
#' library(nlrFlow)
#' set.seed(43)
#' x <- rep(seq(0, 100, by = 5), each = 4)
#' d <- data.frame(x = x, y = 8 - 5 * exp(-0.025 * x) + rnorm(length(x), 0, 0.2))
#' f <- nl_fit(y ~ a - b * exp(-k * x), d, list(a = 8, b = 5, k = 0.02), engine = "nls")
#' nl_conformal(f, newdata = data.frame(x = c(20, 50, 80)), alpha = 0.1,
#'              indices = seq(1, nrow(d), by = 4), prespecified = TRUE)
#' @export
nl_conformal <- function(object, newdata = NULL, alpha = 0.05,
                         calibration_fraction = 0.25, seed = 20260817,
                         indices = NULL, prespecified = FALSE) {
  y <- .nl_validation_response(object); d <- object$data; n <- length(y)
  .nl_level(alpha); .nl_validate_fraction(calibration_fraction)
  scope <- .nl_conformal_scope(prespecified)
  if (n < 8L) stop("At least eight observations are required.",call.=FALSE)
  if (is.null(indices)) {
    ncal <- max(2L,floor(n*calibration_fraction))
    cal <- .nl_with_seed(seed,sort(sample.int(n,ncal)))
  } else {
    if(!is.numeric(indices) || !length(indices) || any(!is.finite(indices)) ||
       any(indices!=floor(indices) | indices<1 | indices>n) || anyDuplicated(indices))
      stop("indices must be distinct valid integer calibration rows.",call.=FALSE)
    cal <- sort(as.integer(indices))
  }
  train <- setdiff(seq_len(n),cal)
  if(length(train)<length(coef(object))+2L) stop("Training split is too small.",call.=FALSE)
  fit_train <- .nl_validation_refit(object,train)
  scores <- abs(y[cal]-.nl_conformal_predict(fit_train,d[cal,,drop=FALSE]))
  q <- .nl_conformal_quantile(scores,alpha)
  if(is.infinite(q)) warning("Too few calibration units for a finite interval at this alpha.",call.=FALSE)
  nd <- newdata %||% d; pred <- .nl_conformal_predict(fit_train,nd)
  out <- .nl_conformal_interval(pred,q,rep(1,length(pred)))
  structure(list(interval=out,score_quantile=q,scores=scores,alpha=alpha,
                 calibration=cal,training=train,fit=fit_train,seed=seed,parent_fit_id=object$provenance$fit_id,
                 n_calibration=length(scores),finite_interval=is.finite(q),coverage_scope=scope,
                 prediction_scope=if(is.null(newdata)) "original rows; not independent validation" else "newdata supplied; independence unverified",
                 target="new exchangeable observation",method="split conformal absolute residual",newdata=nd),class="nlr_conformal")
}

#' Cluster-aware and Mondrian conformal prediction
#'
#' Splits entire clusters between training and calibration to preserve the
#' independence unit in repeated-measures experiments. Optional `strata` creates
#' Mondrian score distributions for qualitative groups such as cultivar, soil
#' class or water regime. The default maximum score targets joint coverage in a
#' new exchangeable cluster. `target="random_row"` samples one row uniformly
#' from each calibration cluster and targets one uniformly sampled row in a new
#' cluster, not all rows simultaneously. Insufficient
#' calibration units produce infinite bounds. No pooled stratum fallback.
#'
#' @param object Refit-capable `nlrfit`.
#' @param cluster Cluster/unit identifier column.
#' @param newdata Prediction data; defaults to original data.
#' @param strata Optional qualitative column defining Mondrian calibration groups.
#' @param alpha Miscoverage probability.
#' @param calibration_fraction Fraction of clusters held out for calibration.
#' @param min_scores Minimum number of calibration clusters per stratum; otherwise return unbounded intervals, not a pooled fallback.
#' @param seed Random seed.
#' @param prespecified Analyst declaration that model choices and preprocessing were fixed independently of held-out outcomes; exchangeable clusters are required.
#' @param target `joint` (default) or `random_row` (one uniformly selected row per new cluster).
#' @param calibration_clusters Optional distinct cluster labels held out by a prespecified outcome-independent rule.
#' @param scale Optional column of finite positive scales fixed without calibration or test responses.
#' @param evaluate If TRUE, compute descriptive coverage and width on explicit external newdata containing response and new cluster IDs.
#' @return An `nlr_conformal_group` object with score counts, split and optional external evaluation.
#' @references
#' Lei, J., G'Sell, M., Rinaldo, A., Tibshirani, R. J. and Wasserman, L. (2018).
#' Distribution-free predictive inference for regression. Journal of the
#' American Statistical Association, 113, 1094-1111.
#'
#' Vovk, V., Gammerman, A. and Shafer, G. (2005). Algorithmic Learning in a
#' Random World. Springer.
#' @examples
#' # Example 1: joint interval for a new exchangeable plot (synthetic clustered data).
#' library(nlrFlow)
#' set.seed(51)
#' d <- do.call(rbind, lapply(1:24, function(g) {
#'   x <- seq(0, 50, by = 10)
#'   data.frame(x = x, unit = g,
#'              y = 10 * (1 - exp(-0.05 * x)) + rnorm(1, 0, 0.4) + rnorm(length(x), 0, 0.3))}))
#' f <- nl_fit(y ~ Asym * (1 - exp(-k * x)), d, start = list(Asym = 9, k = 0.04), engine = "nls")
#' nl_conformal_group(f, "unit", newdata = data.frame(x = c(10, 30)),
#'                    alpha = 0.2, prespecified = TRUE)$interval
#'
#' # Example 2: Mondrian strata by treatment, random-row target (synthetic data).
#' library(nlrFlow)
#' set.seed(52)
#' d <- do.call(rbind, lapply(1:40, function(g) {
#'   x <- seq(0, 50, by = 10)
#'   data.frame(x = x, unit = g, trt = ifelse(g %% 2, "A", "B"),
#'              y = 10 * (1 - exp(-0.05 * x)) + rnorm(1, 0, 0.4) + rnorm(length(x), 0, 0.3))}))
#' f <- nl_fit(y ~ Asym * (1 - exp(-k * x)), d, start = list(Asym = 9, k = 0.04), engine = "nls")
#' nl_conformal_group(f, "unit", strata = "trt", newdata = data.frame(x = 20, trt = "A"),
#'                    alpha = 0.2, calibration_fraction = 0.4, prespecified = TRUE,
#'                    target = "random_row")$interval
#'
#' # Example 3: agronomy growth, cultivar-by-block units (package data).
#' library(nlrFlow)
#' a <- nl_data("agronomy_growth")
#' a$unit <- interaction(a$cultivar, a$block, drop = TRUE)
#' fa <- nl_fit(biomass_Mg_ha ~ Asym / (1 + exp(-k * (day - xmid))), a,
#'              start = list(Asym = 18, k = 0.08, xmid = 50), engine = "nls")
#' nl_conformal_group(fa, "unit", newdata = data.frame(day = c(30, 60)),
#'                    alpha = 0.2, calibration_fraction = 0.5,
#'                    prespecified = TRUE)$interval
#' @export
nl_conformal_group <- function(object, cluster, newdata = NULL, strata = NULL,
                               alpha = 0.05, calibration_fraction = 0.25,
                               min_scores = 5L, seed = 20260817, prespecified = FALSE,
                               target = c("joint","random_row"), calibration_clusters = NULL,
                               scale = NULL, evaluate = FALSE) {
  y <- .nl_validation_response(object); d <- object$data
  .nl_level(alpha); .nl_validate_fraction(calibration_fraction); .nl_count(min_scores,"min_scores")
  scope <- .nl_conformal_scope(prespecified)
  if(!is.character(cluster) || length(cluster)!=1L || is.na(cluster) || !cluster %in% names(d))
    stop("cluster must name an identifier column.",call.=FALSE)
  response <- .nl_response_name(object$formula)
  target <- match.arg(target)
  if(!is.logical(evaluate)||length(evaluate)!=1L||is.na(evaluate)) stop("evaluate must be TRUE or FALSE.",call.=FALSE)
  if(cluster==response||(!is.null(strata)&&identical(strata,response))) stop("Response cannot define cluster or stratum.",call.=FALSE)
  id <- .nl_conformal_labels(d,cluster); ids <- unique(id); G <- length(ids)
  scales <- .nl_conformal_scale(d,scale,response)
  if(G < 4L) stop("At least four independent clusters are required.",call.=FALSE)
  strata_id <- NULL
  if(!is.null(strata)) {
    if(!is.character(strata) || length(strata)!=1L || is.na(strata) || !strata %in% names(d) || anyNA(d[[strata]]))
      stop("strata must name a nonmissing stratum column.",call.=FALSE)
    st <- split(.nl_conformal_labels(d,strata),factor(id,levels=ids))
    if(any(lengths(lapply(st,unique))!=1L)) stop("Each cluster must belong to exactly one stratum.",call.=FALSE)
    strata_id <- vapply(st,function(z) z[1L],character(1))
  }
  split_plan <- .nl_with_seed(seed,{
    cal_ids <- if(is.null(calibration_clusters)) {
    if(is.null(strata_id)) sample(ids,max(1L,floor(G*calibration_fraction))) else {
      by_st <- split(ids,strata_id)
      if(any(lengths(by_st)<2L)) stop("Every stratum needs at least two clusters for a split.",call.=FALSE)
      unlist(lapply(by_st,function(z) sample(z,max(1L,floor(length(z)*calibration_fraction)))),use.names=FALSE)
    }
  } else {
    if(!is.atomic(calibration_clusters)||!is.null(dim(calibration_clusters))||!length(calibration_clusters)||anyNA(calibration_clusters))
      stop("calibration_clusters must contain distinct known labels.",call.=FALSE)
    k <- as.character(calibration_clusters)
    if(anyDuplicated(k)||any(!k %in% ids)||length(k)>=G) stop("calibration_clusters must contain distinct known labels and leave training clusters.",call.=FALSE)
    if(!is.null(strata_id)&&!setequal(strata_id[k],strata_id[setdiff(ids,k)]))
      stop("Every stratum needs both training and calibration clusters.",call.=FALSE)
    k
  }
    list(ids=cal_ids,row_seed=if(target=="random_row") sample.int(.Machine$integer.max,1L) else NULL)
  })
  cal_ids <- split_plan$ids
  cal <- which(id %in% cal_ids); train <- setdiff(seq_len(nrow(d)),cal)
  if(length(train)<length(coef(object))+2L) stop("Training split is too small.",call.=FALSE)
  fit_train <- .nl_validation_refit(object,train)
  row_scores <- abs(y[cal]-.nl_conformal_predict(fit_train,d[cal,,drop=FALSE]))/scales[cal]
  row_seed <- split_plan$row_seed
  gs <- .nl_conformal_group_scores(row_scores,id[cal],target,row_seed)
  scores <- gs$scores
  q_global <- if(is.null(strata_id)) .nl_conformal_quantile(scores,alpha) else NA_real_
  nd <- newdata %||% d
  if(!is.data.frame(nd)||!nrow(nd)) stop("Prediction data must be a nonempty data frame.",call.=FALSE)
  nd_id <- if(cluster %in% names(nd)) .nl_conformal_labels(nd,cluster) else NULL
  nd_stratum <- if(is.null(strata)) NULL else .nl_conformal_labels(nd,strata)
  if(evaluate && (is.null(newdata)||is.null(nd_id)||any(nd_id %in% ids)||!response %in% names(nd)))
    stop("External evaluation requires newdata with response and new cluster IDs disjoint from all original clusters.",call.=FALSE)
  pred <- .nl_conformal_predict(fit_train,nd)
  nd_scale <- .nl_conformal_scale(nd,scale,response)
  q <- rep(q_global,nrow(nd)); q_by <- NULL; counts <- NULL
  if(!is.null(strata_id)) {
    lev <- unique(strata_id); score_strata <- strata_id[names(scores)]
    counts <- stats::setNames(vapply(lev,function(z) sum(score_strata==z),integer(1)),lev)
    q_by <- stats::setNames(vapply(lev,function(z) {
      sc <- scores[score_strata==z]
      if(length(sc)<min_scores) Inf else .nl_conformal_quantile(sc,alpha)
    },numeric(1)),lev)
    if(any(!nd_stratum %in% lev))
      stop("Prediction strata must be known and nonmissing.",call.=FALSE)
    if(!is.null(nd_id)) {
      if(any(vapply(split(nd_stratum,nd_id),function(z) length(unique(z))!=1L,logical(1))))
        stop("Prediction clusters must belong to one stratum.",call.=FALSE)
    }
    q <- unname(q_by[nd_stratum])
  }
  if(any(is.infinite(q))) warning("Insufficient calibration clusters: returning unbounded intervals, without pooled fallback.",call.=FALSE)
  out <- .nl_conformal_interval(pred,q,nd_scale); out$.score_quantile <- q
  ev <- if(evaluate) .nl_conformal_evaluation(out,nd[[response]],nd_id,nd_stratum) else NULL
  prediction_scope <- if(is.null(nd_id)) "cluster identity unavailable" else if(any(nd_id %in% ids)) "includes original clusters; not independent validation" else "new cluster labels; independence unverified"
  m <- if(is.null(counts)) stats::setNames(length(scores),"pooled") else counts
  calibration_summary <- data.frame(stratum=if(is.null(counts)) NA_character_ else names(m),n_calibration=as.integer(m),
    rank=ceiling((m+1)*(1-alpha)),quantile=if(is.null(q_by)) q_global else unname(q_by[names(m)]),row.names=NULL)
  calibration_summary$finite <- is.finite(calibration_summary$quantile)
  structure(list(interval=out,global_quantile=q_global,quantile_by_stratum=q_by,
                 scores=scores,row_scores=row_scores,n_calibration=length(scores),counts_by_stratum=counts,
                 calibration_clusters=cal_ids,training_rows=train,calibration_rows=cal,
                 alpha=alpha,cluster=cluster,strata=strata,fit=fit_train,seed=seed,coverage_scope=scope,parent_fit_id=object$provenance$fit_id,
                 target=if(target=="joint") "simultaneous coverage of observations in one new exchangeable cluster with the same observation protocol" else "one uniformly sampled observation in one new exchangeable cluster with the same observation protocol",
                 method=if(target=="joint") "cluster maximum / Mondrian split conformal" else "one random row per cluster / Mondrian split conformal",
                 target_type=target,calibration_summary=calibration_summary,calibration_group_sizes=gs$sizes,
                 selected_calibration_rows=if(is.null(gs$chosen)) NULL else stats::setNames(cal[gs$chosen],names(gs$chosen)),
                 training_clusters=setdiff(ids,cal_ids),prediction_scope=prediction_scope,scale=scale,
                 prediction_scale=nd_scale,evaluation=ev,row_seed=row_seed,newdata=nd),class="nlr_conformal_group")
}

.nl_sd_vector <- function(x, data, n, name) {
  if (length(x)==1L && is.character(x) && x %in% names(data)) x <- data[[x]]
  if (length(x)==1L) x <- rep(as.numeric(x),n)
  x <- as.numeric(x)
  if(length(x)!=n || any(!is.finite(x)) || any(x<=0)) stop(name," must be positive, finite, and length 1 or n (or a valid column name).",call.=FALSE)
  x
}

#' Nonlinear errors-in-variables regression
#'
#' Fits a Gaussian nonlinear measurement-error model in which each observed
#' predictor is a noisy measurement of a latent true predictor. Both x and y
#' measurement standard deviations may be observation-specific. This is a functional EIV model with fixed unknown latent predictors, independent errors and known SDs; it does not guarantee unbiased estimates.
#'
#' The inverse Hessian is unavailable for failed, singular, indefinite or boundary fits; local covariance is approximate. Latent displacements are optimized in SD units. The joint likelihood is not a marginal likelihood.
#'
#' @param formula Nonlinear mean formula using `predictor`.
#' @param data Data frame.
#' @param start Named nonlinear parameter starts.
#' @param predictor Predictor column subject to measurement error.
#' @param sd_x Predictor measurement SD: scalar, vector or column name.
#' @param sd_y Response measurement/residual SD: scalar, vector or column name.
#' @param lower Lower bounds for nonlinear parameters.
#' @param upper Upper bounds for nonlinear parameters.
#' @param control Optimizer control list.
#' @return An `nlr_eiv_fit` with parameter estimates and estimated latent x values.
#' @references
#' Fuller WA (1987) Measurement Error Models. Wiley, New York. Carroll RJ,
#' Ruppert D, Stefanski LA, Crainiceanu CM (2006) Measurement Error in
#' Nonlinear Models: A Modern Perspective, 2nd ed. Chapman and Hall/CRC, Boca
#' Raton.
#' @examples
#' # Example 1: Langmuir sorption, clayey soil, scalar known SDs
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class=="Clayey")
#' nl_measurement_error(sorbed_P_mg_kg ~ qmax*K*solution_P_mg_L/(1+K*solution_P_mg_L),
#'                      s, c(qmax=600, K=.2), "solution_P_mg_L",
#'                      sd_x=.05, sd_y=10)
#' # Example 2: light response, well-watered plants, PAR measured with
#' # error
#' library(nlrFlow)
#' p <- subset(nl_data("plant_physiology_light"), water_regime=="WellWatered")
#' nl_measurement_error(A_umol_CO2_m2_s ~ Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s) - Rd,
#'                      p, c(Amax=30, alpha=.06, Rd=1), "PAR_umol_m2_s",
#'                      sd_x=10, sd_y=1)
#' # Example 3: Mitscherlich fertilizer response, loamy soil, dose error
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy")
#' nl_measurement_error(grain_yield_Mg_ha ~ Asym - delta*exp(-k*P2O5_kg_ha),
#'                      f, c(Asym=8, delta=5, k=.02), "P2O5_kg_ha",
#'                      sd_x=2, sd_y=.25)
#' @export
nl_measurement_error <- function(formula, data, start, predictor, sd_x, sd_y,
                                 lower = -Inf, upper = Inf, control = list(maxit=5000)) {
  inp <- .nl_obs_input(formula,data,start); b0 <- inp$b; y <- inp$y; n <- inp$n; p <- inp$p
  if(!is.character(predictor)||length(predictor)!=1L||is.na(predictor)||!predictor%in%names(data)||!predictor%in%all.vars(formula[[3L]])) stop("predictor must name a predictor used in the mean formula.",call.=FALSE)
  xobs <- data[[predictor]]; .nl_finite_vector(xobs,"predictor"); .nl_finite_vector(y,"response")
  sx <- .nl_obs_vector(sd_x,data,"sd_x"); sy <- .nl_obs_vector(sd_y,data,"sd_y")
  if(any(!is.finite(c(sx,sy)))||any(c(sx,sy)<=0)) stop("Measurement SDs must be positive and finite.",call.=FALSE)
  lo <- .nl_obs_par_bounds(lower,b0,"lower"); hi <- .nl_obs_par_bounds(upper,b0,"upper")
  if(any(lo>=hi)||any(b0<lo|b0>hi)) stop("Parameter bounds must be ordered and contain start.",call.=FALSE)
  # Standardize latent displacements by known measurement SD; fixed functional model.
  eval_rows <- function(z) {
    b <- stats::setNames(z[seq_len(p)],names(b0)); xt <- xobs+sx*z[p+seq_len(n)]
    dd <- data; dd[[predictor]] <- xt
    mu <- .nl_quantile_rhs(formula,dd,b)
    list(b=b,xt=xt,mu=mu,ll_x=stats::dnorm(xobs,xt,sx,log=TRUE),ll_y=stats::dnorm(y,mu,sy,log=TRUE))
  }
  bad <- .Machine$double.xmax/100
  obj <- function(z) tryCatch({r <- eval_rows(z); v <- -sum(r$ll_x+r$ll_y); if(is.finite(v)&&v<bad) v else bad},error=function(e) bad)
  z0 <- c(b0,rep(0,n)); low <- c(lo,rep(-Inf,n)); upp <- c(hi,rep(Inf,n))
  opt <- stats::optim(z0,obj,method="L-BFGS-B",lower=low,upper=upp,control=control)
  .nl_require_optim(opt); r <- eval_rows(opt$par)
  if(!isTRUE(all.equal(-sum(r$ll_x+r$ll_y),opt$value,tolerance=1e-8))||opt$value>obj(z0)+1e-6*max(1,abs(opt$value))) stop("Invalid final measurement-error objective.",call.=FALSE)
  boundary <- any(opt$par<=low+1e-8*pmax(1,abs(opt$par)) | opt$par>=upp-1e-8*pmax(1,abs(opt$par)))
  opt$hessian <- if(boundary) NULL else tryCatch(stats::optimHess(opt$par,obj),error=function(e) NULL)
  V <- .nl_hessian_covariance(opt); V <- if(is.null(V)) NULL else V[seq_len(p),seq_len(p),drop=FALSE]
  if(!is.null(V)) dimnames(V) <- list(names(b0),names(b0))
  structure(list(coefficients=r$b,latent_predictor=r$xt,predictor=predictor,fitted=r$mu,
                 residuals=y-r$mu,sd_x=sx,sd_y=sy,optimization=opt,vcov=V,
                 latent_standardized=opt$par[p+seq_len(n)],log_likelihood_rows=r$ll_x+r$ll_y,
                 log_likelihood_x=r$ll_x,log_likelihood_y=r$ll_y,log_likelihood=sum(r$ll_x+r$ll_y),
                 boundary=boundary,covariance_status=if(boundary) "unavailable: boundary" else if(is.null(V)) "unavailable: local curvature" else "local joint curvature; not coverage certified",
                 estimand="functional EIV mean at estimated latent predictors",observation_contract=1L,row_id=seq_len(n),
                 formula=formula,data=data,call=match.call()),class="nlr_eiv_fit")
}

.nl_eval_one_sided <- function(formula, data, par) {
  rhs <- if(length(formula)==2L) formula[[2L]] else formula[[3L]]
  env <- list2env(c(as.list(data),as.list(par)),parent=environment(formula)%||%parent.frame())
  eval(rhs,envir=env)
}

#' Joint nonlinear mean-variance regression
#'
#' Fits a Gaussian nonlinear model in which the conditional mean and log standard
#' deviation have separate parameterized formulas. The variance formula may use
#' `.mu`, the current fitted mean, enabling explicit mean-dependent dispersion.
#'
#' Only converged fits are returned; the inverse Hessian is unavailable when curvature is singular or indefinite.
#'
#' @param mean_formula Nonlinear response formula.
#' @param variance_formula One-sided formula for log SD, e.g. `~ g0 + g1*log(.mu)`.
#' @param data Data frame.
#' @param start_mean Named starting values for the nonlinear mean.
#' @param start_variance Named starting values for the log-SD model.
#' @param method Optimizer method.
#' @param control Optimizer control list.
#' @return An `nlr_mean_variance_fit` object.
#' @references
#' Smyth GK (1989) Generalized Linear Models with Varying Dispersion. Journal
#' of the Royal Statistical Society B 51(1):47-60. Harvey AC (1976)
#' Estimating Regression Models with Multiplicative Heteroscedasticity.
#' Econometrica 44(3):461-465.
#' @examples
#' # Example 1: raw okra growth, log SD linear in log fitted mean
#' library(nlrFlow)
#' o <- nl_data("okra_growth_raw")
#' nl_mean_variance(fruit_length ~ Asym*exp(-exp(-k*(day_after_flowering-xmid))),
#'                  ~ g0 + g1*log(pmax(.mu, 1e-4)), o,
#'                  c(Asym=18, k=.4, xmid=4), c(g0=-1, g1=.3))
#' # Example 2: Langmuir sorption on clayey soil, log SD in log1p mean
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class=="Clayey")
#' nl_mean_variance(sorbed_P_mg_kg ~ qmax*K*solution_P_mg_L/(1+K*solution_P_mg_L),
#'                  ~ g0 + g1*log1p(.mu), s,
#'                  c(qmax=600, K=.2), c(g0=1, g1=.1))
#' # Example 3: light response, log SD in sqrt absolute mean
#' library(nlrFlow)
#' p <- nl_data("plant_physiology_light")
#' nl_mean_variance(A_umol_CO2_m2_s ~ Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s) - Rd,
#'                  ~ g0 + g1*sqrt(abs(.mu)), p,
#'                  c(Amax=30, alpha=.06, Rd=1), c(g0=-.2, g1=.03))
#' @export
nl_mean_variance <- function(mean_formula, variance_formula, data, start_mean,
                             start_variance, method="BFGS", control=list(maxit=5000)) {
  bm <- unlist(start_mean); bv <- unlist(start_variance)
  if(is.null(names(bm))||is.null(names(bv))) stop("Both starting-value vectors must be named.",call.=FALSE)
  .nl_finite_vector(bm,"start_mean",named=TRUE); .nl_finite_vector(bv,"start_variance",named=TRUE)
  y <- data[[.nl_response_name(mean_formula)]]; .nl_finite_vector(y,"response"); if(length(y)!=nrow(data)) stop("Response length mismatch.",call.=FALSE); pm<-length(bm); pv<-length(bv)
  obj <- function(z) {
    m<-z[seq_len(pm)]; names(m)<-names(bm); v<-z[pm+seq_len(pv)]; names(v)<-names(bv)
    mu<-.nl_rhs_eval(mean_formula,data,m); dd<-data; dd$.mu<-mu; ls<-.nl_eval_one_sided(variance_formula,dd,v); sd<-exp(ls)
    if(!length(mu)%in%c(1L,length(y))||!length(sd)%in%c(1L,length(y))||any(!is.finite(mu))||any(!is.finite(sd))||any(sd<=0))return(.Machine$double.xmax/100)
    -sum(stats::dnorm(y,mu,sd,log=TRUE))
  }
  opt<-stats::optim(c(bm,bv),obj,method=method,control=control,hessian=TRUE)
  m<-opt$par[seq_len(pm)];names(m)<-names(bm);v<-opt$par[pm+seq_len(pv)];names(v)<-names(bv)
  mu<-.nl_rhs_eval(mean_formula,data,m);dd<-data;dd$.mu<-mu;sd<-exp(.nl_eval_one_sided(variance_formula,dd,v))
  if(length(mu)==1L) mu<-rep(mu,length(y)); if(length(sd)==1L) sd<-rep(sd,length(y))
  V<-.nl_hessian_covariance(opt)
  structure(list(mean_coefficients=m,variance_coefficients=v,fitted=mu,sigma=sd,residuals=y-mu,
                 standardized_residuals=(y-mu)/sd,vcov=V,optimization=opt,
                 mean_formula=mean_formula,variance_formula=variance_formula,data=data,call=match.call()),
            class="nlr_mean_variance_fit")
}

.nl_logdiffexp <- function(a,b) {
  out <- rep(-Inf,length(a)); ok <- is.finite(a) & !is.na(b) & b<a
  out[ok] <- a[ok]+log(-expm1(b[ok]-a[ok])); out
}
.nl_normal_interval_logprob <- function(lo,up,mu,sd) {
  n <- max(length(lo),length(up),length(mu),length(sd))
  if(!n) return(numeric())
  if(any(!c(length(lo),length(up),length(mu),length(sd))%in%c(1L,n))) stop("Gaussian interval inputs must align.",call.=FALSE)
  lo <- rep_len(lo,n); up <- rep_len(up,n); mu <- rep_len(mu,n); sd <- rep_len(sd,n)
  if(anyNA(c(lo,up,mu,sd))||any(!is.finite(mu))||any(!is.finite(sd)|sd<=0)||any(lo>=up)) stop("Invalid Gaussian interval.",call.=FALSE)
  right <- lo>=mu
  a <- stats::pnorm(up,mu,sd,log.p=TRUE); b <- stats::pnorm(lo,mu,sd,log.p=TRUE)
  a[right] <- stats::pnorm(lo[right],mu[right],sd[right],lower.tail=FALSE,log.p=TRUE)
  b[right] <- stats::pnorm(up[right],mu[right],sd[right],lower.tail=FALSE,log.p=TRUE)
  .nl_logdiffexp(a,b)
}

#' Censored nonlinear Gaussian regression
#'
#' Fits nonlinear regression without substituting arbitrary values for left-,
#' right- or interval-censored observations. Censoring contributions are entered
#' through the appropriate Gaussian CDF probabilities.
#'
#' Only converged finite starts are eligible. Censored response placeholders and inactive bounds are ignored. Fitted values are latent means, not imputed observations. Row likelihoods and attempt ledgers are retained. Covariance is on the natural sigma scale; the log-sigma covariance is also returned when available.
#'
#' @param formula Nonlinear mean formula.
#' @param data Data frame.
#' @param start Named nonlinear parameter starts.
#' @param status Character vector/column with `none`, `left`, `right`, or `interval`.
#' @param lower Numeric lower censoring bound or column name.
#' @param upper Numeric upper censoring bound or column name.
#' @param sigma_start Positive initial residual SD.
#' @param control Optimizer control list.
#' @return An `nlr_censored_fit` object.
#' @references
#' Lawless, J. F. (2003). Statistical Models and Methods for Lifetime Data
#' (2nd ed.). Wiley.
#'
#' Tobin, J. (1958). Estimation of relationships for limited dependent
#' variables. Econometrica, 26, 24-36.
#' @examples
#' # Example 1: left-censored Mitscherlich yield response (synthetic data).
#' library(nlrFlow)
#' set.seed(21)
#' x <- rep(seq(0, 100, by = 10), 3)
#' y <- 8 - 5 * exp(-0.03 * x) + rnorm(length(x), 0, 0.25)
#' d <- data.frame(x = x, y = y)
#' d$status <- ifelse(d$y < 3.6, "left", "none")
#' d$lo <- NA_real_; d$up <- 3.6; d$y[d$status == "left"] <- NA_real_
#' fit <- nl_censored(y ~ Asym - delta * exp(-k * x), d,
#'                    c(Asym = 8, delta = 5, k = 0.02), "status", "lo", "up", 0.3)
#' fit$coefficients
#'
#' # Example 2: right-censored Michaelis-Menten saturation (synthetic data).
#' library(nlrFlow)
#' set.seed(22)
#' x <- rep(1:20, 3)
#' y <- 9 * x / (4 + x) + rnorm(length(x), 0, 0.3)
#' d <- data.frame(x = x, y = y)
#' d$status <- ifelse(d$y > 7.5, "right", "none")
#' d$y[d$status == "right"] <- NA_real_
#' fit <- nl_censored(y ~ Asym * x / (Km + x), d, c(Asym = 9, Km = 4),
#'                    d$status, 7.5, Inf, 0.3)
#' fit$coefficients
#'
#' # Example 3: interval-censored logistic growth (synthetic data).
#' library(nlrFlow)
#' set.seed(23)
#' x <- rep(seq(0, 30, by = 3), 4)
#' y <- 12 / (1 + exp(-0.3 * (x - 12))) + rnorm(length(x), 0, 0.4)
#' d <- data.frame(x = x, y = y)
#' d$status <- ifelse(y > 10, "interval", "none")
#' d$lo <- ifelse(d$status == "interval", 10, NA_real_)
#' d$up <- ifelse(d$status == "interval", 13, NA_real_)
#' d$y[d$status == "interval"] <- NA_real_
#' fit <- nl_censored(y ~ Asym / (1 + exp(-k * (x - xmid))), d,
#'                    c(Asym = 12, k = 0.25, xmid = 11), "status", "lo", "up", 0.4)
#' fit$coefficients
#' @export
nl_censored <- function(formula,data,start,status,lower=-Inf,upper=Inf,sigma_start=NULL,
                        control=list(maxit=5000)) {
  inp <- .nl_obs_input(formula,data,start); y <- inp$y; n <- inp$n
  st <- if(is.character(status)&&length(status)==1L&&!is.na(status)&&status%in%names(data)) as.character(data[[status]]) else as.character(status)
  if(length(st)==1L) st <- rep(st,n)
  if(length(st)!=n||anyNA(st)||any(!st%in%c("none","left","right","interval"))) stop("status must contain none/left/right/interval.",call.=FALSE)
  lo <- .nl_obs_vector(lower,data,"lower"); up <- .nl_obs_vector(upper,data,"upper")
  i <- st=="interval"
  if(any(!is.finite(y[st=="none"]))||any(!is.finite(up[st=="left"]))||any(!is.finite(lo[st=="right"]))||anyNA(lo[i])||anyNA(up[i])||any(lo[i]>=up[i])||any(lo[i]==-Inf&up[i]==Inf)) stop("Invalid censoring data or active bounds.",call.=FALSE)
  # Inactive bounds and censored response placeholders are not observations.
  z <- .nl_obs_fit(formula,data,inp$b,y,lo,up,st,sigma_start,control)
  z$status <- st; z$mechanism <- "censoring"; z$formula <- formula; z$data <- data; z$call <- match.call()
  structure(z,class="nlr_censored_fit")
}

#' Truncated nonlinear Gaussian regression
#'
#' Conditions the Gaussian nonlinear likelihood on observations being inside
#' known truncation bounds. Unlike censoring, truncated observations outside the
#' admissible region are not present in the sample.
#'
#' Observations must lie strictly within bounds. Fitted values are pre-truncation latent means, not selected-sample means. Row likelihoods and log inclusion probabilities are retained. Covariance is on the natural sigma scale; the log-sigma covariance is also returned when available.
#'
#' @param formula Nonlinear mean formula.
#' @param data Data frame containing observed responses inside the truncation range.
#' @param start Named nonlinear parameter starts.
#' @param lower Lower truncation bound, scalar/vector/column name.
#' @param upper Upper truncation bound, scalar/vector/column name.
#' @param sigma_start Positive initial residual SD.
#' @param control Optimizer control list.
#' @return An `nlr_truncated_fit` object.
#' @references
#' Amemiya, T. (1985). \emph{Advanced Econometrics}. Harvard University
#' Press.
#'
#' Johnson, N. L., Kotz, S. and Balakrishnan, N. (1994). \emph{Continuous
#' Univariate Distributions}. Vol. 1, 2nd ed. Wiley.
#'
#' Seber, G. A. F. and Wild, C. J. (1989). \emph{Nonlinear Regression}.
#' Wiley.
#' @examples
#' # Example 1: synthetic growth with lower truncation at 2
#' library(nlrFlow)
#' set.seed(81)
#' x <- rep(1:20, each = 10)
#' d <- data.frame(x = x, y = 12/(1 + exp(-.3 * (x - 10))) +
#'                   rnorm(length(x)))
#' d <- subset(d, y > 2)
#' nl_truncated(y ~ a/(1 + exp(-k * (x - tm))), d,
#'              c(a = 12, k = .3, tm = 10), 2, Inf, 1)
#' # Example 2: synthetic fertilizer response with upper truncation at 7
#' library(nlrFlow)
#' set.seed(82)
#' x <- rep(seq(0, 200, by = 10), each = 10)
#' d <- data.frame(x = x, y = 8 - 5 * exp(-.02 * x) +
#'                   rnorm(length(x), 0, .5))
#' d <- subset(d, y < 7)
#' nl_truncated(y ~ a - b * exp(-k * x), d, c(a = 8, b = 5, k = .02),
#'              -Inf, 7, .5)
#' # Example 3: synthetic light response with two-sided truncation
#' library(nlrFlow)
#' set.seed(83)
#' x <- rep(seq(0, 1000, by = 50), each = 10)
#' d <- data.frame(x = x, y = 25 * x/(200 + x) - 2 + rnorm(length(x)))
#' d <- subset(d, y > 0 & y < 18)
#' nl_truncated(y ~ a * x/(b + x) - r, d, c(a = 25, b = 200, r = 2),
#'              0, 18, 1)
#' @export
nl_truncated <- function(formula,data,start,lower=-Inf,upper=Inf,sigma_start=1,control=list(maxit=5000)) {
  inp <- .nl_obs_input(formula,data,start); y <- inp$y
  lo <- .nl_obs_vector(lower,data,"lower"); up <- .nl_obs_vector(upper,data,"upper")
  if(any(!is.finite(y))||anyNA(lo)||anyNA(up)||any(lo>=up)||any(y<=lo|y>=up)) stop("Observations must lie strictly inside valid truncation bounds.",call.=FALSE)
  .nl_obs_sigma(sigma_start)
  z <- .nl_obs_fit(formula,data,inp$b,y,lo,up,NULL,sigma_start,control)
  z$mechanism <- "truncation"; z$formula <- formula; z$data <- data; z$call <- match.call()
  z$log_inclusion_probability <- .nl_normal_interval_logprob(lo,up,z$fitted,z$sigma)
  structure(z,class="nlr_truncated_fit")
}

#' Screen local structural identifiability of a nonlinear mean function
#'
#' Evaluates the noise-free sensitivity/Jacobian matrix of the nonlinear mean on
#' a supplied design and uses singular values to detect locally aliased parameter
#' directions. This is a *local structural screen*, not a proof of global
#' structural identifiability. ODE models requiring formal differential-algebraic
#' identifiability should be checked with specialized symbolic software.
#'
#' @param formula Nonlinear formula.
#' @param data Design data used to evaluate the mean function.
#' @param parameters Named parameter vector.
#' @param rel_step Relative finite-difference step.
#' @param tol Relative singular-value rank tolerance.
#' @return An `nlr_structural_identifiability` object.
#' @references
#' Bellman, R. and Astrom, K. J. (1970). On structural identifiability.
#' \emph{Mathematical Biosciences}, 7(3--4), 329--339.
#'
#' Walter, E. (1982). \emph{Identifiability of State Space Models}.
#' Springer.
#'
#' Heinrich, M., Rosenblatt, M., Wieland, F.-G., Stigter, H. and Timmer, J.
#' (2025). On structural and practical identifiability: Current status and
#' update of results. \emph{Current Opinion in Systems Biology}, 41,
#' 100546. \doi{10.1016/j.coisb.2025.100546}
#' @examples
#' # Example 1: Gompertz mean on the okra design (locally full rank)
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' nl_structural_identify(
#'   fruit_length ~ Asym * exp(-exp(-k * (day_after_flowering - xmid))),
#'   o, c(Asym = 18, k = .4, xmid = 4))
#' # Example 2: Langmuir sorption on the clayey-soil design
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class == "Clayey")
#' nl_structural_identify(
#'   sorbed_P_mg_kg ~ qmax * K * solution_P_mg_L/(1 + K * solution_P_mg_L),
#'   s, c(qmax = 600, K = .2))
#' # Example 3: aliased product a*b (rank deficient by construction)
#' library(nlrFlow)
#' d <- data.frame(x = 1:10, y = 2 * (1:10))
#' nl_structural_identify(y ~ a * b * x, d, c(a = 1, b = 2))
#' @export
nl_structural_identify <- function(formula,data,parameters,rel_step=sqrt(.Machine$double.eps),tol=1e-8) {
  b <- unlist(parameters); J <- .nl_local_jacobian(formula,data,b,rel_step)
  g <- .nl_jacobian_geometry(J,tol)
  step_check <- .nl_step_screen(J,.nl_local_jacobian(formula,data,b,rel_step/2),tol)
  status <- if(g$rank==length(b)) "locally full numerical rank on supplied design" else "potential local parameter aliasing"
  structure(c(list(status=status,n_parameters=length(b),jacobian=J,step_check=step_check,
    scope="local structural screen; not global proof"),g),class="nlr_structural_identifiability")
}

#' Global sensitivity analysis for nonlinear model outputs
#'
#' Calculates local finite-difference sensitivities, Morris elementary effects,
#' (continuous OAT trajectories with unit-range effects), or Monte Carlo Sobol
#' first-order and total-effect indices under independent uniform inputs for an arbitrary
#' scalar deterministic model summary. Optional resampling quantifies Monte Carlo
#' error, not parameter uncertainty.
#'
#' @param model_fun Function mapping a named parameter vector to a numeric model output.
#' @param ranges Named two-column matrix/data frame of lower and upper bounds.
#' @param method `local`, `morris`, or `sobol`.
#' @param summary_fun Function reducing model output to one scalar.
#' @param n Monte Carlo sample size/number of Morris trajectories.
#' @param delta Relative step for local/Morris calculations.
#' @param seed Random seed.
#' @param B Optional Monte Carlo bootstrap resamples (0 or at least 2); not available for local derivatives.
#' @return An `nlr_sensitivity` object with method-specific indices.
#' @references
#' Morris, M. D. (1991). Factorial sampling plans for preliminary
#' computational experiments. \emph{Technometrics}, 33(2), 161--174.
#' \doi{10.1080/00401706.1991.10484804}
#'
#' Sobol, I. M. (2001). Global sensitivity indices for nonlinear
#' mathematical models and their Monte Carlo estimates. \emph{Mathematics
#' and Computers in Simulation}, 55(1--3), 271--280.
#' \doi{10.1016/S0378-4754(00)00270-6}
#'
#' Saltelli, A. et al. (2008). \emph{Global Sensitivity Analysis: The
#' Primer}. Wiley.
#' @examples
#' # Example 1: local finite-difference sensitivities of a growth curve
#' library(nlrFlow)
#' nl_sensitivity(
#'   function(p) p["A"] * (1 - exp(-p["k"] * (1:10))),
#'   matrix(c(10, 30, .05, .5), 2, 2, byrow = TRUE,
#'          dimnames = list(c("A", "k"), c("lower", "upper"))),
#'   "local")
#' # Example 2: Morris elementary effects for a Langmuir sorption summary
#' library(nlrFlow)
#' nl_sensitivity(
#'   function(p) p["qmax"] * p["K"] * (1:20) / (1 + p["K"] * (1:20)),
#'   matrix(c(300, 800, .02, .5), 2, 2, byrow = TRUE,
#'          dimnames = list(c("qmax", "K"), c("lower", "upper"))),
#'   "morris", n = 30, seed = 21)
#' # Example 3: Sobol indices for a rectangular-hyperbola light response
#' library(nlrFlow)
#' nl_sensitivity(
#'   function(p) p["Amax"] * p["alpha"] * (1:50) /
#'     (p["Amax"] + p["alpha"] * (1:50)),
#'   matrix(c(10, 50, .01, .2), 2, 2, byrow = TRUE,
#'          dimnames = list(c("Amax", "alpha"), c("lower", "upper"))),
#'   "sobol", n = 300, seed = 22)
#' @export
nl_sensitivity <- function(model_fun,ranges,method=c("local","morris","sobol"),summary_fun=mean,n=500,delta=.05,seed=20260817,B=0L) {
  method <- match.arg(method); R <- as.matrix(ranges); p <- nrow(R); nm <- rownames(R)
  if(!is.numeric(R) || ncol(R)!=2L || p<1L || any(!is.finite(R)) || is.null(nm) || anyNA(nm) || any(!nzchar(nm)) || anyDuplicated(nm) || any(R[,1]>=R[,2])) stop("ranges require unique parameter names and finite ordered bounds.",call.=FALSE)
  if(!is.function(model_fun) || !is.function(summary_fun)) stop("model_fun and summary_fun must be functions.",call.=FALSE)
  .nl_count(n,"n",2L); .nl_level(delta)
  .nl_count(B,"B",0L); if(B==1L || (method=="local" && B>0L)) stop("B must be zero or at least two for Morris/Sobol.",call.=FALSE)
  mc <- NULL; step_check <- NULL
  width <- R[,2]-R[,1]; if(any(!is.finite(width))) stop("Range widths overflowed.",call.=FALSE)
  eval1 <- function(v) {
    y <- summary_fun(model_fun(stats::setNames(v,nm)))
    if(!is.numeric(y) || length(y)!=1L || !is.finite(y)) stop("Model summary must be one finite numeric value.",call.=FALSE)
    as.numeric(y)
  }
  .nl_rng_saved <- .nl_rng_state(); on.exit(.nl_rng_restore(.nl_rng_saved),add=TRUE); set.seed(seed)
  if(method=="local") {
    x <- R[,1]+width/2; base <- eval1(x); out <- numeric(p)
    for(j in seq_len(p)) { xp <- xm <- x; xp[j] <- min(R[j,2],x[j]+delta*width[j]); xm[j] <- max(R[j,1],x[j]-delta*width[j]); out[j] <- (eval1(xp)-eval1(xm))/(xp[j]-xm[j]) }
    fine <- numeric(p)
    for(j in seq_len(p)) { xp <- xm <- x; xp[j] <- x[j]+delta*width[j]/2; xm[j] <- x[j]-delta*width[j]/2; fine[j] <- (eval1(xp)-eval1(xm))/(xp[j]-xm[j]) }
    # Refined half-step stays within the declared bounds.
    if(any(!is.finite(c(out,fine)))) stop("Nonfinite local derivative.",call.=FALSE)
    res <- data.frame(parameter=nm,sensitivity=out,elasticity=if(base!=0) out*x/base else rep(NA_real_,p))
    step_check <- data.frame(parameter=nm,refined=fine,absolute_change=abs(out-fine))
  } else if(method=="morris") {
    # Random continuous OAT trajectories on the unit cube, fixed step delta.
    # Effects are scaled to the unit range, not to the original physical units.
    EE <- matrix(NA_real_,n,p,dimnames=list(NULL,nm))
    for(i in seq_len(n)) {
      direction <- sample(c(-1,1),p,replace=TRUE); u <- stats::runif(p,0,1-delta)+ifelse(direction<0,delta,0)
      before <- eval1(R[,1]+width*u)
      for(j in sample.int(p)) {
        u[j] <- u[j]+direction[j]*delta; after <- eval1(R[,1]+width*u)
        EE[i,j] <- (after-before)/(direction[j]*delta); before <- after
      }
    }
    res <- data.frame(parameter=nm,mu=colMeans(EE),mu_star=colMeans(abs(EE)),sigma=apply(EE,2,stats::sd)); attr(res,"elementary_effects") <- EE
    est <- function(idx) { E <- EE[idx,,drop=FALSE]; cbind(mu=colMeans(E),mu_star=colMeans(abs(E)),sigma=apply(E,2,stats::sd)) }
    mc <- .nl_sensitivity_boot(n,B,est,est(seq_len(n)))
  } else {
    draw <- function() sweep(sweep(matrix(stats::runif(n*p),n,p),2,width,"*"),2,R[,1],"+")
    A <- draw(); BM <- draw(); YA <- apply(A,1,eval1); YB <- apply(BM,1,eval1)
    YAB <- matrix(NA_real_,n,p,dimnames=list(NULL,nm))
    for(j in seq_len(p)) { AB <- A; AB[,j] <- BM[,j]; YAB[,j] <- apply(AB,1,eval1) }
    est <- function(idx) .nl_sobol_indices(YA[idx],YB[idx],YAB[idx,,drop=FALSE])
    point <- est(seq_len(n)); res <- data.frame(parameter=nm,S1=point[,1],ST=point[,2])
    mc <- .nl_sensitivity_boot(n,B,est,point)
  }
  structure(list(indices=res,method=method,ranges=R,n=n,delta=delta,seed=seed,
    input_distribution=if(method=="sobol") "independent uniform inputs" else NULL,
    effect_scale=if(method=="morris") "unit-range continuous OAT trajectories" else NULL,
    step_check=step_check,monte_carlo=mc,uncertainty=if(is.null(mc)) "Monte Carlo uncertainty not estimated" else mc$scope),class="nlr_sensitivity")
}
