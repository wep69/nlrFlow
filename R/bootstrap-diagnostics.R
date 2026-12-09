#' Bootstrap nonlinear regression
#'
#' Implements case, residual, parametric, wild, and cluster bootstrap while preserving the original model specification and recording failed refits.
#' @param object An `nlrfit`.
#' @param R Number of bootstrap replicates.
#' @param type Bootstrap type.
#' @param cluster Cluster column for cluster bootstrap.
#' @param seed Random seed.
#' @param error_model For weighted residual, parametric or wild bootstrap, explicitly select `inverse_variance` to assume weights proportional to inverse error variance.
#' @param keep_resamples Retain actual row indices, root identifiers, error draws and simulated errors for each generated replicate (increases memory use).
#' @param strata Character column names defining fixed strata (stratified or hierarchical sampling).
#' @param hierarchy Ordered list of 2 to 5 unit-column vectors, outermost first. All stages are assumed random; leaf rows stay intact.
#' @param design_confirmed Explicit confirmation of exchangeable declared resampling units for the restricted design adapter.
#' @param wild_distribution Rademacher, Mammen or Webb multiplier distribution (wild methods only).
#' @param leverage Local row leverage correction: none, HC2 or HC3. Not a cluster CR2/CR3 correction.
#' @param time Numeric, Date or POSIXct time column in strictly increasing regular order.
#' @param block_length Fixed or expected block length; NULL uses rounded cube root of n as a heuristic.
#' @param dependence_confirmed Explicit confirmation of independent clusters or a single weakly stationary standardized error series.
#' @return An `nlrboot` object with coefficient draws, convergence status, and metadata.
#' @examples
#' f <- nl_fit(data=nl_data("okra_growth_means"),model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_boot(f,R=20,type="case",seed=1)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Loamy"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_boot(f,R=20,type="residual",seed=2)
#' f <- nl_fit(data=subset(nl_data("soil_infiltration"),management=="NoTill"),model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls"); nl_boot(f,R=20,type="parametric",seed=3)
#' @details Refitting requires a current fit specification, confirmed convergence, and aligned estimation rows. Failure reasons are recorded for invalid replicates. Only converged fixed-effect NLS-compatible fits are supported. Cluster resampling preserves entire independent clusters and never changes labels. Stratified and hierarchical sampling record distinct unit occurrence keys. Declared DIC/factorial uses treatment strata; DBC, split plots, repeated and multisite preserve whole units only, subject to explicit confirmation and structural checks. No mixed models or design-exact inference. Residual and parametric resampling assume independent errors with constant standardized variance; wild uses optional Rademacher, Mammen or Webb multipliers and local HC2/HC3 residual correction; temporal methods resample standardized errors at fixed predictors. Failed replicates are retained as missing rows. Version 5 records per-attempt status, warnings (captured, not emitted), rank, hashes, RNG context and optional resampling plans. Legacy bootstrap objects must be regenerated; intervals remain conditional on accepted draws.
#' @export
nl_boot <- function(object,R=999,type=c("case","residual","parametric","cluster","wild","stratified","hierarchical","wild_cluster","moving_block","circular_block","stationary"),cluster=NULL,seed=20260817,error_model=c("auto","inverse_variance"),keep_resamples=FALSE,strata=NULL,hierarchy=NULL,design_confirmed=FALSE,wild_distribution=c("rademacher","mammen","webb"),leverage=c("none","HC2","HC3"),time=NULL,block_length=NULL,dependence_confirmed=FALSE) {
  if(!is.logical(keep_resamples)||length(keep_resamples)!=1L||is.na(keep_resamples)) stop("keep_resamples must be a scalar logical.",call.=FALSE)
  .nl_with_seed(seed, {
    type <- match.arg(type); error_model <- match.arg(error_model)
    .nl_count(R,"R",1L); R <- as.integer(R)
    wild_distribution <- match.arg(wild_distribution); leverage <- match.arg(leverage)
    sampling <- .nl_sampling_spec(object,type,if(type=="wild_cluster") NULL else cluster,strata,hierarchy,design_confirmed)
    if(!is.null(sampling)&&(type!="cluster"||design_confirmed)&&any(sampling$top_counts<10L)) warning("Few independent top units per stratum; bootstrap precision may be poor.",call.=FALSE)
    pre <- .nl_boot_preflight(object,type,error_model,allow_design=!is.null(object$design)&&!is.null(sampling))
    dat <- object$data; n <- nrow(dat); cf <- .nl_coef(object)
    resp <- .nl_response_column(object)
    cl <- if(type=="cluster") { if(is.null(object$design)) .nl_cluster_ids(dat,cluster) else sampling$keys[[1L]] } else NULL
    dependent <- .nl_dependent_spec(object,type,cluster,wild_distribution,leverage,time,block_length,dependence_confirmed,pre)
    err <- pre$error
    rng <- list(kind=RNGkind(),R_version=R.version.string,initial_state_sha256=.nl_boot_hash(.nl_rng_state()),seed=seed)
    out <- matrix(NA_real_,R,length(cf),dimnames=list(NULL,names(cf)))
    ok <- logical(R); failure_reason <- rep(NA_character_,R)
    attempts <- data.frame(replicate=seq_len(R),status=rep("not_run",R),n_rows=NA_integer_,
      n_unique_rows=NA_integer_,n_top_instances=NA_integer_,n_unique_top_units=NA_integer_,rank=NA_integer_,weighted_rss=NA_real_,
      rows_sha256=NA_character_,weights_sha256=NA_character_,noise_sha256=NA_character_,
      response_sha256=NA_character_,unit_instances_sha256=NA_character_,child_fit_id=NA_character_,warnings=rep("",R),stringsAsFactors=FALSE)
    resamples <- if(keep_resamples) vector("list",R) else NULL
    for(b in seq_len(R)) {
      warnings <- character(); status <- "generation_failed"
      z <- tryCatch(withCallingHandlers({
        plan <- if(!is.null(dependent)) .nl_dependent_plan(dat,resp,err,dependent) else if(is.null(sampling)) .nl_boot_plan(dat,resp,type,err,cl) else .nl_structured_plan(dat,sampling)
        rows <- plan$rows; d <- plan$data
        attempts$n_rows[b] <- length(rows); attempts$n_unique_rows[b] <- length(unique(rows))
        attempts$rows_sha256[b] <- .nl_boot_hash(rows)
        attempts$weights_sha256[b] <- .nl_boot_hash(pre$weights[rows])
        attempts$noise_sha256[b] <- .nl_boot_hash(plan$noise)
        attempts$response_sha256[b] <- .nl_boot_hash(d[[resp]])
        if(!is.null(plan$unit_instances)) {
          attempts$n_top_instances[b] <- length(unique(plan$unit_instances$unit_1))
          attempts$n_unique_top_units[b] <- length(unique(plan$unit_instances$source_unit_1))
        }
        attempts$unit_instances_sha256[b] <- .nl_boot_hash(plan$unit_instances)
        if(keep_resamples) resamples[[b]] <- list(rows=rows,root_row_id=object$provenance$lineage$root_row_id[rows],draw=plan$draw,noise=plan$noise,unit_instances=plan$unit_instances)
        status <- "refit_failed"
        child <- .nl_refit(object,d,rows=rows,response_changed=type %in% c("residual","parametric","wild","wild_cluster","moving_block","circular_block","stationary"),allow_design=!is.null(object$design))
        status <- "invalid_result"
        cc <- .nl_coef(child)
        if(!identical(names(cc),names(cf)) || any(!is.finite(cc))) stop("Invalid coefficient vector.",call.=FALSE)
        s <- .nl_require_sample(child)
        if(!identical(child$provenance$source_rows,rows)||!identical(child$provenance$parent_fit_id,object$provenance$fit_id)||
           !.nl_equal_numeric(s$rows$weight,pre$weights[rows])) stop("Refit lineage or weights disagree.",call.=FALSE)
        rank <- .nl_boot_rank(child,length(rows),length(cf))
        attempts$rank[b] <- rank; attempts$weighted_rss[b] <- sum(s$rows$weighted_residual^2)
        attempts$child_fit_id[b] <- child$provenance$fit_id
        if(rank!=length(cf)||length(rows)<=length(cf)||!is.finite(attempts$weighted_rss[b])) stop("Refit rank or residual degrees of freedom invalid.",call.=FALSE)
        cc
      },warning=function(w) {warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")}),error=function(e)e)
      attempts$warnings[b] <- paste(unique(warnings),collapse=" | ")
      if(inherits(z,"error")) { failure_reason[b] <- conditionMessage(z); attempts$status[b] <- status; next }
      out[b,] <- z; ok[b] <- TRUE; attempts$status[b] <- "accepted"
    }
    assumptions <- switch(type,case="exchangeable independent row pairs",residual="independent exchangeable standardized errors; fixed predictors",parametric="independent Gaussian errors; fixed predictors; plug-in variance",cluster="exchangeable independent whole clusters; fixed-effect NLS only",wild="independent row multipliers; legacy raw residuals")
    if(!is.null(sampling)) assumptions <- sampling$assumptions
    if(!is.null(dependent)) assumptions <- dependent$assumptions
    ans <- structure(list(coefficients=out,converged=ok,failure_reason=failure_reason,R=R,
      type=type,seed=seed,object=object,cluster_ids=cl,error_model=error_model,sampling_spec=sampling,dependent_spec=dependent,
      n_attempted=R,n_valid=sum(ok),failure_rate=mean(!ok),contract_version=5L,parent_fit_id=object$provenance$fit_id,
      parent_sample_sha256=.nl_boot_hash(object$provenance$sample),attempts=attempts,resamples=resamples,
      rng=rng,assumptions=assumptions,error_scale=if(is.null(err)) NULL else err$sigma,
      scientific_validation="not_established"),class="nlrboot")
    ans$payload_sha256 <- .nl_boot_hash(.nl_boot_payload(ans))
    ans
  })
}
#' Predict from nonlinear models with uncertainty
#'
#' Produces point predictions and approximate confidence or prediction intervals using parameter simulation, or bootstrap intervals when a bootstrap object is supplied.
#' @param object An `nlrfit`.
#' @param newdata Prediction data.
#' @param interval `none`, `confidence`, or `prediction`.
#' @param level Interval level.
#' @param nsim Number of parameter simulations.
#' @param boot Optional `nlrboot` for bootstrap prediction intervals.
#' @param seed Simulation seed.
#' @param ... Additional prediction arguments passed to `brms::posterior_epred()` or `brms::posterior_predict()` for Bayesian fits, such as `re_formula`.
#' @param band Pointwise intervals or an approximate simultaneous mean band over the supplied finite grid.
#' @param error_model Explicit inverse-variance assumption for weighted prediction intervals.
#' @param prediction_weights Positive inverse-variance weights for new observations, in the original weight scale.
#' @param method Classical parameter simulation (default) or local delta intervals.
#' @param covariance Coefficient covariance: model, HC0-HC3 or CR0-CR1.
#' @param cluster Independent cluster column for CR covariance.
#' @param simultaneous_method For simultaneous bands, auto, bonferroni, scheffe or simulation. Delta auto uses Bonferroni.
#' @param transform Identity or log scale for positive delta mean intervals.
#' @param new_variance Explicit positive plug-in future error variance, scalar or row-aligned; independent Gaussian errors assumed.
#' @param allow_extrapolation Allow marginal numeric extrapolation with a warning.
#' @param design_confirmed Explicit confirmation for the restricted 05B mean design adapter.
#' @param mixed_target Explicit mixed prediction target: zero, marginal, conditional, or SAEM-only conditional_mean.
#' @param quadrature_order One-dimensional Gaussian quadrature order for NLME marginal means (3 to 23).
#' @param mixed_confirmed Confirm finite response moments under the Gaussian random-effect model for marginal integration.
#' @return A data frame with fitted values and interval bounds; uncertainty metadata is stored in an attribute.
#' @details NLME explicit targets distinguish zero random effects, integrated Gaussian mean, and existing-group plug-in predictions; mean delta intervals condition on variance components. SAEM targets use stored predictions on aligned original data only. Classical uncertainty is restricted to converged fixed-effect NLS-compatible fits or restricted GNLS delta confidence intervals for the mean (pointwise or finite-grid Bonferroni only). Parameter simulation is approximate; intervals are conditional on valid draws. Prediction adds independent Gaussian errors with plug-in residual scale. Simultaneous confidence bands use a maximum standardized deviation on the supplied grid, not a continuum guarantee. Delta intervals support pointwise and finite-grid Bonferroni or classical Scheffe mean bands. Positive mean targets may use log-scale delta intervals. HC future prediction needs an explicit future variance; cluster and declared-design future prediction remain blocked. Marginal extrapolation is flagged, not joint support validation.
#' @examples
#' f <- nl_fit(data=nl_data("okra_growth_means"),model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_predict(f,interval="confidence",nsim=100)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Loamy"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_predict(f,interval="prediction",nsim=100)
#' f <- nl_fit(data=subset(nl_data("soil_infiltration"),management=="NoTill"),model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls"); nl_predict(f,interval="confidence",nsim=100)
#' @export
nl_predict <- function(object,newdata=NULL,interval=c("none","confidence","prediction"),level=.95,nsim=1000,boot=NULL,seed=20260817,...,band=c("pointwise","simultaneous"),error_model=c("auto","inverse_variance"),prediction_weights=NULL,method=c("simulation","delta"),covariance="model",cluster=NULL,simultaneous_method=c("auto","bonferroni","scheffe","simulation"),transform=c("identity","log"),new_variance=NULL,allow_extrapolation=TRUE,design_confirmed=FALSE,mixed_target=NULL,quadrature_order=11L,mixed_confirmed=FALSE) {
  .nl_with_seed(seed, {
    interval <- match.arg(interval); band <- match.arg(band); error_model <- match.arg(error_model)
    method <- match.arg(method); covariance <- match.arg(covariance,.nl_covariance_types())
    simultaneous_method <- match.arg(simultaneous_method); transform <- match.arg(transform)
    for(flag in list(allow_extrapolation,design_confirmed)) if(!is.logical(flag)||length(flag)!=1L||is.na(flag)) stop("Invalid logical prediction option.",call.=FALSE)
    .nl_level(level); .nl_count(nsim,"nsim",2L)
    .nl_validate_nlrfit(object)
    dat <- newdata %||% object$data; alpha <- 1-level
    if(!is.data.frame(dat) || !nrow(dat)) stop("Prediction data must be a nonempty data frame.",call.=FALSE)
    if(band=="simultaneous" && interval!="confidence") stop("Simultaneous bands are available only for mean confidence intervals.",call.=FALSE)
    if(band=="pointwise" && simultaneous_method!="auto") stop("simultaneous_method requires simultaneous band.",call.=FALSE)
    if(interval!="prediction" && (!is.null(prediction_weights)||!is.null(new_variance))) stop("Future variance options require prediction intervals.",call.=FALSE)
    if(interval=="none" && (method!="simulation"||covariance!="model"||!is.null(cluster)||transform!="identity"||design_confirmed||!is.null(boot))) stop("Uncertainty options require intervals.",call.=FALSE)
    if(any(c(".fitted",".lower",".upper",".se_mean",".se_target")%in%names(dat))) stop("Prediction data use reserved output names.",call.=FALSE)
    if(object$engine%in%c("nlme","saemix")) {
      if(is.null(mixed_target)) stop("Specify mixed_target explicitly: zero, marginal or conditional.",call.=FALSE)
      target <- match.arg(mixed_target,if(object$engine=="saemix") c("zero","marginal","conditional","conditional_mean") else c("zero","marginal","conditional"))
      if(length(list(...))||!is.null(boot)||covariance!="model"||!is.null(cluster)||design_confirmed||transform!="identity"||error_model!="auto"||
        !is.null(new_variance)||!is.null(prediction_weights)||!simultaneous_method%in%c("auto","bonferroni")||
        !is.logical(mixed_confirmed)||length(mixed_confirmed)!=1L||is.na(mixed_confirmed)) stop("Unsupported mixed prediction option.",call.=FALSE)
      if(object$engine=="saemix") return(.nl_saem_predict(object,dat,target,interval))
      return(.nl_mixed_predict(object,dat,target,quadrature_order,mixed_confirmed,interval,level,method,band,allow_extrapolation))
    }
    if(!is.null(mixed_target)||!identical(quadrature_order,11L)||!identical(mixed_confirmed,FALSE)) stop("Mixed prediction options require NLME or SAEM.",call.=FALSE)
    if(identical(object$engine,"brms")) {
      if(!is.null(boot) || band!="pointwise" || !is.null(prediction_weights) || method!="simulation" || covariance!="model" || !is.null(cluster) || transform!="identity" || !is.null(new_variance) || design_confirmed || !allow_extrapolation) stop("Unsupported Bayesian prediction option.",call.=FALSE)
      .nl_require("brms","Bayesian posterior prediction")
      draws <- if(interval=="prediction") brms::posterior_predict(object$fit,newdata=dat,ndraws=nsim,...) else brms::posterior_epred(object$fit,newdata=dat,ndraws=nsim,...)
      if(length(dim(draws))!=2L || ncol(draws)!=nrow(dat) || any(!is.finite(draws))) stop("Only finite univariate posterior predictions are supported.",call.=FALSE)
      ans <- data.frame(dat,.fitted=apply(draws,2,stats::median),check.names=FALSE)
      attr(ans,"parent_fit_id") <- object$provenance$fit_id
      if(interval=="none") return(ans)
      ans$.lower <- apply(draws,2,stats::quantile,probs=alpha/2)
      ans$.upper <- apply(draws,2,stats::quantile,probs=1-alpha/2)
      attr(ans,"uncertainty") <- list(method=if(interval=="prediction") "posterior-predictive" else "posterior-expected",band=band,level=level,n_valid=nrow(draws))
      return(ans)
    }
    if(object$engine%in%c("robust","quantile")) {
      if(interval!="none"||length(list(...))||error_model!="auto"||!allow_extrapolation) stop("Specialized estimator supports point predictions only; uncertainty and support adapters pending.",call.=FALSE)
      pred <- predict(object,newdata=dat)
      ans <- data.frame(dat,.fitted=pred,check.names=FALSE)
      attr(ans,"parent_fit_id") <- object$provenance$fit_id
      attr(ans,"estimand") <- list(target=object$metadata$target,tau=object$metadata$tau,convergence=object$fit_status$state,scientific_validation="not_established")
      response <- .nl_response_name(object$formula)
      if(object$engine=="quantile"&&response%in%names(dat)) {
        attr(ans,"quantile_scores") <- c(.nl_quantile_scores(dat[[response]],pred,object$metadata$tau),list(scope="supplied rows; independent validation not established"))
      }
      return(ans)
    }
    pred <- as.numeric(predict(object,newdata=dat,...))
    if(length(pred)!=nrow(dat) || any(!is.finite(pred))) stop("Non-finite or misaligned predictions.",call.=FALSE)
    ans <- data.frame(dat,.fitted=pred,check.names=FALSE)
    attr(ans,"parent_fit_id") <- object$provenance$fit_id
    if(interval=="none") return(ans)
    if(identical(object$engine,"gnls")) {
      if(interval!="confidence"||method!="delta"||!is.null(boot)||design_confirmed||length(list(...))||
         error_model!="auto"||!is.null(new_variance)||!is.null(prediction_weights)||
         !simultaneous_method%in%c("auto","bonferroni")) stop("GNLS supports plug-in delta mean confidence intervals only (pointwise or Bonferroni).",call.=FALSE)
      cv <- .nl_gnls_report(object,covariance,cluster)
      outside <- .nl_prediction_support(object,dat,allow_extrapolation,sample=object$provenance$sample)
      b <- .nl_coef(object)
      if(!.nl_equal_numeric(as.numeric(.nl_rhs_eval(object$formula,dat,b)),pred)) stop("GNLS prediction and mean formula disagree.",call.=FALSE)
      J <- .nl_local_jacobian(object$formula,dat,b,1e-6)
      lim <- .nl_delta_limits(pred,J,cv,level,if(band=="simultaneous") "bonferroni" else "pointwise",transform=transform)
      ans$.lower <- lim$lower; ans$.upper <- lim$upper; ans$.se_mean <- lim$mean_se; ans$.se_target <- lim$se
      attr(ans,"uncertainty") <- list(method="GNLS plug-in delta",interval=interval,band=band,level=level,extrapolated_rows=which(outside),scientific_validation="not_established")
      return(ans)
    }
    if(method=="simulation" && !design_confirmed && (is.null(boot)||is.null(object$design))) .nl_nls_uncertainty(object)
    if(length(list(...))) stop("Additional prediction arguments are not supported for classical uncertainty.",call.=FALSE)
    if(interval=="prediction" && !is.null(boot) && boot$type %in% c("cluster","stratified","hierarchical","wild_cluster","moving_block","circular_block","stationary"))
      stop("Prediction with a structured bootstrap requires a cluster-specific new-observation error adapter.",call.=FALSE)
    if(interval=="prediction" && !is.null(boot) && boot$type=="wild" && is.null(new_variance)) stop("Wild bootstrap prediction requires explicit future variance.",call.=FALSE)
    ref <- .nl_prediction_draw(object,dat,.nl_coef(object))
    if(any(!is.finite(ref)) || !isTRUE(all.equal(ref,pred,tolerance=1e-7)))
      stop("Formula evaluation does not reproduce backend predictions; uncertainty adapter unavailable.",call.=FALSE)
    outside <- .nl_prediction_support(object,dat,allow_extrapolation)
    if(!is.null(boot) && (method!="simulation"||covariance!="model"||!is.null(cluster)||design_confirmed)) stop("Bootstrap cannot be combined with delta or alternative covariance/design options.",call.=FALSE)
    if(method=="simulation" && (transform!="identity"||!simultaneous_method%in%c("auto","simulation"))) stop("Simulation uses empirical quantiles or maximum deviations; delta adjustment/transform unavailable.",call.=FALSE)
    if(method=="delta" && simultaneous_method=="simulation") stop("Select simulation method for simulated bands.",call.=FALSE)
    cv <- if(is.null(boot)||interval=="prediction") .nl_covariance_report(object,covariance,cluster,design_confirmed) else NULL
    future <- if(interval=="prediction") .nl_future_variance(object,dat,newdata,cv,error_model,prediction_weights,new_variance) else NULL
    if(method=="delta") {
      .nl_response_column(object)
      adjust <- if(band=="pointwise") "pointwise" else if(simultaneous_method=="auto") "bonferroni" else simultaneous_method
      if(adjust=="scheffe" && covariance!="model") stop("Scheffe linearization requires model covariance.",call.=FALSE)
      g <- .nl_contrast_function(function(b) .nl_prediction_draw(object,dat,b),.nl_coef(object))
      q <- .nl_delta_limits(pred,g$J,cv,level,adjust,if(is.null(future)) NULL else future$variance,transform)
      ans$.lower <- q$lower; ans$.upper <- q$upper; ans$.se_mean <- q$mean_se; ans$.se_target <- q$se
      attr(ans,"uncertainty") <- list(method="delta-linearization",interval=interval,band=band,level=level,covariance=covariance,reference_df=cv$reference_df,adjustment=adjust,critical=q$critical,transform=transform,future=future,zero_local_variance=q$zero_local_variance,extrapolated_rows=which(outside),support="marginal only",design_policy=cv$design_policy,scientific_validation="not_established")
      return(ans)
    }
    P <- if(!is.null(boot)) .nl_boot_draws(object,boot) else .nl_mvrnorm(nsim,.nl_coef(object),cv$matrix)
    attempted <- if(is.null(boot)) nrow(P) else boot$R
    draws <- matrix(NA_real_,nrow(dat),nrow(P))
    for(i in seq_len(nrow(P))) draws[,i] <- .nl_prediction_draw(object,dat,P[i,])
    keep <- apply(draws,2,function(v) all(is.finite(v)))
    draws <- draws[,keep,drop=FALSE]; .nl_draw_quality(ncol(draws),attempted)
    if(interval=="prediction") draws <- draws + matrix(stats::rnorm(length(draws)),nrow(draws))*sqrt(future$variance)
    if(any(!is.finite(draws))) stop("Nonfinite simulated response after adding future errors.",call.=FALSE)
    q <- .nl_curve_limits(draws,pred,level,band)
    ans$.lower <- q[,1]; ans$.upper <- q[,2]
    attr(ans,"uncertainty") <- list(method=if(is.null(boot)) "normal-parameter-simulation" else paste0("bootstrap-",boot$type),interval=interval,band=band,level=level,n_attempted=attempted,n_valid=ncol(draws),conditional_on_valid=TRUE,error_model=if(interval=="prediction") error_model else NULL,covariance=if(is.null(boot)) covariance else NULL,future=future,extrapolated_rows=which(outside),support="marginal only",design_policy=if(is.null(cv)) NULL else cv$design_policy,scientific_validation="not_established")
    ans
  })
}
#' Diagnose a nonlinear fit
#'
#' Computes residual summaries, residual-fit correlation, normal-score correlation, heteroscedasticity indicators, and optional autocorrelation diagnostics without reducing model adequacy to a single test.
#' @param object An `nlrfit`.
#' @param lag Maximum residual autocorrelation lag.
#' @return An `nlrdiag` object with data and warnings.
#' @examples
#' f <- nl_fit(data=nl_data("okra_growth_means"),model="richards",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_diagnose(f)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Clayey"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_diagnose(f)
#' f <- nl_fit(data=subset(nl_data("soil_infiltration"),management=="CoverCrop"),model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls"); nl_diagnose(f)
#' @details Requires verified NLS, restricted GNLS or mixed estimation rows. NLME reports native fixed/random covariance and conditional residuals; SAEM reports stored conditional residuals. GNLS also reports Pearson and whitened residuals and within-group ACF when time is regular.
#' @export
nl_diagnose <- function(object,lag=5) {
  if(inherits(object,"nlrfit") && identical(object$engine,"brms")) stop("Use nl_bayes_diagnose() and nl_ppcheck() for brms-backed models.",call.=FALSE)
  if(identical(object$engine,"gnls")) return(.nl_gnls_diagnose(object,lag))
  if(object$engine%in%c("nlme","saemix")) return(.nl_mixed_diagnose(object))
  s <- .nl_require_sample(object)
  r<-s$rows$residual;f<-s$rows$fitted;n<-length(r);sr<-r/sqrt(mean(r^2)); ord<-sort(sr); theo<-stats::qnorm((seq_len(n)-.375)/(n+.25));
  ac<-if(n>3 && identical(s$status,"full_input_nls") && is.null(object$design)) as.numeric(stats::acf(r,plot=FALSE,lag.max=min(lag,n-1))$acf[-1]) else numeric()
  slope<-tryCatch(coef(stats::lm(log(pmax(r^2,1e-12))~log(pmax(abs(f),1e-12))))[2],error=function(e) NA_real_)
  warnings<-character();if(is.finite(slope)&&abs(slope)>.5) warnings<-c(warnings,"Residual scale changes materially with fitted magnitude; consider a variance function or transformation/distributional model.");if(length(ac)&&any(abs(ac)>2/sqrt(n)))warnings<-c(warnings,"Residual autocorrelation exceeds an approximate sampling band; consider correlated errors if supported by design.")
  structure(list(residuals=r,fitted=f,row_map=s$rows,residual_type="raw response",standardized=sr,rmse=sqrt(mean(r^2)),mean_residual=mean(r),normal_score_correlation=stats::cor(ord,theo),residual_fitted_correlation=stats::cor(r,f),variance_log_slope=slope,acf=ac,warnings=warnings),class="nlrdiag")
}
#' Leave-one-out influence analysis
#'
#' Refits the model after deleting each observation and reports relative coefficient shifts and fit failures.
#' @param object An `nlrfit`.
#' @param max_cases Optional maximum number of cases for a quick diagnostic.
#' @return A data frame of case influence summaries.
#' @examples
#' f <- nl_fit(data=nl_data("okra_growth_means"),model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_influence(f)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Sandy"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_influence(f,max_cases=12)
#' f <- nl_fit(data=subset(nl_data("soil_infiltration"),management=="NoTill"),model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls"); nl_influence(f,max_cases=15)
#' @details Refitting requires a current fit specification and confirmed convergence. The source-row indices are preserved for case deletion.
#' @export
nl_influence <- function(object,max_cases=Inf) {
  if(inherits(object,"nlrfit") && identical(object$engine,"brms")) stop("Case-deletion influence is not implemented for brms-backed fits; use posterior predictive and PSIS-LOO diagnostics.",call.=FALSE)
   .nl_refit_preflight(object); dat<-object$data;n<-min(nrow(dat),max_cases);base<-.nl_coef(object);rows<-vector("list",n)
  for(i in seq_len(n)){z<-try(.nl_refit(object,dat[-i,,drop=FALSE],rows=seq_len(nrow(dat))[-i]),silent=TRUE);if(inherits(z,"try-error")){rows[[i]]<-data.frame(case=i,converged=FALSE,max_relative_shift=NA);next};cc<-coef(z); rel<-abs((cc-base[names(cc)])/pmax(abs(base[names(cc)]),1e-8));rows[[i]]<-data.frame(case=i,converged=TRUE,max_relative_shift=max(rel,na.rm=TRUE))};do.call(rbind,rows)
}
#' Assess local parameter identifiability
#'
#' Builds a finite-difference prediction Jacobian, singular values, condition index, and parameter-correlation matrix to flag weak local identifiability.
#' Limited to recorded converged NLS fits with aligned rows; returns column-scaled singular values, rank and full null basis. This is a local numerical screen. Registered formulas use analytic parameter Jacobians where available, otherwise domain-checked central differences. Boundary margins use the maximum absolute starting or fitted parameter magnitude (1 for zero scale); these are diagnostic, not inferential.
#'
#' @param object An `nlrfit`.
#' @param eps Relative finite-difference step for non-analytic paths.
#' @param profile_grid Optional named list of one or two coefficient grids for conditional Gaussian LR profiles.
#' @param profile_level Confidence level for the profile grid threshold.
#' @param tol Relative rank tolerance for the scaled Jacobian.
#' @param sigma Optional known positive residual SD for conditional Gaussian information; otherwise report the Gram matrix.
#' @return An `nlr_identifiability` object.
#' @examples
#' f <- nl_fit(data=nl_data("okra_growth_means"),model="richards",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_identify(f)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Loamy"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_identify(f)
#' f <- nl_fit(data=subset(nl_data("soil_infiltration"),management=="NoTill"),model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls"); nl_identify(f)
#' @export
nl_identify <- function(object,eps=1e-6,profile_grid=NULL,profile_level=.95,tol=1e-8,sigma=NULL) {
  .nl_nls_uncertainty(object)
  cf <- .nl_coef(object)
  pred <- object$metadata$model_predictor
  registered <- !is.null(pred) && !is.null(object$model) && identical(object$formula[[3L]], .nl_model_formula(object$model,.nl_response_name(object$formula),pred)[[3L]])
  J <- if(registered) .nl_registered_jacobian(object$model,object$data[[pred]],cf,eps) else .nl_local_jacobian(object$formula,object$data,cf,eps)
  gradient_method <- if(registered && object$model %in% .nl_analytic_models()) "analytic" else if(registered) "domain_checked_finite_difference" else "finite_difference"
  boundary <- NULL
  if(registered) {
    scale <- abs(cf); st <- unlist(object$start)[names(cf)]
    if(length(st)==length(cf) && all(is.finite(st))) scale <- pmax(scale,abs(st))
    scale[scale==0] <- 1
    boundary <- .nl_boundary_report(object$model,cf,scale)
  }
  w <- object$fit_spec$args$weights
  WJ <- J
  if(!is.null(w)) { .nl_positive_weights(w,nrow(J)); WJ <- J*sqrt(w) }
  g <- .nl_jacobian_geometry(WJ,tol)
  fine <- if(registered) .nl_registered_jacobian(object$model,object$data[[pred]],cf,eps/2) else .nl_local_jacobian(object$formula,object$data,cf,eps/2)
  if(!is.null(w)) fine <- fine*sqrt(w)
  step_check <- .nl_step_screen(WJ,fine,tol)
  info <- .nl_information_screen(WJ,sigma,tol)
  V <- tryCatch(.nl_checked_vcov(object),error=function(e) NULL)
  corpar <- if(is.null(V) || any(diag(V)<=0)) NULL else stats::cov2cor(V)
  profile <- if(is.null(profile_grid)) NULL else .nl_profile_grid(object,profile_grid,profile_level)
  structure(c(list(jacobian=J,weighted_jacobian=WJ,parameter_correlation=corpar,profile=profile,information=info,step_check=step_check,
    warning=if(g$condition_number>1e4) "Weak local identifiability likely; inspect profiles/reparameterization." else NULL,
    gradient_method=gradient_method,boundary=boundary,scope="local numerical sensitivity screen; not global proof",parent_fit_id=object$provenance$fit_id),g),class="nlr_identifiability")
}

#' Bates-Watts-style nonlinear curvature diagnostics
#'
#' Computes root-mean-square intrinsic and parameter-effects curvature through
#' `IPEC::curvIPEC`. This diagnostic assesses how strongly first-order linear
#' approximations may be distorted by the model-data geometry.
#' The legacy IPEC adapter requires unweighted full-rank NLS and constant nonfocal covariates. The local option uses all verified design rows, fixed positive relative precision weights and second derivatives at two step sizes.
#'
#' @param object An `nlrfit` object with one primary numeric predictor.
#' @param predictor Predictor name; inferred when there is exactly one numeric predictor in the nonlinear formula.
#' @param level Reference confidence level used by the curvature critical value.
#' @param ... Additional arguments passed to `IPEC::curvIPEC` only.
#' @param curvature_engine `IPEC` (legacy default) or `local` (weighted local RMS approximation).
#' @param curvature_step Relative Hessian step in scaled coordinates for local curvature.
#' @return An `nlr_curvature` object containing RMS intrinsic curvature, RMS parameter-effects curvature, the critical curvature, and the backend result.
#' @examples
#' \dontrun{
#' f <- nl_fit(data=nl_data("okra_growth_means"),model="richards",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_curvature(f)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Loamy"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_curvature(f)
#' f <- nl_fit(data=subset(nl_data("plant_physiology_light"),water_regime=="WellWatered"),model="rectangular_hyperbola",response="A_umol_CO2_m2_s",predictor="PAR_umol_m2_s",engine="nls"); nl_curvature(f)
#' }
#' @export
nl_curvature <- function(object,predictor=NULL,level=.95,...,curvature_engine=c("IPEC","local"),curvature_step=1e-3) {
  curvature_engine <- match.arg(curvature_engine); .nl_level(level)
  if(curvature_engine=="local") {
    if(!is.null(predictor)||length(list(...))) stop("Local curvature uses all verified design rows; do not supply predictor or IPEC arguments.",call.=FALSE)
    return(.nl_local_curvature(object,level,curvature_step))
  }
  .nl_require("IPEC","intrinsic and parameter-effects curvature diagnostics")
  .nl_nls_uncertainty(object); .nl_level(level)
  if(!is.null(object$fit_spec$args$weights)) stop("Curvature adapter supports unweighted NLS only.",call.=FALSE)
  resp <- .nl_response_name(object$formula)
  vars <- .nl_predictor_names(object$formula)
  if(is.null(predictor)) {
    available <- vars[vars %in% names(object$data)]
    candidates <- available[vapply(object$data[available],is.numeric,logical(1))]
    if(length(candidates)!=1L) stop("Specify predictor explicitly when the model contains more than one numeric predictor.",call.=FALSE)
    predictor <- candidates
  }
  if(!predictor %in% names(object$data) || !is.numeric(object$data[[predictor]])) stop("predictor must name a numeric column in the fitted data.",call.=FALSE)
  cf <- .nl_coef(object); pnames <- names(cf); dat0 <- object$data
  other <- intersect(setdiff(vars,c(predictor,pnames)),names(dat0))
  if(any(vapply(dat0[other],function(x) length(unique(x))>1L,logical(1)))) stop("Curvature adapter requires all other covariates to be constant.",call.=FALSE)
  if(nl_identify(object)$rank < length(cf)) stop("Curvature requires full local parameter rank.",call.=FALSE)
  fun <- function(theta,x) {
    d <- dat0[rep(1,length(x)),,drop=FALSE]
    d[[predictor]] <- as.numeric(x)
    .nl_rhs_eval(object$formula,d,stats::setNames(as.numeric(theta),pnames))
  }
  z <- IPEC::curvIPEC(fun,theta=as.numeric(cf),x=object$data[[predictor]],y=object$data[[resp]],alpha=1-level,...)
  structure(list(rms_intrinsic=z$rms.ic,rms_parameter_effects=z$rms.pec,critical_curvature=z$critical.c,
                 level=level,predictor=predictor,backend=z),class="nlr_curvature")
}
