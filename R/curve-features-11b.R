# 11B: point curve geometry with an explicit finite-grid approximation contract.
.nl_curve_stencil <- function(x,y,knots=numeric()) {
  n <- length(x); i <- seq.int(2L,n-1L); h <- diff(x)
  sec <- diff(y)/h; a <- h[i-1L]; b <- h[i]
  # Scale weights before multiplying: nonuniform three-point quadratic stencil.
  w <- a/(a+b)
  d1 <- c(NA_real_,(1-w)*sec[i-1L]+w*sec[i],NA_real_)
  d2 <- c(NA_real_,(sec[i]-sec[i-1L])/(a/2+b/2),NA_real_)
  status <- rep("interior_stencil",n); status[c(1L,n)] <- "endpoint_not_estimated"
  for(k in knots) {
    j <- i[x[i-1L]<=k & x[i+1L]>=k]
    d1[j] <- d2[j] <- NA_real_; status[j] <- "transition_stencil_excluded"
  }
  bad <- status=="interior_stencil" & (!is.finite(d1)|!is.finite(d2))
  d1[bad] <- d2[bad] <- NA_real_; status[bad] <- "nonfinite_stencil"
  rgr <- rep(NA_real_,n); ok <- y>0 & is.finite(d1)
  rgr[ok] <- d1[ok]/y[ok]; rgr[!is.finite(rgr)] <- NA_real_
  data.frame(x=x,response=y,AGR=d1,RGR=rgr,acceleration=d2,status=status)
}
.nl_curve_grid_integrals <- function(x,y,threshold=NULL) {
  h <- diff(x); a <- head(y,-1L); b <- tail(y,-1L)
  auc <- sum(h*(a/2+b/2))
  duration <- NULL
  if(!is.null(threshold)) {
    above_a <- a>=threshold; above_b <- b>=threshold
    fractions <- as.numeric(above_a & above_b)
    cross <- which(xor(above_a,above_b))
    for(i in cross) {
      # Normalize only if subtraction overflows; otherwise preserve close values.
      d <- abs(c(a[i],b[i])-threshold)
      if(any(!is.finite(d))) {
        s <- max(abs(c(a[i],b[i],threshold)))
        d <- abs(c(a[i],b[i])/s-threshold/s)
      }
      s <- max(d); d <- d/s
      fractions[i] <- d[if(above_a[i]) 1L else 2L]/sum(d)
    }
    duration <- sum(h*fractions)
  }
  list(AUC=if(is.finite(auc)) auc else NA_real_,above_duration=duration)
}
.nl_curve_growth_phases <- function(model,p,lo,hi) {
  if(!model %in% .nl_growth_models()) return(NULL)
  z <- unname(.nl_interpret_landmarks(model,p)["inflection"])
  no_acceleration <- (model=="chapman_richards" && p[["m"]]<=1) ||
    (model=="weibull_growth" && p[["shape"]]<=1)
  if(!no_acceleration && !is.finite(z)) return(list(status="nonfinite_inflection",phases=NULL))
  cut <- if(no_acceleration) lo else max(lo,min(hi,z))
  list(status="analytic_phase_lengths",inflection=z,
       phases=data.frame(phase=c("accelerating","decelerating"),
         lower=c(lo,cut),upper=c(cut,hi),duration=c(cut-lo,hi-cut)))
}

#' Describe rates and finite-support curve characteristics
#'
#' Evaluates a registered scalar curve and compares numerical geometry on two grids.
#' @param model Registered model name.
#' @param parameters Named canonical scalar parameter vector.
#' @param grid Strictly increasing finite numeric vector of at least five values.
#' @param threshold Optional finite response threshold for inclusive above-threshold duration.
#' @param x_unit Predictor unit label; no conversion is performed.
#' @param y_unit Response unit label; van Genuchten requires a fraction or generic Y.
#' @return A list of class `nlr_curve_features`. List containing point rates, refined-grid rates at matching locations,
#'   grid differences, trapezoidal area, adaptive quadrature, threshold duration,
#'   supported exact growth maxima and analytical acceleration-phase lengths.
#' @details The first and second derivatives are nonuniform quadratic stencils,
#'   not analytical derivatives. Endpoints and stencils touching registered
#'   plateau transitions are excluded, including continuous-slope transitions.
#'   RGR is derivative divided by response only when response is positive.
#'   Every original interval is bisected; comparison uses identical x locations.
#'   Small differences are not proof of convergence. The maximum sampled slope
#'   is not a global maximum. For six growth models the existing exact growth
#'   contract provides a support-restricted maximum and phase lengths.
#'   Above-threshold duration is measured in predictor units using piecewise
#'   linear interpolation, counting flat intervals equal to threshold; it is
#'   not a certified continuous root solution. AUC is signed and uses predictor
#'   times response units. All quantities are conditional on supplied point
#'   parameters; there are no confidence intervals or automatic unit conversions.
#' @references
#' Ritz, C., Baty, F., Streibig, J. C. and Gerhard, D. (2015). Dose-response
#' analysis using R. PLOS ONE, 10, e0146021.
#'
#' Seber, G. A. F. and Wild, C. J. (1989). Nonlinear Regression. Wiley.
#' @examples
#' # Example 1: logistic growth geometry and time above half the asymptote.
#' library(nlrFlow)
#' nl_curve_features("logistic", c(Asym = 20, xmid = 12, scal = 3),
#'                   seq(0, 30, length.out = 101), threshold = 10,
#'                   x_unit = "day", y_unit = "g")
#'
#' # Example 2: quadratic-plateau fertilizer response above a yield threshold.
#' library(nlrFlow)
#' nl_curve_features("quadratic_plateau", c(b0 = 2, b1 = 0.1, b2 = -0.001),
#'                   seq(0, 100, length.out = 101), threshold = 4,
#'                   x_unit = "kg/ha", y_unit = "Mg/ha")
#'
#' # Example 3: rectangular-hyperbola light response above the compensation point.
#' library(nlrFlow)
#' nl_curve_features("rectangular_hyperbola", c(Amax = 20, alpha = 0.05, Rd = 2),
#'                   seq(0, 800, length.out = 101), threshold = 0,
#'                   x_unit = "light", y_unit = "CO2 flux")
#' @export
nl_curve_features <- function(model,parameters,grid,threshold=NULL,x_unit="X",y_unit="Y") {
  if(!is.numeric(grid)||!is.null(dim(grid))||length(grid)<5L||any(!is.finite(grid))||
     any(diff(grid)<=0)||!is.finite(diff(range(grid))))
    stop("grid must contain at least five strictly increasing finite values with finite span.",call.=FALSE)
  if(!is.null(threshold)&&(!is.numeric(threshold)||length(threshold)!=1L||!is.finite(threshold)))
    stop("threshold must be NULL or one finite numeric response.",call.=FALSE)
  x <- as.numeric(grid); lo <- x[1L]; hi <- tail(x,1L)
  interpretation <- nl_interpret_parameters(model,parameters,x_unit,y_unit,c(lo,hi))
  p <- parameters[.nl_registry()[[model]]$parameters]
  .nl_check_model_parameters(model,p,x)
  f <- .nl_model_formula(model,"y","x")
  ev <- function(x) .nl_rhs_eval(f,data.frame(x=x),p)
  mid <- head(x,-1L)+diff(x)/2
  if(any(mid<=head(x,-1L)|mid>=tail(x,-1L)))
    stop("Grid intervals cannot be bisected at machine precision.",call.=FALSE)
  knots <- .nl_plateau_onset(model,p); knots <- knots[is.finite(knots)]
  # Refine without replacing or reordering the original locations.
  xr <- sort(unique(c(x,mid,knots[knots>lo & knots<hi])))
  y <- ev(x); yr <- ev(xr)
  if(length(y)!=length(x)||length(yr)!=length(xr)||any(!is.finite(c(y,yr))))
    stop("Nonfinite or misaligned registered curve predictions.",call.=FALSE)
  a <- .nl_curve_stencil(x,y,knots); b <- .nl_curve_stencil(xr,yr,knots)
  aligned <- b[match(x,xr),,drop=FALSE]; row.names(aligned) <- NULL
  delta <- data.frame(x=x,AGR=aligned$AGR-a$AGR,RGR=aligned$RGR-a$RGR,
                      acceleration=aligned$acceleration-a$acceleration)
  for(key in c("AGR","RGR","acceleration")) delta[[key]][!is.finite(delta[[key]])] <- NA_real_
  audit <- do.call(rbind,lapply(c("AGR","RGR","acceleration"),function(key) {
    v <- delta[[key]]; ok <- is.finite(v)
    data.frame(quantity=key,n_compared=sum(ok),n_requested=length(x),
      max_abs_change=if(any(ok)) max(abs(v[ok])) else NA_real_)
  }))
  g1 <- .nl_curve_grid_integrals(x,y,threshold); g2 <- .nl_curve_grid_integrals(xr,yr,threshold)
  quad <- tryCatch(.nl_extended_estimands(model,p,x,"AUC_integral",list()),error=function(e)e)
  integral <- if(inherits(quad,"error")) list(value=NA_real_,status="quadrature_failed",message=conditionMessage(quad)) else
    c(list(value=unname(quad$summary["AUC_integral"])),quad$details$AUC_integral)
  good <- which(is.finite(b$AGR)); mx <- if(length(good)) max(b$AGR[good]) else NA_real_
  sample_max <- list(value=mx,locations=b$x[good[b$AGR[good]==mx]],status=if(length(good)) "sampled_interior_only" else "undefined")
  exact <- if(model %in% .nl_growth_models()) .nl_exact_growth(model,p,ev,lo,hi) else NULL
  structure(list(model=model,parameters=p,support=c(lo,hi),curve=a,refined_curve=b,refined_at_grid=aligned,
       difference=delta,audit=audit,grid_integrals=g1,refined_integrals=g2,integral=integral,
       threshold=threshold,sampled_maximum=sample_max,exact_growth=exact,
       growth_phases=.nl_curve_growth_phases(model,p,lo,hi),landmarks=interpretation$locations,
       units=c(x=x_unit,response=y_unit,AGR=paste0("(",y_unit,")/(",x_unit,")"),
         RGR=paste0("1/(",x_unit,")"),acceleration=paste0("(",y_unit,")/(",x_unit,")^2"),
         AUC=paste0("(",y_unit,")*(",x_unit,")"),duration=x_unit),
       inference="Point curve geometry; grid differences are descriptive, no inferential or global numerical certification."), class=c("nlr_curve_features","list"))
}
