# 11A: scalar point interpretation using only package-defined model contracts.
.nl_interpret_unit <- function(unit, x_unit, y_unit) {
  # Match complete tokens; never substitute inside user-provided labels.
  switch(unit, X=x_unit, Y=y_unit, `1`="1",
    `1/X`=paste0("1/(",x_unit,")"),
    `Y/X`=paste0("(",y_unit,")/(",x_unit,")"),
    `Y/X^2`=paste0("(",y_unit,")/(",x_unit,")^2"),
    `Y/X^b`=paste0("(",y_unit,")/(",x_unit,")^b"),
    `Y/X^(1/n)`=paste0("(",y_unit,")/(",x_unit,")^(1/n)"),
    `Y/X^p`=paste0("(",y_unit,")/(",x_unit,")^p"),
    `log numerical scale in fixed units`=unit, `log X`=paste0("log(",x_unit,")"),
    stop("Unrecognized internal unit: ",unit,call.=FALSE))
}

.nl_interpret_landmarks <- function(model,p) {
  with(as.list(p),switch(model,
    logistic=c(half_response=xmid,inflection=xmid),
    gompertz=c(inflection=xmid,half_response=xmid-log(log(2))/k),
    richards=c(inflection=xmid-scal*log(nu),half_response=xmid-scal*{z <- nu*log(2); if(z>50) z+log1p(-exp(-z)) else log(expm1(z))}),
    chapman_richards=c(half_response=-log(-expm1(-log(2)/m))/k,inflection=if(m>1)log(m)/k else NA_real_),
    mitscherlich=c(zero_dose=0,half_increment=log(2)/k),
    michaelis_menten=c(half_saturation=Km),
    hill=c(half_increment=EC50),
    monomolecular=c(zero_origin=0,half_increment=log(2)/k),
    power=c(unit_predictor=1),
    linear_plateau=c(plateau_onset=breakpoint),
    quadratic_plateau=c(plateau_onset=-b1/(2*b2)),
    rectangular_hyperbola=c(zero_light=0,half_gross_saturation=Amax/alpha),
    nonrectangular_hyperbola=c(zero_light=0,half_gross_saturation=Amax*(1-theta/2)/alpha),
    gaussian_peak=c(peak=mu,half_height_left=mu-sigma*sqrt(2*log(2)),half_height_right=mu+sigma*sqrt(2*log(2))),
    weibull_growth=c(characteristic_scale=scal,half_response=scal*log(2)^(1/shape),inflection=if(shape>1)scal*((shape-1)/shape)^(1/shape) else NA_real_),
    von_bertalanffy=c(zero_origin=log(b)/k,inflection=(log(b)+log(3))/k,half_response=(log(b)-log(-expm1(-log(2)/3)))/k),
    emax=c(half_increment=EC50),
    exponential_decay=c(half_excess=log(2)/k),
    langmuir=c(half_saturation=1/K),
    freundlich=c(unit_concentration=1),
    van_genuchten=c(characteristic_suction_magnitude=1/alpha),
    log_logistic4=c(half_response=EC50),
    substrate_inhibition=c(peak=sqrt(Km)*sqrt(Ki)),
    brain_cousens=c(nominal_location=EC50),
    beta_yin=c(growth_start=exp(lt_e)-exp(ldtb),max_growth=exp(lt_e)-exp(ldtm),growth_end=exp(lt_e)),
    unified_richards=c(zero_origin=0,inflection=log(((W0/Asym)^(1-d)-1)/(d-1))/(kU/d^(d/(1-d)))),
    unified_gompertz=c(zero_origin=0,inflection=log(-log(W0/Asym))/(exp(1)*kU)),numeric()))
}

.nl_interpret_caution <- function(model) switch(model,
  logistic="scal is a horizontal scale, not a growth rate; 1/scal is a rate constant, not the maximum absolute slope.",
  gompertz="xmid is the inflection, at Asym/e, not the half-response time.",
  richards="xmid is generally neither the inflection nor the half-response time; nu changes both.",
  chapman_richards="m is a shape exponent; an interior inflection exists only for m > 1.",
  mitscherlich="Asym-delta is the zero-dose response; k is not a yield increment per unit fertilizer.",
  michaelis_menten="Km describes half saturation in this equation; mechanistic affinity requires independent justification.",
  hill="EC50 is halfway between bottom and top; h alone does not establish cooperativity.",
  monomolecular="y0 is the response at the specified zero origin, not necessarily the first observed value.",
  power="a depends on predictor units and equals the response at numerical x=1; b is dimensionless.",
  linear_plateau="The breakpoint is technical, not necessarily economic; the slope changes discontinuously.",
  quadratic_plateau="The stationary plateau begins at -b1/(2*b2); b2 is not the second derivative.",
  rectangular_hyperbola="Amax is gross saturation; net saturation is Amax-Rd. The low-light slope is alpha.",
  nonrectangular_hyperbola="Amax is gross saturation; net saturation is Amax-Rd. theta=1 permits a kink.",
  gaussian_peak="amplitude is height above baseline, not total peak height; sigma is a width, not residual SD.",
  weibull_growth="scal locates 1-exp(-1) of Asym, not half-response; an interior inflection requires shape>1.",
  von_bertalanffy="b is a displacement factor, not an allometric exponent; the physical curve starts at log(b)/k.",
  emax="Emax is a signed increment; the terminal response is E0+Emax.",
  exponential_decay="Half-life refers to excess above plateau, not half the total response.",
  langmuir="K is reciprocal concentration; empirical affinity is not proof of a sorption mechanism.",
  freundlich="Kf is unit-dependent; 1/n is the exponent and no finite plateau is implied.",
  van_genuchten="Water content must be a fraction; alpha is inverse suction scale, not a measured air-entry threshold.",
  log_logistic4="Positive slope means decreasing response; negative slope means increasing response.",
  substrate_inhibition="Vmax is a scale, not the attained maximum; Km is not half the inhibited peak.",
  brain_cousens="EC50 is a nominal location, not generally ED50; top is the zero-dose response, not necessarily the maximum.",
  beta_yin="t_m is the maximum-growth time, not half maximum; zero before t_b and the w_max plateau after t_e are determinate-growth definitions.",
  unified_richards="kU is maximum absolute slope divided by Asym; d=1 is excluded because it is the Gompertz limit, registered as unified_gompertz.",
  unified_gompertz="Inflection response is fixed at Asym/e; the traditional Gompertz rate constant equals exp(1)*kU.")

#' Interpret registered nonlinear model parameters
#'
#' Interprets one named scalar parameter vector in its registered equation.
#' @param model Registered model name.
#' @param parameters Finite named numeric vector in the canonical parameterization.
#' @param x_unit Predictor unit label; no unit conversion is performed.
#' @param y_unit Response unit label; van Genuchten requires "1" or "fraction" (or generic "Y").
#' @param support Optional length-two finite ordered observed predictor range in the same units.
#' @param lang Language of the `interpretation` sentence: `"en"` (default) or `"pt"`.
#' @return A list of class `nlr_parameter_interpretation`. List of canonical and alternative point parameters, model-specific cautions,
#'   and characteristic predictor locations with range flags.
#' @details Point interpretation only. Neither a fitted object nor a covariance is accepted.
#'   Alternative expressions are evaluated only from the internal registry, not user code.
#'   Range flags are marginal descriptions, not evidence of identifiability or precision.
#'   Nonfinite alternatives or locations are flagged rather than silently omitted.
#'   For van Genuchten, the landmark uses the signed convention of support when given;
#'   otherwise it is a suction magnitude. No biological mechanism is certified.
#' @references
#' Bates DM, Watts DG (1988) Nonlinear Regression Analysis and Its
#' Applications. Wiley. doi:10.1002/9780470316757. Ritz C, Baty F, Streibig
#' JC, Gerhard D (2015) Dose-Response Analysis Using R. PLoS ONE
#' 10(12):e0146021. doi:10.1371/journal.pone.0146021.
#' @examples
#' # Example 1: Richards growth parameters with units and observed support
#' library(nlrFlow)
#' nl_interpret_parameters("richards", c(Asym=20, xmid=12, scal=3, nu=2),
#'                         "day", "g", c(0, 18))
#' # Example 2: Mitscherlich fertilizer-response parameters
#' library(nlrFlow)
#' nl_interpret_parameters("mitscherlich", c(Asym=8, delta=5, k=.03),
#'                         "kg P2O5/ha", "Mg/ha", c(0, 100))
#' # Example 3: non-rectangular hyperbola, interpretation sentence in
#' # Portuguese
#' library(nlrFlow)
#' nl_interpret_parameters("nonrectangular_hyperbola",
#'                         c(Amax=20, alpha=.05, theta=.8, Rd=2),
#'                         "umol photons/m2/s", "umol CO2/m2/s", c(0, 800),
#'                         lang="pt")$interpretation
#' @export
nl_interpret_parameters <- function(model, parameters, x_unit="X", y_unit="Y", support=NULL, lang=c("en","pt")) {
  lang <- match.arg(lang)
  info <- nl_model_info(model)
  contract <- .nl_model_contracts()[[model]]
  label_ok <- function(s) is.character(s)&&length(s)==1L&&!is.na(s)&&nzchar(trimws(s))
  if(!label_ok(x_unit)||!label_ok(y_unit)) stop("Unit labels must be nonempty scalar strings.",call.=FALSE)
  if(model=="van_genuchten" && !y_unit %in% c("Y","1","fraction"))
    stop("van_genuchten response must be a fraction, not percent; convert before interpretation.",call.=FALSE)
  if(!is.numeric(parameters)||!is.null(dim(parameters))||length(parameters)!=length(info$parameters)||
     is.null(names(parameters))||anyNA(names(parameters))||anyDuplicated(names(parameters))||
     !setequal(names(parameters),info$parameters)||any(!is.finite(parameters)))
    stop("Supply exactly the finite named canonical parameters.",call.=FALSE)
  p <- parameters[info$parameters]
  if(!is.null(support)) {
    if(!is.numeric(support)||!is.null(dim(support))||length(support)!=2L||any(!is.finite(support))||support[1]>support[2])
      stop("support must be an ordered finite predictor range.",call.=FALSE)
    if(model=="van_genuchten" && support[1]<0 && support[2]>0)
      stop("Use one suction convention, not mixed signs.",call.=FALSE)
  }
  .nl_check_model_parameters(model,p,support)
  units <- function(u) vapply(u,.nl_interpret_unit,character(1),x_unit=x_unit,y_unit=y_unit,USE.NAMES=FALSE)
  canonical <- info$parameter_table
  canonical$estimate <- unname(p)
  canonical$display_unit <- units(canonical$unit)
  alt <- NULL
  if(length(contract$forward)) {
    env <- list2env(as.list(p),parent=baseenv())
    vals <- vapply(contract$forward,function(expr) suppressWarnings(eval(parse(text=expr),envir=env)),numeric(1))
    alt <- data.frame(parameter=names(vals),estimate=unname(vals),unit=unname(unlist(contract$alternative_units[names(vals)])),row.names=NULL)
    alt$display_unit <- units(alt$unit)
    alt$status <- ifelse(is.finite(alt$estimate),"finite","nonfinite")
  }
  landmarks <- .nl_interpret_landmarks(model,p)
  if(model=="van_genuchten"&&!is.null(support)&&support[1]<0) {
    landmarks <- -landmarks; names(landmarks) <- "characteristic_signed_head"
  }
  status <- rep("support_not_supplied",length(landmarks))
  if(!is.null(support)) status <- ifelse(landmarks>=support[1]&landmarks<=support[2],"inside_range","outside_range")
  status[!is.finite(landmarks)] <- "undefined_or_nonfinite"
  locations <- data.frame(characteristic=names(landmarks),predictor=unname(landmarks),unit=x_unit,status=status,row.names=NULL)
  canonical$estimand <- canonical$meaning
  canonical$scale <- canonical$display_unit
  locations$extrapolation <- locations$status=="outside_range"
  interpretation <- if(lang=="pt") paste0(
    "Interpretacao pontual do modelo ",model,": cada parametro e nomeado com seu estimando e escala; ",
    sum(locations$extrapolation)," local(is) caracteristico(s) fora do suporte observado (extrapolacao). ",
    "Suporte e admissibilidade nao estabelecem identificabilidade, incerteza, causalidade nem validade biologica; ",
    "use nl_identify() no ajuste e intervalos de perfil/bootstrap para a incerteza.")
  else paste0(
    "Point interpretation of model ",model,": each parameter is named with its estimand and scale; ",
    sum(locations$extrapolation)," characteristic location(s) outside the observed support (extrapolation). ",
    "Support and admissibility do not establish identifiability, uncertainty, causality or biological validity; ",
    "use nl_identify() on the fit and profile/bootstrap intervals for uncertainty.")
  structure(list(model=model,equation=info$equation,canonical=canonical,interpretation=interpretation,lang=lang,alternative_name=contract$alternative,
       alternative=alt,locations=locations,support=support,model_caution=.nl_interpret_caution(model),
       contract_limitation=contract$limitation,teaching_note=info$notes,
       inference="Point interpretation only; support and admissibility do not establish identifiability, uncertainty, causality or biological validity."), class=c("nlr_parameter_interpretation","list"))
}
