# Restrict the comparison to observed fixed covariate combinations and their
# within-stratum predictor ranges. This is not a causal or randomization audit.
.nl_curve_stratum_support <- function(object, data, predictor) {
  s <- .nl_require_sample(object)
  obs <- object$data[s$used_rows,,drop=FALSE]
  x <- data[[predictor]]
  if(!is.numeric(x)||length(x)<2L||any(!is.finite(x))||any(diff(x)<=0)||!is.finite(diff(range(x))))
    stop("Each curve needs the same strictly increasing finite numeric predictor grid.",call.=FALSE)
  keep <- rep(TRUE,nrow(obs))
  for(v in setdiff(names(data),predictor)) {
    a <- data[[v]]
    if(!all(a==a[1L])) stop("Non-predictor covariates must be fixed within each curve.",call.=FALSE)
    keep <- keep & !is.na(obs[[v]]) & obs[[v]]==a[1L]
  }
  z <- obs[[predictor]][keep]
  z <- z[is.finite(z)]
  if(length(unique(z))<2L || min(x)<min(z)||max(x)>max(z))
    stop("Grid outside within-stratum estimation support or stratum absent.",call.=FALSE)
  c(n=length(z),distinct=length(unique(z)),lower=min(z),upper=max(z))
}
.nl_curve_family_values <- function(y,x,quantities) {
  dx <- diff(x)
  z <- lapply(quantities,function(q) switch(q,response=y,
    AUC=sum(dx*(head(y,-1L)/2+tail(y,-1L)/2)),rate=diff(y)/dx))
  unlist(z,use.names=FALSE)
}

#' Compare scientific curve quantities in a common nonlinear fit
#'
#' @param object Converged fixed-effect NLS fit with verified covariance and sample.
#' @param predictor Name of the numeric predictor shared by every grid.
#' @param targets Named list of covariate data frames, one per target curve.
#' @param reference Covariate data frame for the common reference curve.
#' @param quantities Unique subset of response, AUC and rate (interval-average slope).
#' @param scale Difference or ratio; ratios require strictly positive quantities and exclude rate.
#' @param level Confidence level.
#' @param covariance Covariance adapter as in nl_contrast.
#' @param cluster Explicit independent-cluster column where supported.
#' @param adjust P-value adjustment method for the entire specified family.
#' @param joint Request a full-rank joint Wald F test; redundant families are rejected.
#' @param design_confirmed Explicit confirmation of supported declared design assumptions.
#' @return A list of class `nlr_curve_contrast`. List of contrasts on reporting scale, original Wald output and covariance on analysis scale, support and grids.
#' @details Uses one common fit and its full coefficient covariance. All grids must
#' have identical predictor coordinates and fixed remaining covariates, within
#' observed stratum ranges. AUC is signed trapezoidal area on the specified grid;
#' rate is a secant slope, not an instantaneous derivative. Ratios are analyzed
#' as differences of logs of positive quantities, then back-transformed; their
#' standard errors and covariance remain on the log-ratio scale. Holm-adjusted
#' p-values by default and separate Bonferroni intervals cover the finite family
#' across all requested targets and quantities. Not a continuous band, a causal
#' contrast, an equivalence test, or mixed-effects inference. Choose the family
#' and grid before inspecting results. No automatic selection of landmarks.
#' @references
#' Hothorn, T., Bretz, F. and Westfall, P. (2008). Simultaneous inference in
#' general parametric models. Biometrical Journal, 50, 346-363.
#'
#' Oehlert, G. W. (1992). A note on the delta method. American Statistician,
#' 46, 27-29.
#' @examples
#' # Example 1: fertilized versus reference saturation curve, response and AUC.
#' library(nlrFlow)
#' d <- expand.grid(x = 1:12, tr = 0:1, rep = 1:5)
#' d$y <- (8 + 2 * d$tr) * d$x / (2 + d$x) + 0.03 * sin(seq_len(nrow(d)))
#' f <- nl_fit(y ~ (a + c1 * tr) * x / (b + x), d, start = list(a = 7, c1 = 1, b = 1.5),
#'             engine = "nls")
#' r <- data.frame(x = c(2L, 5L, 8L), tr = 0L); a <- transform(r, tr = 1L)
#' nl_curve_contrast(f, "x", list(fertilized = a), r, c("response", "AUC"))
#'
#' # Example 2: cultivar monomolecular curves, interval-average rate contrast.
#' library(nlrFlow)
#' d <- expand.grid(x = 1:12, tr = 0:1, rep = 1:5)
#' d$y <- (10 + 3 * d$tr) * (1 - exp(-0.2 * d$x)) + 0.03 * cos(seq_len(nrow(d)))
#' f <- nl_fit(y ~ (a + c1 * tr) * (1 - exp(-b * x)), d,
#'             start = list(a = 9, c1 = 2, b = 0.15), engine = "nls")
#' r <- data.frame(x = c(2L, 5L, 8L), tr = 0L); a <- transform(r, tr = 1L)
#' nl_curve_contrast(f, "x", list(cultivar = a), r, "rate")
#'
#' # Example 3: storage decay curves on the ratio scale.
#' library(nlrFlow)
#' d <- expand.grid(x = 1:12, tr = 0:1, rep = 1:5)
#' d$y <- (15 + 4 * d$tr) * exp(-0.1 * d$x) + 0.04 * sin(seq_len(nrow(d)))
#' f <- nl_fit(y ~ (a + c1 * tr) * exp(-b * x), d, start = list(a = 14, c1 = 3, b = 0.08),
#'             engine = "nls")
#' r <- data.frame(x = c(2L, 5L, 8L), tr = 0L); a <- transform(r, tr = 1L)
#' nl_curve_contrast(f, "x", list(storage = a), r, c("response", "AUC"), scale = "ratio")
#' @export
nl_curve_contrast <- function(object,predictor,targets,reference,
  quantities=c("response","AUC"),scale=c("difference","ratio"),level=.95,
  covariance="model",cluster=NULL,adjust="holm",joint=FALSE,design_confirmed=FALSE) {
  .nl_validate_nlrfit(object); .nl_level(level)
  scale <- match.arg(scale)
  if(!is.character(predictor)||length(predictor)!=1L||is.na(predictor)||!nzchar(predictor)||
     !is.data.frame(reference)||!predictor %in% names(reference)) stop("Specify the numeric predictor in reference.",call.=FALSE)
  if(!is.list(targets)||is.data.frame(targets)||!length(targets)||is.null(names(targets))||
     anyNA(names(targets))||any(!nzchar(names(targets)))||anyDuplicated(names(targets)))
    stop("targets must be a nonempty uniquely named list of data frames.",call.=FALSE)
  if(!is.character(quantities)||!length(quantities)||anyNA(quantities)||anyDuplicated(quantities)||
     !all(quantities %in% c("response","AUC","rate"))) stop("Choose unique response, AUC or rate quantities.",call.=FALSE)
  if(scale=="ratio"&&"rate" %in% quantities) stop("Rate ratios are not supported.",call.=FALSE)
  x <- reference[[predictor]]
  for(a in targets) {
    .nl_curve_pair_data(object,a,reference)
    if(!identical(a[[predictor]],x)) stop("Target and reference predictor grids must be identical.",call.=FALSE)
  }
  support <- list(reference=.nl_curve_stratum_support(object,reference,predictor),
    targets=lapply(targets,function(a) .nl_curve_stratum_support(object,a,predictor)))
  meta <- do.call(rbind,lapply(names(targets),function(nm) do.call(rbind,lapply(quantities,function(q) {
    span <- switch(q,response=cbind(x,x),AUC=matrix(range(x),nrow=1L),rate=cbind(head(x,-1L),tail(x,-1L)))
    data.frame(target=nm,quantity=q,x_from=span[,1L],x_to=span[,2L],stringsAsFactors=FALSE)
  }))))
  row.names(meta) <- NULL
  if(!is.logical(design_confirmed)||length(design_confirmed)!=1L||is.na(design_confirmed))
    stop("design_confirmed must be TRUE or FALSE.",call.=FALSE)
  cv <- .nl_covariance_report(object,covariance,cluster,design_confirmed=design_confirmed)
  b <- .nl_coef(object)
  # Differentiate the primitive quantities separately; combine by chain rule.
  # This avoids differencing a nearly constant log ratio (cancellation).
  primitive <- function(dat) .nl_contrast_function(function(par) {
    y <- .nl_prediction_draw(object,dat,par)
    if(any(!is.finite(y))) stop("Nonfinite curve prediction.",call.=FALSE)
    v <- .nl_curve_family_values(y,x,quantities)
    .nl_finite_vector(v,"Curve quantities")
    if(scale=="ratio"&&any(v<=0)) stop("Ratios require positive target and reference quantities at all local evaluations.",call.=FALSE)
    v
  },b)
  r <- primitive(reference)
  z <- lapply(targets,function(dat) {
    a <- primitive(dat)
    if(scale=="ratio") list(estimate=log(a$estimate)-log(r$estimate),
      J=sweep(a$J,1L,a$estimate,"/")-sweep(r$J,1L,r$estimate,"/"))
    else list(estimate=a$estimate-r$estimate,J=a$J-r$J)
  })
  est <- unlist(lapply(z,`[[`,"estimate"),use.names=FALSE)
  J <- do.call(rbind,lapply(z,`[[`,"J"))
  # One full covariance and one multiplicity family, not independent fits.
  w <- .nl_wald_contrast(est,J,cv,level,null=0,adjust=adjust,joint=joint)
  out <- cbind(meta,w[,c("estimate","lower","upper","bonferroni_lower","bonferroni_upper","p_value","p_adjusted","adjustment"),drop=FALSE])
  out$scale <- scale; out$null <- if(scale=="ratio") 1 else 0
  if(scale=="ratio") for(nm in c("estimate","lower","upper","bonferroni_lower","bonferroni_upper")) {
    z <- exp(out[[nm]])
    if(any(!is.na(z)&(!is.finite(z)|z<=0))) stop("Ratio back-transformation exceeds numeric range.",call.=FALSE)
    out[[nm]] <- z
  }
  structure(list(contrasts=out,wald=w,analysis_scale=if(scale=="ratio") "log_ratio" else "difference",
    contrast_covariance=attr(w,"contrast_covariance"),joint_test=attr(w,"joint_test"),
    support=support,reference=reference,targets=targets,predictor=predictor,
    note="Conditional mean comparisons in one fit; finite prespecified family, approximate local Wald inference, not causal or continuous bands."), class=c("nlr_curve_contrast","list"))
}
