#' Linear contrasts of nonlinear parameters
#'
#' Computes user-specified linear and smooth nonlinear contrasts. Local numerical checks use three step sizes and extrapolated one-sided slopes with a roundoff allowance; passing is not proof of differentiability. Frequentist fits use the estimated variance-covariance matrix; `brms` fits use posterior draws and posterior probabilities.
#' Frequentist contrasts require full-rank recorded NLS and use approximate Wald t intervals; zero standard errors have undefined test statistics. Posterior contrasts require separate sampling diagnostics.
#'
#' @param object An `nlrfit`.
#' @param L Numeric contrast vector or matrix with columns matching coefficient names; NULL for functional contrasts.
#' @param covariance Covariance type from vcov.nlrfit.
#' @param cluster Explicit cluster column for CR covariance without declared design.
#' @param null Scalar or vector of null values.
#' @param adjust P-value adjustment method; pointwise intervals remain separate from Bonferroni simultaneous intervals.
#' @param joint Request an approximate full-rank joint Wald F test.
#' @param functional Optional deterministic differentiable function of named coefficients.
#' @param gradient Optional named Jacobian function, checked numerically.
#' @param design_confirmed Explicit confirmation of correct mean specification and independent declared units for a supported simple design.
#' @param level Confidence level.
#' @return A data frame of frequentist contrast estimates/SEs/Wald intervals and p-values, or posterior contrast summaries for `brms` fits.
#' @references
#' Hothorn, T., Bretz, F. and Westfall, P. (2008). Simultaneous inference in
#' general parametric models. Biometrical Journal, 50, 346-363.
#'
#' Oehlert, G. W. (1992). A note on the delta method. American Statistician,
#' 46, 27-29.
#' @examples
#' # Example 1: asymptote of the okra Gompertz curve (linear contrast).
#' library(nlrFlow)
#' f <- nl_fit(data = nl_data("okra_growth_means"), model = "gompertz",
#'             response = "fruit_length", predictor = "day_after_flowering", engine = "nls")
#' nl_contrast(f, c(Asym = 1, k = 0, xmid = 0))
#'
#' # Example 2: Mitscherlich yield gain over the intercept (difference contrast).
#' library(nlrFlow)
#' f <- nl_fit(data = subset(nl_data("soil_fertility_p"), soil_class == "Loamy"),
#'             model = "mitscherlich", response = "grain_yield_Mg_ha",
#'             predictor = "P2O5_kg_ha", engine = "nls")
#' nl_contrast(f, c(Asym = 1, delta = -1, k = 0))
#'
#' # Example 3: initial infiltration slope Vmax/Km (functional contrast).
#' library(nlrFlow)
#' f <- nl_fit(data = subset(nl_data("soil_infiltration"), management == "NoTill"),
#'             model = "michaelis_menten", response = "cumulative_infiltration_mm",
#'             predictor = "time_min", engine = "nls")
#' nl_contrast(f, functional = function(p) p[["Vmax"]] / p[["Km"]])
#' @export
nl_contrast <- function(object,L=NULL,level=.95,covariance="model",cluster=NULL,null=0,adjust="none",joint=FALSE,functional=NULL,gradient=NULL,design_confirmed=FALSE) {
  .nl_level(level); .nl_validate_nlrfit(object)
  if(!is.logical(design_confirmed)||length(design_confirmed)!=1L||is.na(design_confirmed)) stop("design_confirmed must be TRUE or FALSE.",call.=FALSE)
  if(inherits(object,"nlrfit") && identical(object$engine,"brms")) {
    if(!identical(covariance,"model")||!is.null(cluster)||!identical(null,0)||!identical(adjust,"none")||!identical(joint,FALSE)||!is.null(functional)||!is.null(gradient)||design_confirmed) stop("New frequentist contrast options are not supported for brms.",call.=FALSE)
  if(!is.numeric(L) || !length(L) || any(!is.finite(L))) stop("Contrast must be finite and numeric.",call.=FALSE)
  vector_names <- if(is.null(dim(L))) names(L) else NULL
  if(is.null(dim(L))) {
    L <- matrix(L,nrow=1)
    if(length(vector_names)) colnames(L) <- vector_names
  }
  if(!is.null(colnames(L)) && (anyNA(colnames(L)) || any(!nzchar(colnames(L))) || anyDuplicated(colnames(L)))) stop("Contrast names must be unique and nonempty.",call.=FALSE)
    .nl_require("brms","Bayesian nonlinear contrasts")
    D <- as.matrix(object$fit)
    if(is.null(colnames(L))) stop("For brms fits, L must have column names matching posterior draw columns (for example b_Asym_Intercept).",call.=FALSE)
    miss <- setdiff(colnames(L),colnames(D)); if(length(miss)) stop("Contrast columns absent from posterior draws: ",paste(miss,collapse=", "),call.=FALSE)
    C <- D[,colnames(L),drop=FALSE] %*% t(L)
    if(!nrow(C) || any(!is.finite(C))) stop("Invalid posterior contrast draws.",call.=FALSE)
    alpha <- 1-level
    return(data.frame(contrast=seq_len(nrow(L)),estimate=apply(C,2,stats::median),lower=apply(C,2,stats::quantile,probs=alpha/2),upper=apply(C,2,stats::quantile,probs=1-alpha/2),posterior_probability_gt0=colMeans(C>0),method="posterior"))
  }
  cv <- .nl_covariance_report(object,covariance,cluster,design_confirmed=design_confirmed)
  cf <- .nl_coef(object)
  if(is.null(functional)) {
    if(!is.null(gradient)) stop("gradient requires functional.",call.=FALSE)
    J <- .nl_contrast_matrix(L,cf); est <- drop(J %*% cf)
  } else {
    if(!is.null(L)) stop("Supply L or functional, not both.",call.=FALSE)
    z <- .nl_contrast_function(functional,cf,gradient); J <- z$J; est <- z$estimate
  }
  .nl_wald_contrast(est,J,cv,level,null,adjust,joint)
}

#' Compare nested curve specifications
#'
#' Compares a reduced and full curve model and can perform an LRT only when nesting is explicitly confirmed. Bayesian comparisons must call nl_bayes_compare directly with an explicit independent-unit declaration.
#' @param reduced Reduced `nlrfit`.
#' @param full Full `nlrfit`; NULL for paired curve contrasts within reduced.
#' @param newdata Data frame of mean covariates for target curve. Unclassed integer
#'   and double vectors are compatible; other covariate classes and factor levels
#'   must match the fitted data. Values must remain in observed marginal support;
#'   declared treatment levels must have been observed.
#' @param reference Matching data frame for reference curve.
#' @param level Confidence level for paired contrasts.
#' @param covariance Covariance type for paired contrasts.
#' @param cluster Explicit cluster column when no design is declared.
#' @param adjust P-value adjustment for paired contrasts.
#' @param joint Request full-rank joint Wald test on the specified grid.
#' @param design_confirmed Explicit confirmation for supported declared designs.
#' @param nested Logical confirmation of mathematical nesting.
#' @return For two fits, a list with comparison, optional LRT and note. For paired predictions from one fit, a list with contrasts, grid_target, grid_reference, joint_test and note. The latter is a finite-grid mean difference, not a likelihood-ratio test.
#' @references
#' Bates, D. M. and Watts, D. G. (1988). Nonlinear Regression Analysis and Its
#' Applications. Wiley.
#'
#' Hothorn, T., Bretz, F. and Westfall, P. (2008). Simultaneous inference in
#' general parametric models. Biometrical Journal, 50, 346-363.
#' @examples
#' # Example 1: growth, finite-grid contrast between times within one fit.
#' library(nlrFlow)
#' d <- data.frame(x = 1:25)
#' d$y <- 12 / (1 + exp(-0.3 * (d$x - 10))) + 0.05 * sin(d$x)
#' f <- nl_fit(y ~ a / (1 + exp(-k * (x - tm))), d, list(a = 11, k = 0.25, tm = 9),
#'             engine = "nls")
#' nl_curve_test(f, newdata = data.frame(x = c(10, 15)),
#'               reference = data.frame(x = c(5, 10)))
#'
#' # Example 2: fertility, nested saturation curves with and without a baseline.
#' library(nlrFlow)
#' x <- rep(1:20, 2)
#' d <- data.frame(x = x, y = 8 * x / (4 + x) + 0.3 + 0.05 * cos(seq_along(x)))
#' f0 <- nl_fit(y ~ a * x / (b + x), d, list(a = 8, b = 3), engine = "nls")
#' f1 <- nl_fit(y ~ a * x / (b + x) + c0, d, list(a = 8, b = 3, c0 = 0.1), engine = "nls")
#' nl_curve_test(f0, f1, nested = TRUE)
#'
#' # Example 3: infiltration, paired mean differences with Bonferroni adjustment.
#' library(nlrFlow)
#' d <- data.frame(x = 1:30)
#' d$y <- 120 * (1 - exp(-0.08 * d$x)) + 0.2 * sin(d$x)
#' f <- nl_fit(y ~ a * (1 - exp(-k * x)), d, list(a = 110, k = 0.07), engine = "nls")
#' nl_curve_test(f, newdata = data.frame(x = c(10, 20)),
#'               reference = data.frame(x = c(3, 7)), adjust = "bonferroni")
#' @export
nl_curve_test <- function(reduced,full=NULL,nested=FALSE,newdata=NULL,reference=NULL,level=.95,covariance="model",cluster=NULL,adjust="holm",joint=FALSE,design_confirmed=FALSE) {
  if(!is.null(newdata)||!is.null(reference)) {
    if(!is.null(full)||!identical(nested,FALSE)||is.null(newdata)||is.null(reference)) stop("Paired curve comparison requires one common fit and both covariate data frames.",call.=FALSE)
    .nl_curve_pair_data(reduced,newdata,reference)
    fun <- function(b) .nl_prediction_draw(reduced,newdata,b)-.nl_prediction_draw(reduced,reference,b)
    z <- nl_contrast(reduced,level=level,covariance=covariance,cluster=cluster,adjust=adjust,joint=joint,functional=fun,design_confirmed=design_confirmed)
    return(list(contrasts=z,grid_target=newdata,grid_reference=reference,joint_test=attr(z,"joint_test"),note="Finite paired grid, mean differences from one common fit; not a continuous band or causal effect."))
  }
  if(is.null(full)||!identical(level,.95)||!identical(covariance,"model")||!is.null(cluster)||!identical(adjust,"holm")||!identical(joint,FALSE)||!identical(design_confirmed,FALSE)) stop("Legacy comparison requires two fits and no paired-contrast options.",call.=FALSE)
  bayes <- all(vapply(list(reduced,full),function(z) inherits(z,"nlrfit") && identical(z$engine,"brms"),logical(1)))
  if(bayes) stop("Use nl_bayes_compare(..., independent_rows=TRUE) after confirming independent predictive units; no Bayesian likelihood-ratio test is performed.",call.=FALSE)
  list(comparison=nl_compare(list(reduced=reduced,full=full)),lrt=if(isTRUE(nested))nl_lrt(reduced,full,TRUE) else NULL,note=if(!nested)"No LRT performed because nesting was not explicitly confirmed." else NULL)
}
#' Derive biological quantities from a fitted curve
#'
#' Computes numerically stable first and second derivatives, absolute and relative growth rates, inflection location, maximum absolute growth rate, t50, and area under the fitted curve. Bootstrap uncertainty can be propagated for frequentist fits; `brms` fits propagate posterior expected-response draws.
#' @param object An `nlrfit`.
#' @param predictor Predictor name; inferred when possible.
#' @param grid Optional numeric grid.
#' @param quantities Requested quantities. Optional `ED10`, `ED25`, `ED50`, `ED75`, `ED90`, `critical`, `growth_exact`, `plateau`, `AUC_integral`, `agronomic`, `economic`, and `peak`; see the registered-model scope in details.
#' @param boot Optional `nlrboot` for uncertainty propagation.
#' @param level Confidence/credible level used for propagated uncertainty.
#' @param nsim Number of posterior expected-response draws for a `brms` fit.
#' @param ... Additional arguments passed to `brms::posterior_epred()` for Bayesian fits, such as `re_formula`.
#' @param derive_control Named list: target (critical response), product_price (positive), input_cost (nonnegative). Named-only argument.
#' @param uncertainty Optional local delta intervals for smooth registered ED levels and AUC_integral only; default retains existing bootstrap/posterior behavior.
#' @param covariance Coefficient covariance for delta inference.
#' @param cluster Independent cluster column for CR covariance.
#' @return An `nlrderived` object with curve-level and summary quantities, crossing locations, and counts of defined uncertainty draws where applicable.
#' @details `t50` is the unique crossing of the midpoint of the response range on the requested grid, not necessarily half an asymptote. `inflection` is NA if no unique interior sign-changing inflection is identified; all detected locations are stored in `inflections`. ED levels are fractions of the zero-to-infinite response transition (Hill, Emax, LL4 and Brain-Cousens). Critical is an absolute response target, with multiple roots or flat intervals returned in estimand_details and no unique scalar. growth_exact covers six growth families; plateau covers linear and quadratic plateau; AUC_integral uses adaptive quadrature. Agronomic and economic optima are restricted to eight increasing concave families, with the earliest maximizing dose and the entire maximizing interval recorded. Economic margin excludes other costs. Extended quantities require a registered NLS fit with verified sample; the grid defaults to its estimation support. Peak coordinates are restricted to grid support (Gaussian, quadratic plateau, substrate inhibition, Brain-Cousens). RGR is defined only for positive responses. Bootstrap percentile intervals are conditional on defined draws; undefined parent estimates have no interval. Inspect `n_defined`, `n_draws`, `n_attempted`, `parent_status`, boundary/tie counts and `bootstrap_details$attempts`. Economic prices and support are fixed; coverage for nonregular optima is not established. Numerical crossings depend on grid resolution. Covariates are held at their first-row values. Optional delta intervals are limited to smooth interior ED and smooth AUC_integral estimands; they are pointwise and not calibrated.
#' @references
#' Ritz C, Baty F, Streibig JC, Gerhard D (2015) Dose-Response Analysis Using
#' R. PLoS ONE 10(12):e0146021. doi:10.1371/journal.pone.0146021. Bates DM,
#' Watts DG (1988) Nonlinear Regression Analysis and Its Applications. Wiley.
#' doi:10.1002/9780470316757.
#' @examples
#' # Example 1: Richards growth curve, default derived quantities
#' library(nlrFlow)
#' f <- nl_fit(data=nl_data("okra_growth_means"), model="richards",
#'             response="fruit_length", predictor="day_after_flowering",
#'             engine="nls")
#' nl_derive(f)
#' # Example 2: Mitscherlich fertilizer response on loamy soil
#' library(nlrFlow)
#' f <- nl_fit(data=subset(nl_data("soil_fertility_p"), soil_class=="Loamy"),
#'             model="mitscherlich", response="grain_yield_Mg_ha",
#'             predictor="P2O5_kg_ha", engine="nls")
#' nl_derive(f)
#' # Example 3: critical level, economic optimum and integrated AUC on
#' # simulated Michaelis-Menten data with known truth
#' library(nlrFlow)
#' x <- seq(0, 20, length.out=50)
#' d <- data.frame(x=x, y=10*x/(2+x) + .02*sin(x))
#' f <- nl_fit(data=d, model="michaelis_menten", response="y", predictor="x",
#'             start=list(Vmax=10, Km=2), engine="nls")
#' nl_derive(f, quantities=c("critical", "economic", "AUC_integral"),
#'           derive_control=list(target=5, product_price=2, input_cost=1))
#' @export
nl_derive <- function(object,predictor=NULL,grid=NULL,quantities=c("AGR","RGR","inflection","AGRmax","t50","AUC"),boot=NULL,level=.95,nsim=1000,...,derive_control=list(),uncertainty=c("default","delta"),covariance="model",cluster=NULL) {
  uncertainty <- match.arg(uncertainty); covariance <- match.arg(covariance,.nl_covariance_types())
  if(uncertainty!="delta" && (covariance!="model"||!is.null(cluster))) stop("Covariance options require delta uncertainty.",call.=FALSE)
  allowed <- c("AGR","RGR","inflection","AGRmax","t50","AUC","peak",paste0("ED",c(10,25,50,75,90)),"critical","growth_exact","plateau","AUC_integral","agronomic","economic")
  if(!inherits(object,"nlrfit")) stop("object must be an nlrfit.",call.=FALSE)
  if(!is.character(quantities)||!length(quantities)||anyNA(quantities)) stop("quantities must be a nonempty character vector.",call.=FALSE)
  quantities <- unique(quantities)
  derive_control <- .nl_derived_control(derive_control,quantities)
  if (length(level)!=1L || !is.finite(level) || level<=0 || level>=1) stop("level must be between zero and one.",call.=FALSE)
  bad <- setdiff(quantities,allowed); if(length(bad)) stop("Unknown derived quantities: ",paste(bad,collapse=", "),call.=FALSE)
  is_bayes <- inherits(object,"nlrfit") && identical(object$engine,"brms")
  if(uncertainty=="delta" && (is_bayes||!is.null(boot)||length(list(...))||any(!quantities%in%c(paste0("ED",c(10,25,50,75,90)),"AUC_integral")))) stop("Delta derived uncertainty requires only smooth ED or AUC_integral quantities, no bootstrap or posterior.",call.=FALSE)
  if(is_bayes && !is.null(boot)) stop("Bayesian derived uncertainty uses posterior draws; do not supply boot=.",call.=FALSE)
  if(is.null(predictor)) {
    if(is_bayes) stop("Specify predictor= explicitly for a brms-backed nonlinear model.",call.=FALSE)
    vars <- .nl_predictor_names(object$formula)
    vars <- vars[vars %in% names(object$data)]
    num <- vars[vapply(object$data[vars],is.numeric,logical(1))]
    predictor <- if(length(num)) num[1] else NULL
  }
  if(is.null(predictor) || length(predictor)!=1L || is.na(predictor) || !predictor %in% names(object$data)) stop("Specify a valid numeric predictor.",call.=FALSE)
  x0 <- object$data[[predictor]]; if(!is.numeric(x0)) stop("predictor must be numeric.",call.=FALSE)
  exact_model <- if (!is_bayes && identical(predictor,object$metadata$model_predictor) &&
                     !is.null(object$model) && object$model %in% .nl_checked_models()) object$model else NULL
  extended <- intersect(quantities,c(paste0("ED",c(10,25,50,75,90)),"critical","growth_exact","plateau","AUC_integral","agronomic","economic"))
  if("peak" %in% quantities && identical(exact_model,"brain_cousens")) extended <- c(extended,"peak")
  if(length(extended)) {
    if(is.null(exact_model) || !object$engine %in% c("nls","nlsLM","multistart") || !inherits(object$fit,"nls") || !is.null(object$metadata$engine_adapter))
      stop("Extended estimands require a registered built-in NLS fit with verified sample.",call.=FALSE)
    sample <- .nl_require_sample(object); x0 <- x0[sample$used_rows]
    canonical <- .nl_model_formula(exact_model,.nl_response_name(object$formula),predictor)
    if(!identical(object$formula[[3L]],canonical[[3L]])) stop("Registered formula differs from current estimand contract; refit the model.",call.=FALSE)
    if(any(grepl("^ED",extended)) && !exact_model %in% .nl_ed_models()) stop("ED levels require Hill, Emax, log-logistic4 or Brain-Cousens.",call.=FALSE)
    if("growth_exact" %in% extended && !exact_model %in% .nl_growth_models()) stop("growth_exact requires a supported growth family.",call.=FALSE)
    if("plateau" %in% extended && !exact_model %in% c("linear_plateau","quadratic_plateau")) stop("plateau requires a registered plateau family.",call.=FALSE)
    if(any(c("agronomic","economic") %in% extended) && !exact_model %in% .nl_economic_models()) stop("Dose optimization requires a supported increasing concave family.",call.=FALSE)
  }
  if(is.null(grid)) grid <- seq(min(x0,na.rm=TRUE),max(x0,na.rm=TRUE),length.out=300)
  grid <- sort(unique(as.numeric(grid))); if(length(grid)<5L || any(!is.finite(grid)) || !is.finite(diff(range(grid)))) stop("grid must contain at least five finite unique values with finite span.",call.=FALSE)
  nd <- object$data[rep(1,length(grid)),,drop=FALSE]; nd[[predictor]] <- grid
  if ("peak" %in% quantities && (is.null(exact_model) || !exact_model %in% c("gaussian_peak","quadratic_plateau","substrate_inhibition","brain_cousens")))
    stop("peak requires a registered Gaussian, quadratic plateau, substrate inhibition or Brain-Cousens fit.",call.=FALSE)
  summary_keys <- unique(c("inflection","AGRmax","t_AGRmax","t50","AUC","ED50","peak_x","peak_y",.nl_derived_keys(extended)))
  calc_one <- function(y,par=NULL) {
    if (length(y)!=length(grid)) stop("Prediction length differs from the derivation grid.",call.=FALSE)
    if (!is.null(exact_model) && !is.null(par)) .nl_check_model_parameters(exact_model,par,grid)
    z <- .nl_grid_geometry(y,grid,exact_model,par)
    z$summary <- z$summary[summary_keys]; names(z$summary) <- summary_keys
    z$estimand_details <- list()
    if(length(extended)) {
      if(any(!is.finite(y))) stop("Extended estimands require finite predictions.",call.=FALSE)
      d <- .nl_extended_estimands(exact_model,par,grid,extended,derive_control)
      z$summary[names(d$summary)] <- d$summary
      z$estimand_details <- d$details
      if("ED50" %in% extended) z$ed50_crossings <- d$details$ED50$roots
    }
    z
  }
  summarize_draws <- function(M) {
    # Intervals are conditional on the estimand being defined; expose denominator.
    qs <- function(x,p) if(sum(is.finite(x))>=2L) unname(stats::quantile(x[is.finite(x)],p)) else NA_real_
    data.frame(lower=apply(M,2,qs,p=(1-level)/2),upper=apply(M,2,qs,p=1-(1-level)/2),
               n_defined=colSums(is.finite(M)),n_draws=nrow(M),row.names=NULL)
  }
  select_summary <- function(tab) {
    tab <- tab[tab$quantity %in% .nl_derived_keys(quantities),,drop=FALSE]
    .nl_annotate_estimands(tab, range(grid),
      extrapolated=any(grid<min(x0,na.rm=TRUE)|grid>max(x0,na.rm=TRUE)))
  }

  alpha <- 1-level
  if(is_bayes) {
    .nl_require("brms","Bayesian derived quantities")
    # Posterior draws are seeded for reproducibility but must not leak into the
    # caller's random stream.
    .nl_rng_saved <- .nl_rng_state(); on.exit(.nl_rng_restore(.nl_rng_saved), add = TRUE)
    set.seed(20260817)
    draws <- brms::posterior_epred(object$fit,newdata=nd,ndraws=nsim,...)
    if(length(dim(draws))!=2L) stop("Only univariate posterior expected-response draws are supported by nl_derive().",call.=FALSE)
    central_y <- apply(draws,2,stats::median,na.rm=TRUE); z <- calc_one(central_y)
    M <- t(vapply(seq_len(nrow(draws)),function(i) calc_one(draws[i,])$summary,numeric(length(summary_keys))))
    colnames(M) <- names(z$summary)
    summary <- cbind(data.frame(quantity=colnames(M),estimate=apply(M,2,function(v) if(any(is.finite(v))) stats::median(v[is.finite(v)]) else NA_real_),method="posterior",row.names=NULL),summarize_draws(M))
    z$curve$.lower <- apply(draws,2,stats::quantile,probs=alpha/2,na.rm=TRUE)
    z$curve$.upper <- apply(draws,2,stats::quantile,probs=1-alpha/2,na.rm=TRUE)
    summary <- select_summary(summary)
    return(structure(list(curve=z$curve,summary=summary,predictor=predictor,quantities=quantities,parent_fit_id=object$provenance$fit_id,boot=NULL,posterior_draws=nrow(draws),inflections=z$inflections,half_crossings=z$half_crossings,ed50_crossings=z$ed50_crossings,estimand_details=z$estimand_details,support=range(grid),derive_control=derive_control),class="nlrderived"))
  }

  y <- as.numeric(predict(object,newdata=nd)); z <- calc_one(y,if(!is.null(exact_model)) .nl_coef(object) else NULL)
  summary <- data.frame(quantity=names(z$summary),estimate=unname(z$summary),row.names=NULL)
  bootstrap_details <- NULL
  if(!is.null(boot)) {
    B <- .nl_boot_draws(object,boot)
    keys <- intersect(summary_keys,.nl_derived_keys(quantities))
    if(length(keys)) {
      # Retain original replicate numbers, including failures and undefined quantities.
      M <- matrix(NA_real_,boot$R,length(keys),dimnames=list(NULL,keys))
      ledger <- vector("list",boot$R); solutions <- vector("list",boot$R)
      accepted <- which(boot$converged)
      for(k in seq_len(boot$R)) {
        rec <- data.frame(replicate=k,quantity=keys,value=NA_real_,status="refit_failed",reason=boot$failure_reason[k],maximizer_lower=NA_real_,maximizer_upper=NA_real_,stringsAsFactors=FALSE)
        if(boot$converged[k]) {
          par <- B[match(k,accepted),]; if(is.null(names(par))) names(par) <- colnames(B)
          zz <- tryCatch({
            yy <- .nl_prediction_draw(object,nd,par)
            if(any(!is.finite(yy))) stop("Nonfinite derived prediction.")
            calc_one(yy,par)
          },error=function(e)e)
          if(inherits(zz,"error")) {rec$status <- "evaluation_failed";rec$reason <- conditionMessage(zz)} else {
            rec$reason <- ""; solutions[[k]] <- list(extended=zz$estimand_details,inflections=zz$inflections,half_crossings=zz$half_crossings,ed50_crossings=zz$ed50_crossings)
            for(j in seq_along(keys)) {
              a <- .nl_derived_draw_status(zz,keys[j])
              rec$value[j] <- a$value;rec$status[j] <- a$status
              rec$maximizer_lower[j] <- a$maximizer_lower;rec$maximizer_upper[j] <- a$maximizer_upper
            }
            M[k,] <- rec$value
          }
        } else rec$status <- boot$attempts$status[k]
        ledger[[k]] <- rec
      }
      ledger <- do.call(rbind,ledger)
      summary <- select_summary(summary)
      limits <- lapply(summary$quantity,function(key) .nl_boot_interval(M[,key],summary$estimate[match(key,summary$quantity)],level,"percentile"))
      tab <- do.call(rbind,lapply(limits,as.data.frame,stringsAsFactors=FALSE))
      # Keep the legacy n_draws denominator (accepted fits), while explicitly
      # reporting total attempts and estimands that are actually defined.
      tab$n_defined <- tab$n_valid;tab$n_valid <- NULL;tab$n_draws <- nrow(B)
      summary <- cbind(summary,tab)
      summary$n_attempted <- boot$R
      summary$n_undefined_accepted <- nrow(B)-summary$n_defined
      summary$defined_fraction_attempted <- summary$n_defined/boot$R
      summary$conditional_on_defined <- summary$n_defined<boot$R
      summary$n_boundary <- vapply(summary$quantity,function(key) sum(ledger$quantity==key & ledger$status=="boundary"),integer(1))
      summary$n_tied <- vapply(summary$quantity,function(key) sum(ledger$quantity==key & ledger$status=="interval_earliest"),integer(1))
      summary$parent_status <- vapply(summary$quantity,function(key) .nl_derived_draw_status(z,key)$status,character(1))
      summary$method <- paste0("bootstrap-",boot$type)
      if(any(summary$conditional_on_defined)) warning("Derived intervals are conditional on defined estimands; inspect bootstrap_details.",call.=FALSE)
      if(any(summary$tail_resolution_low,na.rm=TRUE)) warning("Derived bootstrap tail resolution is low.",call.=FALSE)
      bootstrap_details <- list(attempts=ledger,solutions=solutions,quantile_type=7L,level=level,
         interpretation="descriptive conditional percentile intervals; nonregular optima, ties and multiple roots do not have established coverage; fixed support and prices",
         scientific_validation="not_established")
    } else bootstrap_details <- list(attempts=data.frame(),interpretation="No scalar quantities requested.",scientific_validation="not_established")
  }
  summary <- select_summary(summary)
  if(uncertainty=="delta") {
    if(is.null(exact_model)||exact_model%in%c("brain_cousens","linear_plateau","quadratic_plateau","nonrectangular_hyperbola")) stop("No smooth derived delta adapter for this family.",call.=FALSE)
    if(any(grid<min(x0)|grid>max(x0))) stop("Derived delta requires estimation support.",call.=FALSE)
    cv <- .nl_covariance_report(object,covariance,cluster)
    fun <- function(b) {
      d <- .nl_extended_estimands(exact_model,b,grid,quantities,derive_control)$summary
      for(k in intersect(names(d),paste0("ED",c(10,25,50,75,90)))) if(!is.finite(d[k])||d[k]<=min(grid)||d[k]>=max(grid)) stop("ED must be unique and strictly interior to support.",call.=FALSE)
      d[summary$quantity]
    }
    g <- .nl_contrast_function(fun,.nl_coef(object))
    q <- .nl_delta_limits(g$estimate,g$J,cv,level)
    summary$se <- q$se; summary$lower <- q$lower; summary$upper <- q$upper; summary$method <- "delta-linearization"
    attr(summary,"uncertainty") <- list(covariance=covariance,reference_df=cv$reference_df,level=level,zero_local_variance=q$zero_local_variance,scientific_validation="not_established")
  }
  curve <- z$curve
  if(!"AGR" %in% quantities) curve$AGR <- NULL
  if(!"RGR" %in% quantities) curve$RGR <- NULL
  structure(list(curve=curve,summary=summary,predictor=predictor,quantities=quantities,parent_fit_id=object$provenance$fit_id,boot=boot,inflections=z$inflections,half_crossings=z$half_crossings,ed50_crossings=z$ed50_crossings,estimand_details=z$estimand_details,support=range(grid),extrapolated=any(grid<min(x0,na.rm=TRUE)|grid>max(x0,na.rm=TRUE)),derive_control=derive_control,bootstrap_details=bootstrap_details),class="nlrderived")
}
