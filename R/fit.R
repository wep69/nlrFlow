# Deterministic positive coarse profile for the Michaelis-Menten start only.
# Preserve the legacy candidate when no finite positive improvement exists.
.nl_mm_start_16c <- function(x,y,legacy) {
  pos <- x[x>0]; ys <- max(abs(y))
  if (!length(pos) || !is.finite(ys) || ys<=0) return(legacy)
  yy <- y/ys
  score <- function(v,k) {
    if (!all(is.finite(c(v,k))) || v<=0 || k<=0) return(Inf)
    pred <- (v/ys)*stats::plogis(log(x)-log(k))
    val <- mean((yy-pred)^2)
    if (is.finite(val)) val else Inf
  }
  best <- legacy; best_loss <- score(best$Vmax,best$Km)
  lo <- max(log(min(pos))-log(10),log(.Machine$double.xmin))
  hi <- min(log(max(pos))+log(10),log(.Machine$double.xmax))
  grid <- unique(c(legacy$Km,exp(seq(lo,hi,length.out=33L))))
  for (k in grid) {
    if (!is.finite(k) || k<=0) next
    b <- stats::plogis(log(x)-log(k)); bs <- max(b)
    if (!is.finite(bs) || bs<=0) next
    u <- b/bs; v <- (sum(u*yy)/sum(u^2))*ys/bs
    loss <- score(v,k)
    if (loss<best_loss) {best <- list(Vmax=v,Km=k);best_loss <- loss}
  }
  best
}

#' Generate starting values
#'
#' Creates data-informed starting values for a registered nonlinear model. The values are intended as initialization, not scientific estimates.
#' @param data Data frame.
#' @param response Response column.
#' @param predictor Predictor column.
#' @param model Registered model name.
#' @param strategy Heuristic only, adaptive single local search, random, lhs,
#'   grid, or varpro (separable weighted least squares with LHS starts).
#' @param control Named search options: iter (total starts, default 24; adaptive 1; grid 3),
#'   seed (default 20260817), radius (default 2), maxit (default 500), lower,
#'   upper (parameter bounds), weights (positive case weights), and grid_limit
#'   (maximum grid size, default 4096). Grid uses iter levels per coordinate plus the anchor, subject to the cap.
#'   Declared extensions live in the same list: `extension = "gdd"` with
#'   `temperature` (daily mean-temperature column), `base`, optional `cap` and
#'   optional `group`; or `extension = "by_group"` with `group` naming the
#'   plot/lot column for a batch of per-group starts.
#' @param diagnostics Logical; return the search report instead of the named start list.
#' @return A named list of starting values, or a search report when diagnostics is TRUE.
#'   With `extension = "by_group"` and `diagnostics = FALSE`, a named list of
#'   per-group start lists; with `extension = "gdd"`, starts on the accumulated
#'   growing-degree-day scale (the diagnostics report also returns the GDD vector).
#' @details Optional searches require finite complete data and work in the open
#'   interior of separable bounds. Coupled constraints are checked at each evaluation.
#'   Varpro solves unconstrained linear subproblems by weighted QR and rejects
#'   inadmissible solutions. It does not solve constrained linear subproblems.
#'   Returned values are initialization proposals, not inferential fits or global optima.
#'   The default heuristic for Michaelis-Menten compares the legacy anchor with a deterministic positive coarse profile, retaining the lowest finite scaled residual loss. Other heuristics are unchanged. Refits recompute starts using their own data only.
#'   The GDD extension assumes one consecutive daily record per predictor value
#'   within each group, accumulates `max(min(temperature, cap) - base, 0)` in
#'   predictor order, and never imputes missing days; duplicated days within a
#'   group are refused. The by-group extension fails closed naming the group
#'   whose start could not be generated; no plot is dropped silently. Neither
#'   extension changes the default heuristic behaviour.
#' @references
#' Yin, X., Goudriaan, J., Lantinga, E. A., Vos, J. and Spitters, H. J.
#' (2003). A flexible sigmoid function of determinate growth.
#' \emph{Annals of Botany}, 91(3), 361--371.
#'
#' Bates, D. M. and Watts, D. G. (1988). \emph{Nonlinear Regression
#' Analysis and Its Applications}. Wiley.
#'
#' Seber, G. A. F. and Wild, C. J. (1989). \emph{Nonlinear Regression}.
#' Wiley.
#' @examples
#' # Example 1: determinate beta growth start (Yin reparameterization)
#' library(nlrFlow)
#' d1 <- data.frame(day = seq(0, 90, by = 5))
#' d1$w <- 20 * (1 + (70 - pmin(d1$day, 70))/30) *
#'   pmin(pmax((d1$day - 20)/50, 0), 1)^(50/30)
#' nl_start(d1, "w", "day", "beta_yin")
#' # Example 2: GDD extension; starts on the accumulated degree-day scale
#' library(nlrFlow)
#' d2 <- data.frame(day = 1:40, tmean = rep(24, 40))
#' d2$w <- 12/(1 + exp(-(14 * (d2$day - 1) - 300)/60))
#' nl_start(d2, "w", "day", "logistic",
#'          control = list(extension = "gdd", temperature = "tmean",
#'                         base = 10),
#'          diagnostics = TRUE)$gdd[c(1, 40)]
#' # Example 3: by-group batch, one start per plot
#' library(nlrFlow)
#' d3 <- data.frame(plot = rep(c("P1", "P2"), each = 15),
#'                  day = rep(seq(0, 70, by = 5), 2))
#' d3$w <- ifelse(d3$plot == "P1", 10, 16)/(1 + exp(-(d3$day - 30)/8))
#' nl_start(d3, "w", "day", "logistic",
#'          control = list(extension = "by_group", group = "plot"))
#' @export
nl_start <- function(data, response, predictor, model,
                     strategy=c("heuristic","adaptive","random","lhs","grid","varpro"),
                     control=list(), diagnostics=FALSE) {
  strategy <- match.arg(strategy)
  if(!is.logical(diagnostics)||length(diagnostics)!=1L||is.na(diagnostics)) stop("diagnostics must be logical.",call.=FALSE)
  if(!is.list(control)) stop("control must be a list.",call.=FALSE)
  if(length(control) && (is.null(names(control))||anyNA(names(control))||anyDuplicated(names(control))))
    stop("control must be a uniquely named list.",call.=FALSE)
  ext <- .nl_parse_start_extension(control)
  if(!is.null(ext)) {
    rest <- control[setdiff(names(control),.nl_start_extension_fields())]
    if(ext$extension=="by_group") {
      if(!ext$group %in% names(data)) stop("group column '",ext$group,"' is absent from data.",call.=FALSE)
      grp <- data[[ext$group]]
      if(anyNA(grp)) stop("group column must be complete; plots are never dropped silently.",call.=FALSE)
      lev <- if(is.factor(grp)) levels(droplevels(grp)) else sort(unique(as.character(grp)))
      starts <- lapply(lev,function(g) {
        sub <- data[as.character(grp)==g,,drop=FALSE]
        tryCatch(nl_start(sub,response,predictor,model,strategy=strategy,
                          control=rest,diagnostics=diagnostics),
          error=function(e) stop("by_group start failed for group '",g,"': ",
                                 conditionMessage(e),call.=FALSE))
      })
      names(starts) <- lev
      if(diagnostics) return(list(extension="by_group",group=ext$group,groups=lev,
        starts=starts,strategy=strategy,scientific_validation="not_established"))
      return(starts)
    }
    tr <- .nl_gdd_transform(data,predictor,ext$temperature,ext$base,ext$cap,ext$group)
    out <- nl_start(tr$data,response,predictor,model,strategy=strategy,
                    control=rest,diagnostics=diagnostics)
    if(diagnostics) {
      out$extension <- "gdd"; out$temperature <- ext$temperature
      out$base <- ext$base; out$cap <- ext$cap; out$group <- ext$group
      out$gdd <- tr$gdd; out$daily_gdd <- tr$daily_gdd
      out$predictor_scale <- "accumulated growing degree days"
    }
    return(out)
  }
  if(strategy=="heuristic" && length(control)) stop("Search controls require a non-heuristic strategy.",call.=FALSE)
  info <- nl_model_info(model)
  if(!all(c(response,predictor) %in% names(data))) stop("response and predictor must be columns in data.",call.=FALSE)
  x <- data[[predictor]]; y <- data[[response]]
  .nl_model_domain(model,x)
  if(!is.numeric(y)||!is.null(dim(y))) stop("Response must be numeric.",call.=FALSE)
  ok <- is.finite(x) & is.finite(y); x <- x[ok]; y <- y[ok]
  if(length(x) < 3L) stop("At least three finite observations are required to generate starting values.",call.=FALSE)
  if (model == "van_genuchten") x <- abs(x)
  xr <- diff(range(x)); if(!is.finite(xr) || xr <= 0) stop("Predictor must span more than one finite value.",call.=FALSE)
  yr <- diff(range(y)); if(!is.finite(yr)) stop("Response range overflow.",call.=FALSE)
  ys <- max(abs(y),.Machine$double.xmin^.25); yeps <- ys*1e-6
  xs <- max(abs(x),xr,.Machine$double.xmin^.25); xeps <- xs*1e-6
  posx <- x[x > 0]; xmedpos <- if(length(posx)) stats::median(posx) else max(xr/2,xeps)
  xmin_i <- which.min(x); xmax_i <- which.max(x); ymax_i <- which.max(y)
  Asym <- max(max(y),yeps); ymin <- min(y); ymax <- max(y)
  half <- ymin + yr/2
  xmid <- x[which.min(abs(y-half))[1]]
  k0 <- 1/xr
  slope0 <- (stats::median(y[x==max(x)])-stats::median(y[x==min(x)]))/xr
  direction <- suppressWarnings(stats::cor(x,y,use="complete.obs"))
  if(!is.finite(direction)) direction <- sign(slope0)
  loglog_slope <- if(direction >= 0) -1 else 1
  rd0 <- max(0,-ymin)
  amax0 <- max(ymax + rd0, ys, yeps)
  alpha_light <- max(abs(slope0), yeps/xr)

  out <- switch(model,
    logistic = list(Asym=Asym,xmid=xmid,scal=max(xr/5,xeps)),
    gompertz = {
      k_start <- 5/xr
      list(Asym=max(Asym * 1.05, Asym + yeps), k=k_start, xmid=as.numeric(xmid))
    },
    richards = list(Asym=Asym,xmid=xmid,scal=max(xr/5,xeps),nu=1),
    chapman_richards = list(Asym=Asym,k=k0,m=1.5),
    mitscherlich = list(Asym=max(Asym,y[xmax_i]),delta=max(Asym-ymin,yeps),k=2/xr),
    michaelis_menten = .nl_mm_start_16c(x,y,list(Vmax=max(1.05*ymax,yeps),Km=max(xmedpos,xeps))),
    hill = list(bottom=ymin,top=max(ymax,ymin+yeps),EC50=max(xmedpos,xeps),h=2),
    monomolecular = list(Asym=max(Asym,y[xmin_i]+yeps),y0=y[xmin_i],k=k0),
    power = list(a=max(stats::median(abs(y)/sqrt(x)),yeps/sqrt(xs)),b=0.5),
    linear_plateau = list(intercept=y[xmin_i],slope=max(slope0,yeps/xr),breakpoint=stats::median(x)),
    quadratic_plateau = list(b0=y[xmin_i],b1=max(abs(slope0),yeps/xr),b2=-max(abs(yr)/(xr^2),yeps/(xr^2))),
    rectangular_hyperbola = list(Amax=amax0,alpha=alpha_light,Rd=rd0),
    nonrectangular_hyperbola = list(Amax=amax0,alpha=alpha_light,theta=0.85,Rd=rd0),
    gaussian_peak = list(baseline=ymin,amplitude=max(yr,yeps),mu=x[ymax_i],sigma=max(xr/5,xeps)),
    weibull_growth = list(Asym=Asym,scal=max(xmedpos,xeps),shape=1.5),
    von_bertalanffy = list(Asym=Asym,b=exp(min(log(0.8),k0*min(x)-0.1)),k=k0),
    emax = list(E0=if(direction>=0) ymin else ymax,Emax=if(direction>=0) max(yr,yeps) else -max(yr,yeps),EC50=max(xmedpos,xeps)),
    exponential_decay = list(plateau=ymin,amplitude=max(yr,yeps),k=k0),
    langmuir = list(qmax=max(1.1*ymax,yeps),K=1/max(xmedpos,xeps)),
    freundlich = list(Kf=max(stats::median(abs(y[x>0])/sqrt(x[x>0])),yeps/sqrt(xs)),n=2),
    van_genuchten = list(theta_r=min(max(ymin,0),0.998),theta_s=min(0.999,max(ymax,min(max(ymin,0),0.998)+1e-3)),alpha=1/max(xmedpos,xeps),n=1.5),
    log_logistic4 = list(bottom=ymin,top=max(ymax,ymin+yeps),EC50=max(xmedpos,xeps),slope=loglog_slope),
    substrate_inhibition = list(Vmax=max(1.1*ymax,yeps),Km=max(xmedpos/3,xeps),Ki=max(max(x,na.rm=TRUE)*2,xeps)),
    brain_cousens = list(bottom=ymin,top=max(ymax,ymin+yeps),EC50=max(xmedpos,xeps),slope=2,f=0.01*max(yr,yeps)/xr),
    beta_yin = {
      te0 <- x[which(y>=0.98*ymax)[1L]]
      if(!is.finite(te0) || te0<=min(x)) te0 <- min(x)+0.75*xr
      te0 <- max(te0,min(x)+0.25*xr)
      tm0 <- min(max(xmid,min(x)+0.15*xr),te0-0.1*xr)
      grown <- x[y>ymin+0.02*yr]
      tb0 <- if(length(grown)) max(min(x),min(grown)-stats::median(diff(sort(unique(x))))) else min(x)
      if(tb0>=tm0) tb0 <- tm0-0.1*xr
      list(w_max=max(ymax,yeps),lt_e=log(max(te0,xeps)),
           ldtm=log(te0-tm0),ldtb=log(te0-tb0))
    },
    unified_richards = {
      a0 <- max(1.05*ymax,yeps); y0 <- y[xmin_i]
      w0 <- if(is.finite(y0)&&y0>0) min(y0,0.5*a0) else 0.05*a0
      ord <- order(x); slopes <- diff(y[ord])/diff(x[ord])
      smax <- suppressWarnings(max(slopes[is.finite(slopes)],na.rm=TRUE))
      if(!is.finite(smax)||smax<=0) smax <- abs(yr)/xr
      list(Asym=a0,W0=max(w0,yeps),kU=max(smax/a0,xeps),d=2)
    },
    unified_gompertz = {
      a0 <- max(1.05*ymax,yeps); y0 <- y[xmin_i]
      w0 <- if(is.finite(y0)&&y0>0) min(y0,0.5*a0) else 0.05*a0
      ord <- order(x); slopes <- diff(y[ord])/diff(x[ord])
      smax <- suppressWarnings(max(slopes[is.finite(slopes)],na.rm=TRUE))
      if(!is.finite(smax)||smax<=0) smax <- abs(yr)/xr
      list(Asym=a0,W0=max(w0,yeps),kU=max(smax/a0,xeps))
    },
    stop("Starting-value strategy has not been implemented for model: ",model,call.=FALSE)
  )
  out <- out[info$parameters]
  .nl_check_model_parameters(model,unlist(out),data[[predictor]])
  if(strategy=="heuristic") {
    if(diagnostics) return(list(start=out,strategy=strategy,status="heuristic_only",scientific_validation="not_established"))
    return(out)
  }
  result <- .nl_search_start(data,response,predictor,model,unlist(out),strategy,control)
  if(diagnostics) result else result$start
}

#' Multistart nonlinear least-squares search
#'
#' Fits the same nonlinear formula from many starting-value combinations through
#' `nls.multstart`. A scalar `iter` performs shotgun or Latin-hypercube sampling;
#' a vector `iter` requests a parameter grid. The winning fit is selected by the
#' backend's AIC rule and is returned in the common `nlrfit` class.
#' @param formula Nonlinear model formula.
#' @param data Data frame.
#' @param start_lower Named lower bounds for starting values.
#' @param start_upper Named upper bounds for starting values.
#' @param iter Scalar number of sampled starts, or a vector defining a start grid.
#' @param lhstype Latin-hypercube strategy: `shotgun`, `random`, `improved`, `maximin`, or `genetic`.
#' @param convergence_count Number of consecutive undefeated fits before early stopping in scalar-iteration searches; use `FALSE` to evaluate all starts.
#' @param seed Random seed controlling sampled starting values.
#' @param ... Additional arguments passed to `nls.multstart::nls_multstart` and ultimately `nlsLM`.
#' @return An `nlrfit` with engine `multistart`.
#' @details Automatic refitting repeats the original multistart search with its recorded seed and options rather than switching to a single local fit. This may be computationally expensive.
#' @references
#' McKay, M. D., Beckman, R. J. and Conover, W. J. (1979). A comparison of
#' three methods for selecting values of input variables in the analysis of
#' output from a computer code. *Technometrics*, 21, 239--245.
#'
#' Bates, D. M. and Watts, D. G. (1988). *Nonlinear Regression Analysis
#' and Its Applications*. Wiley.
#' @examples
#' # Example 1: maximin Latin-hypercube starts for Gompertz fruit growth
#' library(nlrFlow)
#' d <- nl_data("okra_growth_means")
#' if (requireNamespace("nls.multstart", quietly = TRUE)) {
#'   nl_multistart(fruit_length ~ Asym * exp(-exp(-k * (day_after_flowering - xmid))),
#'                 d, c(Asym = 12, k = 0.05, xmid = 0), c(Asym = 25, k = 2, xmid = 12),
#'                 iter = 100, lhstype = "maximin", seed = 1)
#' }
#' # Example 2: improved LHS for a Mitscherlich fertilizer response
#' library(nlrFlow)
#' d <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' if (requireNamespace("nls.multstart", quietly = TRUE)) {
#'   nl_multistart(grain_yield_Mg_ha ~ Asym - delta * exp(-k * P2O5_kg_ha), d,
#'                 c(Asym = 4, delta = 0.1, k = 0.001), c(Asym = 12, delta = 10, k = 0.2),
#'                 iter = 100, lhstype = "improved", seed = 2)
#' }
#' # Example 3: a regular start grid (vector iter) for a light-response curve
#' library(nlrFlow)
#' d <- subset(nl_data("plant_physiology_light"), water_regime == "WellWatered")
#' if (requireNamespace("nls.multstart", quietly = TRUE)) {
#'   nl_multistart(A_umol_CO2_m2_s ~ Amax * alpha * PAR_umol_m2_s /
#'                   (Amax + alpha * PAR_umol_m2_s) - Rd, d,
#'                 c(Amax = 5, alpha = 0.005, Rd = 0), c(Amax = 60, alpha = 0.3, Rd = 6),
#'                 iter = c(4, 4, 4), seed = 3)
#' }
#' @export
nl_multistart <- function(formula,data,start_lower,start_upper,iter=250,lhstype=c("shotgun","random","improved","maximin","genetic"),convergence_count=100,seed=20260817,...) {
  .nl_with_seed(seed, {
  .nl_require("nls.multstart","multistart nonlinear fitting")
  lhstype <- match.arg(lhstype)
  if(is.null(names(start_lower)) || is.null(names(start_upper)) || !identical(names(start_lower),names(start_upper))) stop("start_lower and start_upper must be named vectors with identical names.",call.=FALSE)
  if(any(start_lower >= start_upper)) stop("Each start_lower value must be smaller than start_upper.",call.=FALSE)
  lhs <- if(lhstype=="shotgun") NULL else lhstype
  args <- list(formula=formula,data=data,iter=iter,start_lower=start_lower,start_upper=start_upper,supp_errors="Y",convergence_count=convergence_count)
  if(!is.null(lhs) && length(iter)==1L) args$lhstype <- lhs
  set.seed(seed)
  .nl_run_recorded(nls.multstart::nls_multstart,.nl_merge_fit_args(args,list(...)),"multistart",formula,data,start=(start_lower+start_upper)/2,metadata=list(start_lower=start_lower,start_upper=start_upper,iter=iter,lhstype=lhstype,convergence_count=convergence_count,seed=seed))
  })
}
#' Global genetic-algorithm search for nonlinear starting values
#'
#' Uses a bounded real-valued genetic algorithm to minimize residual sum of
#' squares before a local nonlinear fit. It is intended as a fallback when
#' biological heuristics and multistart searches are insufficient, not as the
#' default first step.
#' @param formula Nonlinear model formula.
#' @param data Data frame.
#' @param lower Named lower bounds for all nonlinear parameters.
#' @param upper Named upper bounds for all nonlinear parameters.
#' @param pop_size Genetic-algorithm population size.
#' @param maxiter Maximum number of generations.
#' @param run Stop after this many generations without improvement.
#' @param seed Random seed.
#' @param local_search Allow the GA backend to use its optional local optimization step.
#' @param ... Additional arguments passed to `GA::ga`.
#' @return An `nlr_global_start` list containing the recommended named start vector, objective RSS, and the backend GA object.
#' @references
#' Scrucca L (2013) GA: A Package for Genetic Algorithms in R. Journal of
#' Statistical Software 53(4):1-37. doi:10.18637/jss.v053.i04. Holland JH
#' (1975) Adaptation in Natural and Artificial Systems. University of
#' Michigan Press, Ann Arbor.
#' @examples
#' # Example 1: Gompertz-type okra curve (needs the GA package)
#' library(nlrFlow)
#' d <- nl_data("okra_growth_means")
#' \dontrun{
#' nl_global_start(fruit_length ~ Asym*exp(-exp(-k*(day_after_flowering-xmid))),
#'                 d, c(Asym=10, k=.01, xmid=-2), c(Asym=30, k=3, xmid=15),
#'                 pop_size=60, maxiter=300, run=50)
#' }
#' # Example 2: Mitscherlich fertilizer response, loamy soil (needs GA)
#' library(nlrFlow)
#' d <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy")
#' \dontrun{
#' nl_global_start(grain_yield_Mg_ha ~ Asym - delta*exp(-k*P2O5_kg_ha),
#'                 d, c(Asym=3, delta=.01, k=.0001),
#'                 c(Asym=15, delta=12, k=.5),
#'                 pop_size=60, maxiter=300, run=50)
#' }
#' # Example 3: light-response hyperbola, well-watered plants (needs GA)
#' library(nlrFlow)
#' d <- subset(nl_data("plant_physiology_light"), water_regime=="WellWatered")
#' \dontrun{
#' nl_global_start(A_umol_CO2_m2_s ~ Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s) - Rd,
#'                 d, c(Amax=1, alpha=.001, Rd=0),
#'                 c(Amax=80, alpha=.5, Rd=10),
#'                 pop_size=60, maxiter=300, run=50)
#' }
#' @export
nl_global_start <- function(formula,data,lower,upper,pop_size=100,maxiter=1000,run=100,seed=20260817,local_search=TRUE,...) {
  .nl_require("GA","global starting-value search")
  if(is.null(names(lower)) || is.null(names(upper)) || !identical(names(lower),names(upper))) stop("lower and upper must be named vectors with identical parameter names.",call.=FALSE)
  if(any(!is.finite(lower)) || any(!is.finite(upper)) || any(lower>=upper)) stop("Global-search bounds must be finite and satisfy lower < upper.",call.=FALSE)
  resp <- .nl_response_name(formula); if(!resp %in% names(data)) stop("Response column is absent from data.",call.=FALSE); y <- data[[resp]]; pnames <- names(lower)
  fitness <- function(theta) {
    names(theta) <- pnames
    pred <- try(.nl_rhs_eval(formula,data,theta),silent=TRUE)
    if(inherits(pred,"try-error") || length(pred)!=length(y) || any(!is.finite(pred))) return(-.Machine$double.xmax)
    rss <- sum((y-pred)^2,na.rm=TRUE); if(!is.finite(rss)) return(-.Machine$double.xmax); -rss
  }
  # The genetic search must not leak into the caller's random stream.
  .nl_rng_saved <- .nl_rng_state(); on.exit(.nl_rng_restore(.nl_rng_saved), add = TRUE)
  set.seed(seed)
  ga <- GA::ga(type="real-valued",fitness=fitness,lower=as.numeric(lower),upper=as.numeric(upper),names=pnames,popSize=pop_size,maxiter=maxiter,run=run,optim=local_search,monitor=FALSE,...)
  sol <- ga@solution; if(is.matrix(sol)) sol <- sol[1,,drop=TRUE]; sol <- stats::setNames(as.numeric(sol),pnames)
  structure(list(start=sol,RSS=-as.numeric(ga@fitnessValue),seed=seed,bounds=list(lower=lower,upper=upper),backend=ga),class="nlr_global_start")
}
#' Fit a nonlinear regression model
#'
#' Unified front end for base NLS, Levenberg-Marquardt, multistart NLS, generalized nonlinear least squares, robust regression, and nonlinear quantile regression. Opt-in optional engines `gslnls`, `nlsr` and `drcte` are also accepted through the same argument; they are never defaults and never substituted silently when their package is absent.
#' @param formula Nonlinear model formula. May be omitted when `model`, `response`, and `predictor` are supplied. For `engine = "drcte"` it is an interval-count formula such as `nSeeds ~ timeBef + timeAf` (plus covariates), not a mean curve.
#' @param data Data frame.
#' @param start Named starting values; generated automatically for registered models when omitted. Optional for `drcte`, whose native self-start is used then.
#' @param engine One of `nls`, `nlsLM`, `multistart`, `gnls`, `robust`, or `quantile` (the unchanged default set), a registered custom engine, or an opt-in optional engine: `gslnls` (GSL trust region; `algorithm`/`loss`/`control` via `...`), `nlsr` (pure-R Nash Marquardt; `control` via `...`), or `drcte` (germination/emergence time-to-event; `fct` name or object via `...`).
#' @param model Optional registered model name.
#' @param response Response name when `model` is supplied.
#' @param predictor Predictor name when `model` is supplied.
#' @param lower Lower parameter bounds.
#' @param upper Upper parameter bounds.
#' @param weights Optional weights or variance structure, depending on engine.
#' @param correlation Optional `nlme` correlation structure for `gnls`.
#' @param params Optional `gnls` parameter model formulas, including qualitative-factor effects.
#' @param tau Quantile for `quantile` engine.
#' @param ... Additional backend arguments.
#' @param design Optional named list declaring design type and unit-key columns. See `nl_audit()` and the design contract guide. This named-only argument records design metadata; it does not fit a covariance structure. Automatic inference and refitting are blocked unless the specific procedure provides a supported design-aware adapter with its required confirmations.
#' @return An `nlrfit` object containing the fitted backend and reproducibility metadata.
#' @examples
#' # Example 1: registered beta-growth model with the base engine
#' library(nlrFlow)
#' d1 <- data.frame(day=seq(0, 90, by=5))
#' d1$w <- 20*(1 + (70-pmin(d1$day, 70))/30) *
#'   pmin(pmax((d1$day-20)/50, 0), 1)^(50/30) + 0.01*sin(d1$day)
#' f1 <- nl_fit(data=d1, model="beta_yin", response="w",
#'              predictor="day", engine="nls")
#' coef(f1)
#' # Example 2: opt-in GSL trust-region engine, guarded when absent
#' library(nlrFlow)
#' d2 <- data.frame(x=1:25)
#' d2$y <- 2 + 10*exp(-0.2*d2$x) + 0.01*sin(d2$x)
#' if (requireNamespace("gslnls", quietly=TRUE)) {
#'   f2 <- nl_fit(y ~ plateau + amplitude*exp(-k*x), d2,
#'     start=list(plateau=1, amplitude=9, k=0.1),
#'     engine="gslnls", algorithm="dogleg", loss="huber")
#'   f2$backend_record$identity
#' }
#' # Example 3: germination time-to-event, interval plus right-censored rows
#' library(nlrFlow)
#' d3 <- data.frame(timeBef=0:9, timeAf=c(1:9, Inf),
#'                  nSeeds=c(0, 1, 3, 6, 8, 5, 3, 1, 0, 3))
#' if (requireNamespace("drcte", quietly=TRUE)) {
#'   f3 <- nl_fit(nSeeds ~ timeBef + timeAf, d3, engine="drcte",
#'                fct="loglogistic")
#'   coef(f3); f3$metadata$censoring
#' }
#' @details All 27 registered models have explicit predictor-domain and point-estimate admissibility checks when the formula is generated from the model registry. Checks do not automatically constrain the optimizer. Explicit custom formulas remain the user's responsibility. The development fit contract records evaluated backend arguments and convergence evidence. Only fits with confirmed convergence and aligned estimation rows are eligible for automatic refitting. Arguments in ... must be uniquely named. Unsupported bounds and weights are refused rather than silently ignored.
#'   The optional engines are opt-in Suggests routes: absence is a clear error
#'   and no fallback engine is substituted. `gslnls` needs the GSL system
#'   library loadable at runtime; robust losses are not Gaussian least squares
#'   and their fits do not enter the Gaussian covariance adapter (bootstrap
#'   refits repeat the same declared loss). `nlsr` returns no convergence certificate, so its fit status
#'   stays `unknown`. `drcte` fits interval-censored event counts by the
#'   native event-time likelihood: rows with `timeAf = Inf` are the
#'   right-censored non-germinated seeds and are retained and recorded in
#'   `metadata$censoring`; cumulative-proportion least squares is never used
#'   as a substitute. Backend identity (package, version, entrypoint) is
#'   recorded in `backend_record$identity` for every engine.
#' @references
#' Yin, X., Goudriaan, J., Lantinga, E. A., Vos, J., & Spiertz, H. J. (2003).
#' A flexible sigmoid function of determinate growth. Annals of Botany, 91,
#' 361-371. doi:10.1093/aob/mcg029
#'
#' Tjorve, E., & Tjorve, K. M. C. (2010). A unified approach to the
#' Richards-model family for use in growth analyses. Journal of Theoretical
#' Biology, 267, 417-425. doi:10.1016/j.jtbi.2010.09.008
#'
#' Nash, J. C., & Bhattacharjee, A. (2023). A comparison of R tools for
#' nonlinear least squares modeling. The R Journal, 15(4).
#'
#' Onofri, A., Benincasa, P., Mesgaran, M. B., & Ritz, C. (2018).
#' Hydrothermal-time-to-event models for seed germination. European Journal
#' of Agronomy, 101, 129-139. doi:10.1016/j.eja.2018.08.011
#' @export
nl_fit <- function(formula = NULL, data, start = NULL, engine = c("nlsLM","nls","multistart","gnls","robust","quantile"),
                   model = NULL, response = NULL, predictor = NULL, lower = -Inf, upper = Inf,
                   weights = NULL, correlation = NULL, params = NULL, tau = 0.5, ..., design = NULL) {
  contract <- .nl_design_contract(data, design)
  builtin <- eval(formals(nl_fit)$engine)
  engine <- if (missing(engine)) builtin[1] else engine
  if (!is.character(engine) || length(engine)!=1L || is.na(engine)) stop("engine must be one nonmissing name.",call.=FALSE)
  registered <- ls(.nl_engine_registry, all.names = FALSE)
  optional <- .nl_optional_engines()
  if (!engine %in% c(builtin, optional, registered))
    stop("Unknown engine '", engine, "'. Built-in: ", paste(builtin, collapse = ", "),
         "; opt-in optional: ", paste(optional, collapse = ", "),
         if (length(registered)) paste0("; registered: ", paste(registered, collapse = ", ")) else "",
         ".", call. = FALSE)
  if (engine %in% optional) .nl_require_optional_engine(engine)
  if (identical(engine,"drcte") && !is.null(model))
    stop("engine = \"drcte\" fits interval-count formulas, not registered mean ",
         "models; supply formula = count ~ timeBef + timeAf (+ covariates) ",
         "without model/response/predictor.", call. = FALSE)
  registered_formula <- is.null(formula)
  auto_start <- is.null(start) && !is.null(model)
  if (is.null(formula)) {
    if (is.null(model)||is.null(response)||is.null(predictor)) stop("Supply formula or model + response + predictor.",call.=FALSE)
    formula <- .nl_model_formula(model,response,predictor)
  }
  if (is.null(start) && !is.null(model)) start <- nl_start(data,response,predictor,model)
  if (is.null(start) && engine %in% c("nls","nlsLM","gnls","robust","quantile","gslnls","nlsr")) stop("Starting values are required for an arbitrary formula.",call.=FALSE)
  if (!is.null(start)) {
    bounds <- .nl_prepare_bounds(lower, upper, names(start))
    lower <- bounds$lower
    upper <- bounds$upper
  }
  extra <- list(...)
  metadata <- list(lower=lower,upper=upper,params=params,tau=tau)
  if (registered_formula) {
    .nl_model_domain(model,data[[predictor]])
    .nl_check_model_parameters(model,unlist(start),data[[predictor]])
    metadata$model_predictor <- predictor
  }
  bounded <- any(is.finite(c(lower,upper)))
  if (engine %in% registered) {
    eng <- .nl_get_engine(engine)
    if (!is.null(correlation) || !is.null(params)) stop("No custom adapter for correlation or params arguments.",call.=FALSE)
    args <- list(formula=formula,data=data,start=start,lower=lower,upper=upper,weights=weights)
    metadata$engine_adapter <- eng
    metadata$auto_start <- auto_start
    return(.nl_attach_design(.nl_run_recorded(eng$fit,.nl_merge_fit_args(args,extra),engine,formula,data,start,model,match.call(),metadata),contract))
  }
  if (!is.null(correlation) && engine!="gnls") stop("correlation is supported only by gnls in nl_fit().",call.=FALSE)
  if (!is.null(params) && engine!="gnls") stop("params is supported only by gnls in nl_fit().",call.=FALSE)
  if (bounded && engine %in% c("gnls","quantile")) stop("This engine does not support parameter bounds through nl_fit().",call.=FALSE)
  if (engine=="quantile" && !is.null(weights)) stop("Weights are not supported by the quantile adapter.",call.=FALSE)
  if (engine %in% optional && !identical(tau,0.5))
    stop("tau is only used by the quantile engine; it is refused for engine = '",
         engine,"' rather than ignored.",call.=FALSE)
  if (engine %in% optional) {
    backend <- switch(engine,gslnls=.nl_fit_gslnls,nlsr=.nl_fit_nlsr,drcte=.nl_fit_drcte)
    args <- list(formula=formula,data=data,start=start,lower=lower,upper=upper,weights=weights)
    if (identical(engine,"gslnls")) {
      metadata$algorithm <- extra$algorithm %||% "lm"
      metadata$loss <- extra$loss %||% "default"
    }
    if (identical(engine,"drcte")) {
      metadata$censoring <- .nl_drcte_validate(formula,data)
      fct_arg <- extra$fct %||% "loglogistic"
      metadata$fct <- if (is.character(fct_arg)) fct_arg else "supplied_fct_object"
      metadata$fct_source <- if (is.character(fct_arg) &&
        fct_arg %in% .nl_drcte_fct_names()$drcSeedGerm) "drcSeedGerm" else
        if (is.character(fct_arg)) "drcte" else "supplied"
    }
    out <- .nl_run_recorded(backend,.nl_merge_fit_args(args,extra),engine,formula,data,start,model,match.call(),metadata)
  } else if (engine=="multistart") {
    if (is.null(names(start))) stop("multistart requires named starting values",call.=FALSE)
    span <- pmax(abs(unlist(start))*0.75,1)
    args <- list(formula=formula,data=data,start_lower=unlist(start)-span,start_upper=unlist(start)+span,iter=250,lhstype="maximin")
    if (bounded) {args$lower<-lower;args$upper<-upper}
    if (!is.null(weights)) args$weights<-weights
    out <- do.call(nl_multistart,.nl_merge_fit_args(args,extra,c("iter","lhstype","start_lower","start_upper")))
  } else if (engine=="robust") {
    args<-list(formula=formula,data=data,start=start,lower=lower,upper=upper)
    if (!is.null(weights)) args$weights<-weights
    out<-do.call(nl_robust,.nl_merge_fit_args(args,extra))
  } else if (engine=="quantile") {
    out<-do.call(nl_quantile,.nl_merge_fit_args(list(formula=formula,data=data,start=start,tau=tau),extra))
  } else {
    args <- switch(engine,
      nls=list(formula=formula,data=data,start=start,algorithm=if(bounded) "port" else "default",control=.nl_solver_control("nls")),
      nlsLM=list(formula=formula,data=data,start=start,lower=lower,upper=upper,control=.nl_solver_control("nlsLM")),
      gnls=list(model=formula,data=data,start=unlist(start),params=params %||% lapply(names(start),function(p) stats::as.formula(paste(p,"~ 1")))))
    if (engine=="nls" && bounded) {args$lower<-lower;args$upper<-upper}
    if (!is.null(weights)) args$weights<-weights
    if (!is.null(correlation)) args$correlation<-correlation
    args <- .nl_merge_fit_args(args,extra,c("algorithm","control"))
    if (engine=="nls" && bounded && !identical(args$algorithm,"port")) stop("Finite bounds require algorithm='port' for nls.",call.=FALSE)
    backend <- switch(engine,nls=stats::nls,nlsLM={.nl_require("minpack.lm","Levenberg-Marquardt fitting");minpack.lm::nlsLM},gnls={.nl_require("nlme","generalized nonlinear least squares");nlme::gnls})
    out <- .nl_run_recorded(backend,args,engine,formula,data,start,model,match.call(),metadata)
  }
  out$model <- model
  out$metadata$auto_start <- auto_start
  if (registered_formula) out$metadata$model_predictor <- predictor
  out <- .nl_check_registered_fit(out)
  out$call <- match.call()
  .nl_attach_design(out,contract)
}
#' Fit multiple candidate nonlinear models
#'
#' Fits a common response-predictor relationship using several registered models, retaining failures in an auditable result.
#' @param data Data frame.
#' @param response Response name.
#' @param predictor Predictor name.
#' @param models Character vector of registered models.
#' @param engine Fitting engine passed to `nl_fit`.
#' @param ... Additional arguments passed to `nl_fit`.
#' @return An `nlrfit_list` containing successful fits, failures, and an audit trail.
#' @references
#' Bates DM, Watts DG (1988) Nonlinear Regression Analysis and Its
#' Applications. Wiley. doi:10.1002/9780470316757. Burnham KP, Anderson DR
#' (2002) Model Selection and Multimodel Inference: A Practical Information-
#' Theoretic Approach, 2nd ed. Springer, New York.
#' @examples
#' # Example 1: three sigmoid candidates for okra growth means
#' library(nlrFlow)
#' okra <- nl_data("okra_growth_means")
#' nl_fit_many(okra, "fruit_length", "day_after_flowering",
#'             c("logistic", "gompertz", "richards"), engine="nls")
#' # Example 2: fertilizer response on clayey soil
#' library(nlrFlow)
#' fert <- subset(nl_data("soil_fertility_p"), soil_class=="Clayey")
#' nl_fit_many(fert, "grain_yield_Mg_ha", "P2O5_kg_ha",
#'             c("mitscherlich", "michaelis_menten"), engine="nls")
#' # Example 3: cumulative infiltration under cover crop
#' library(nlrFlow)
#' soil <- subset(nl_data("soil_infiltration"), management=="CoverCrop")
#' nl_fit_many(soil, "cumulative_infiltration_mm", "time_min",
#'             c("michaelis_menten", "monomolecular"), engine="nls")
#' @details Only candidates with confirmed convergence enter the retained fits. Backends without a verified convergence adapter are recorded as failures in this development version.
#' @export
nl_fit_many <- function(data, response, predictor, models, engine="nlsLM", ...) {
  fits <- list(); failures <- list()
  for (m in models) {
    z <- try(nl_fit(data=data,model=m,response=response,predictor=predictor,engine=engine,...),silent=TRUE)
    if (inherits(z,"try-error")) failures[[m]] <- as.character(z) else if (!identical(z$fit_status$state,"converged")) failures[[m]] <- paste("Convergence not confirmed:",z$fit_status$state) else fits[[m]] <- z
  }
  structure(list(fits=fits,failures=failures,response=response,predictor=predictor,
                 audit=c(sprintf("%d candidate models requested",length(models)),sprintf("%d converged fits retained",length(fits)))),class="nlrfit_list")
}
