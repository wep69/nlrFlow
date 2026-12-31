# 04B: registered scientific point admissibility, not optimizer constraints.
.nl_checked_models <- function() names(.nl_registry())

.nl_model_domain <- function(model,x) {
  if (is.null(model) || !model %in% .nl_checked_models()) return(invisible(TRUE))
  if (!is.numeric(x) || !length(x) || !is.null(dim(x)) || any(is.infinite(x)))
    stop("Registered model requires a numeric predictor without infinite values.",call.=FALSE)
  signed <- c("logistic","gompertz","richards","gaussian_peak","van_genuchten","von_bertalanffy")
  if (!model %in% signed && any(x<0,na.rm=TRUE))
    stop("Negative predictor outside the registered ",model," domain.",call.=FALSE)
  if (model=="power" && any(x<=0,na.rm=TRUE))
    stop("Power model requires a strictly positive predictor.",call.=FALSE)
  invisible(TRUE)
}

.nl_check_model_parameters <- function(model,par,x=NULL) {
  if (is.null(model) || !model %in% .nl_checked_models()) return(invisible(TRUE))
  nm <- .nl_registry()[[model]]$parameters
  if (!is.numeric(par) || !is.null(dim(par)) || anyDuplicated(names(par)) || !setequal(nm,names(par)) || any(!is.finite(par[nm])))
    stop("Cannot verify registered-model parameter admissibility for ",model,".",call.=FALSE)
  if (!is.null(x)) .nl_model_domain(model,x)
  q <- as.list(par[nm]); valid <- with(q,switch(model,
    logistic=Asym>0 && scal>0,
    gompertz=Asym>0 && k>0,
    richards=Asym>0 && scal>0 && nu>0,
    chapman_richards=Asym>0 && k>0 && m>0,
    mitscherlich=Asym>0 && delta>0 && k>0,
    michaelis_menten=Vmax>0 && Km>0,
    hill=top>bottom && EC50>0 && h>0,
    monomolecular=Asym>y0 && k>0,
    power=a>0,
    linear_plateau=slope>0 && breakpoint>=0,
    quadratic_plateau=b1>0 && b2<0,
    rectangular_hyperbola=Amax>0 && alpha>0 && Rd>=0,
    nonrectangular_hyperbola=Amax>0 && alpha>0 && Rd>=0 && theta>=0 && theta<=1,
    gaussian_peak=amplitude>0 && sigma>0,
    weibull_growth=Asym>0 && scal>0 && shape>0,
    von_bertalanffy=Asym>0 && b>0 && k>0 && (is.null(x) || all(x>=log(b)/k,na.rm=TRUE)),
    emax=EC50>0 && Emax!=0,
    exponential_decay=amplitude>0 && k>0,
    langmuir=qmax>0 && K>0,
    freundlich=Kf>0 && n>0,
    van_genuchten=theta_r>=0 && theta_s>theta_r && theta_s<=1 && alpha>0 && n>1,
    log_logistic4=top>bottom && EC50>0 && slope!=0,
    substrate_inhibition=Vmax>0 && Km>0 && Ki>0,
    brain_cousens=top>bottom && EC50>0 && slope>1 && f>=0,
    beta_yin=w_max>0 && ldtb>ldtm,
    unified_richards=Asym>W0 && W0>0 && kU>0 && d>0 && d!=1,
    unified_gompertz=Asym>W0 && W0>0 && kU>0))
  if (!isTRUE(valid)) stop("Inadmissible parameters for registered ",model,
    ": ",.nl_model_domain_note(model),call.=FALSE)
  invisible(TRUE)
}

.nl_check_registered_fit <- function(object) {
  pred <- object$metadata$model_predictor
  if (is.null(pred) || is.null(object$model) || !object$model %in% .nl_checked_models()) return(object)
  .nl_model_domain(object$model,object$data[[pred]])
  cf <- tryCatch(stats::coef(object$fit),error=function(e) NULL)
  # Parameter models with group-specific coefficients need their own adapter.
  # Fail closed rather than testing only a subset or an average.
  if (!is.null(dim(cf)) || !setequal(names(cf),.nl_registry()[[object$model]]$parameters))
    stop("Admissibility adapter unavailable for this registered model/backend parameter structure; use an explicit formula with scientifically justified checks.",call.=FALSE)
  .nl_check_model_parameters(object$model,cf,object$data[[pred]])
  keep <- !is.na(object$data[[pred]])
  if(any(keep)) {
    yy <- .nl_rhs_eval(object$formula,object$data[keep,,drop=FALSE],cf)
    if(!is.numeric(yy)||length(yy)!=sum(keep)||any(!is.finite(yy)))
      stop("Registered model has nonfinite or misaligned fitted curve on predictor support.",call.=FALSE)
  }
  object$metadata$model_admissibility <- "checked_point_estimate"
  object
}

# The domain note is derived from the same contract used in model_info.
.nl_model_domain_note <- function(model) {
  z <- .nl_model_contracts()[[model]]
  if(is.null(z)) return("Unknown registered model.")
  paste(z$predictor_domain,z$recommended_parameters,z$limitation,sep="; ")
}

.nl_model_specific_notes <- function(model) switch(model,
  richards=c(xmid="Location, not generally inflection; x_inf = xmid - scal*log(nu)",nu="Positive shape parameter"),
  brain_cousens=c(EC50="Nominal location; not an effective half-response dose if f differs from zero",top="Zero-dose response, not necessarily the peak",slope="Positive descending steepness (>1 for this registered form)"),
  substrate_inhibition=c(Vmax="Response scale, not attained peak; peak at sqrt(Km*Ki)",Km="Saturation scale in the uninhibited limit"),
  quadratic_plateau=c(b1="Positive linear coefficient",b2="Negative curvature for a maximizing plateau"),
  van_genuchten=c(alpha="Inverse suction scale, in reciprocal predictor units",n="Hydraulic shape (>1)"),
  freundlich=c(n="Positive inverse-exponent parameter; no finite saturation"),
  beta_yin=c(lt_e="Log end-of-growth time; exp(lt_e) is t_e",ldtm="Log(t_e-t_m); t_m is maximum growth, not half maximum",ldtb="Log(t_e-t_b) in this registration; t_b is growth start"),
  unified_richards=c(kU="Maximum absolute slope divided by Asym, comparable across unified models",d="Shape; d=1 is the Gompertz limit and is excluded"),
  unified_gompertz=c(kU="Maximum absolute slope divided by Asym; traditional Gompertz k equals exp(1)*kU"),
  gaussian_peak=c(sigma="Positive width; inflections at mu plus/minus sigma"),
  character())
