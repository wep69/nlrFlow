#' Assess practical relevance of prespecified scientific effects
#'
#' @param effects For wald, a data frame with estimate, se and df (including
#'   Inf for a normal reference), or a typed result from nl_curve_contrast.
#'   Typed results retain contrast labels and inherit the analysis scale.
#'   For posterior, a numeric matrix of equally weighted posterior effect draws
#'   with unique column names; rows must be aligned joint draws.
#' @param lower_margin Finite lower practical boundary, scalar or per effect.
#' @param upper_margin Finite upper practical boundary, scalar or per effect.
#' @param method Wald t/normal inference or empirical posterior mass.
#' @param alpha Error level for Wald tests and equal-tailed interval tail mass.
#' @param adjust Holm, Bonferroni or none, over all five Wald claims per effect.
#' @param scale Analysis scale: difference or log_ratio. Supply all quantities
#'   and margins on this scale; zero is the equality reference. For typed
#'   curve contrasts, the stored scale is inherited unless explicitly matched.
#' @param prespecified Logical declaration that margins and family were chosen
#'   before inspecting results. Does not verify study design or calibration.
#' @return A list of class `nlr_practical_effect`. List with summary, analysis settings and explicit limitations.
#' @details Larger effects are assumed desirable; reverse the contrast if smaller
#'   is better. Margins must straddle zero. Wald equivalence uses the maximum
#'   of the two one-sided p-values. The five claims are equivalence, benefit
#'   beyond upper margin, harm below lower margin, noninferiority above lower
#'   margin, and difference from zero. Adjustment applies to the entire family;
#'   unadjusted pointwise 1-2*alpha TOST and 1-alpha intervals are distinct from
#'   multiplicity-adjusted decisions. Unsupported or zero SE rows are rejected.
#'   Posterior summaries use full empirical mass, strictly inside the ROPE,
#'   with exact boundary mass separate. No HDI rule, automatic MCMC validation,
#'   multiplicity correction or posterior decision threshold is imposed.
#'   Intervals are empirical equal-tailed quantiles, not confidence intervals.
#'   All output stays on the analysis scale; exponentiate log ratios if desired.
#'   Supply valid uncertainty from the fitted model or joint posterior draws.
#'   This routine does not fit models, estimate covariance or generate draws.
#'   Typed curve contrasts with multiple additive quantities require per-row
#'   margins in contrast order, because response, area and rate have different
#'   dimensions. The researcher remains responsible for margin justification.
#' @references
#' Schuirmann, D. J. (1987). A comparison of the two one-sided tests
#' procedure and the power approach for assessing the equivalence of average
#' bioavailability. *Journal of Pharmacokinetics and Biopharmaceutics*,
#' 15, 657--680.
#'
#' Lakens, D. (2017). Equivalence tests: a practical primer for t tests,
#' correlations, and meta-analyses. *Social Psychological and
#' Personality Science*, 8, 355--362.
#' @examples
#' # Example 1: yield differences (t/ha) with a prespecified 0.3 t/ha margin
#' library(nlrFlow)
#' nl_practical_effect(data.frame(estimate = c(0.06, 0.8), se = c(0.05, 0.15), df = 24),
#'                     -0.3, 0.3, prespecified = TRUE)
#' # Example 2: relative biomass, acceptable ratio between 0.90 and 1.10 (log scale)
#' library(nlrFlow)
#' nl_practical_effect(data.frame(estimate = log(1.02), se = 0.02, df = 40),
#'                     log(0.90), log(1.10), scale = "log_ratio")
#' # Example 3: posterior draws of a nutrient-uptake difference (synthetic draws)
#' library(nlrFlow)
#' d <- matrix(seq(-0.2, 0.4, length.out = 101), ncol = 1,
#'             dimnames = list(NULL, "uptake"))
#' nl_practical_effect(d, -0.1, 0.1, method = "posterior")
#' @export
nl_practical_effect <- function(effects,lower_margin,upper_margin,
  method=c("wald","posterior"),alpha=.05,adjust=c("holm","bonferroni","none"),
  scale=c("difference","log_ratio"),prespecified=FALSE) {
  method <- match.arg(method); adjust <- match.arg(adjust)
  source_meta <- NULL; source_note <- NULL
  if(inherits(effects,"nlr_curve_contrast")) {
    if(method!="wald") stop("Typed curve contrasts require method='wald'.",call.=FALSE)
    source_scale <- effects$analysis_scale
    if(!is.character(source_scale)||length(source_scale)!=1L||is.na(source_scale)||!source_scale %in% c("difference","log_ratio"))
      stop("Invalid stored contrast analysis scale.",call.=FALSE)
    if(!missing(scale)&&!identical(match.arg(scale),source_scale))
      stop("Requested scale disagrees with the stored contrast analysis scale.",call.=FALSE)
    scale <- source_scale
    w <- effects$wald; a <- effects$contrasts
    keys <- c("target","quantity","x_from","x_to")
    if(!is.data.frame(w)||!is.data.frame(a)||!nrow(w)||nrow(w)!=nrow(a)||
       !all(c("contrast","estimate","se","df") %in% names(w))||
       !all(c(keys,"estimate","scale") %in% names(a))||
       !identical(as.integer(w$contrast),seq_len(nrow(w)))||
       anyNA(a$scale)||any(a$scale!=(if(source_scale=="log_ratio") "ratio" else "difference")))
      stop("Invalid typed curve contrast alignment.",call.=FALSE)
    shown <- if(source_scale=="log_ratio") exp(w$estimate) else w$estimate
    if(!isTRUE(all.equal(as.numeric(a$estimate),as.numeric(shown),tolerance=1e-12)))
      stop("Stored contrast estimates disagree across scales.",call.=FALSE)
    source_meta <- a[,keys,drop=FALSE]
    if(source_scale=="difference"&&length(unique(source_meta$quantity))>1L&&
       (length(lower_margin)!=nrow(w)||length(upper_margin)!=nrow(w)))
      stop("Mixed additive quantities require per-row practical margins.",call.=FALSE)
    source_note <- effects$note
    effects <- w
    rownames(effects) <- as.character(w$contrast)
  } else scale <- match.arg(scale)
  if(!is.numeric(alpha)||length(alpha)!=1L||!is.finite(alpha)||alpha<=0||alpha>=.5||1-alpha/2==1)
    stop("alpha must be strictly between 0 and 0.5 and numerically resolvable.",call.=FALSE)
  if(!is.logical(prespecified)||length(prespecified)!=1L||is.na(prespecified))
    stop("prespecified must be TRUE or FALSE.",call.=FALSE)
  if(method=="wald") {
    if(!is.data.frame(effects)||!nrow(effects)||anyDuplicated(names(effects))||
       !all(c("estimate","se","df") %in% names(effects)))
      stop("Wald effects need a nonempty data frame with estimate, se and df.",call.=FALSE)
    e <- effects$estimate; s <- effects$se; df <- effects$df; ids <- rownames(effects); n <- nrow(effects)
    if(!all(vapply(list(e,s,df),function(x) is.numeric(x)&&is.null(dim(x))&&length(x)==n,logical(1)))||
       any(!is.finite(e))||any(!is.finite(s)|s<=0)||anyNA(df)||any(df<=0))
      stop("Wald estimates must be finite, SE positive finite and df positive (or Inf).",call.=FALSE)
  } else {
    if(!is.matrix(effects)||!is.numeric(effects)||nrow(effects)<2L||!ncol(effects)||any(!is.finite(effects)))
      stop("Posterior effects need a finite numeric matrix with at least two draws.",call.=FALSE)
    ids <- colnames(effects); n <- ncol(effects)
    if(is.null(ids)||anyNA(ids)||any(!nzchar(ids))||anyDuplicated(ids))
      stop("Posterior effect columns need unique nonempty names.",call.=FALSE)
  }
  margin <- function(x) {
    if(!is.numeric(x)||!is.null(dim(x))||!length(x)%in%c(1L,n)||any(!is.finite(x)))
      stop("Margins must be finite numeric scalars or vectors aligned to effects.",call.=FALSE)
    if(length(x)>1L&&!is.null(names(x))&&!identical(names(x),ids))
      stop("Named margins must match effect names in order.",call.=FALSE)
    rep_len(x,n)
  }
  L <- margin(lower_margin); U <- margin(upper_margin)
  if(any(L>=0|U<=0)) stop("Practical margins must straddle zero on the analysis scale.",call.=FALSE)
  out <- data.frame(effect=ids,lower_margin=L,upper_margin=U,stringsAsFactors=FALSE)
  if(method=="wald") {
    # IUT: equivalence p is max of the component one-sided p-values.
    pL <- stats::pt((e-L)/s,df,lower.tail=FALSE)
    pU <- stats::pt((e-U)/s,df)
    p <- cbind(equivalence=pmax(pL,pU),benefit=stats::pt((e-U)/s,df,lower.tail=FALSE),
      harm=stats::pt((e-L)/s,df),noninferiority=pL,difference=2*stats::pt(-abs(e/s),df))
    # Entire declared claim family, including noninferiority and difference.
    adj <- matrix(stats::p.adjust(as.vector(p),method=adjust),nrow=n,dimnames=dimnames(p))
    q <- stats::qt(alpha/2,df,lower.tail=FALSE); qT <- stats::qt(alpha,df,lower.tail=FALSE)
    ci <- cbind(e-q*s,e+q*s,e-qT*s,e+qT*s)
    if(any(!is.finite(ci))||any(!is.finite(p))) stop("Inference exceeds numerical range.",call.=FALSE)
    out <- cbind(out,estimate=e,se=s,df=df,lower=ci[,1],upper=ci[,2],
      tost_lower=ci[,3],tost_upper=ci[,4],p_lower=pL,p_upper=pU)
    for(k in colnames(p)) {out[[paste0("p_",k)]] <- p[,k];out[[paste0("adjusted_",k)]] <- adj[,k]}
    out$classification <- ifelse(adj[,"equivalence"]<alpha,"equivalent",
      ifelse(adj[,"benefit"]<alpha,"benefit",ifelse(adj[,"harm"]<alpha,"harm","inconclusive")))
    out$noninferior <- adj[,"noninferiority"]<alpha
    out$different_from_zero <- adj[,"difference"]<alpha
    note <- "Approximate Wald inference; intervals are pointwise and unadjusted; claims use specified family adjustment. A nonsignificant result is not equivalence."
  } else {
    for(k in c("prob_harm","prob_rope","prob_benefit","prob_boundary","prob_noninferior","lower","median","upper")) out[[k]] <- rep(NA_real_,n)
    for(i in seq_len(n)) {
      x <- effects[,i]; probs <- c(mean(x<L[i]),mean(x>L[i]&x<U[i]),mean(x>U[i]),mean(x==L[i]|x==U[i]),mean(x>L[i]))
      qs <- stats::quantile(x,c(alpha/2,.5,1-alpha/2),type=1,names=FALSE)
      out[i,c("prob_harm","prob_rope","prob_benefit","prob_boundary","prob_noninferior","lower","median","upper")] <- as.list(c(probs,qs))
    }
    out$n_draws <- nrow(effects)
    note <- "Empirical posterior mass, not p-values or an HDI decision. No MCMC/ESS or calibration audit and no automatic posterior decision. Equal-weight joint draws are supplied by the user."
  }
  if(!is.null(source_meta)) {
    out <- cbind(out["effect"],source_meta,out[setdiff(names(out),"effect")])
    note <- paste(note,"Contrast source:",source_note)
  }
  structure(list(summary=out,method=method,scale=scale,alpha=alpha,
    adjustment=if(method=="wald") adjust else "not_applicable",
    family_size=if(method=="wald") 5*n else n,prespecified=prespecified,
    status=if(prespecified) "prespecified_declared_not_verified" else "exploratory",
    note=note), class=c("nlr_practical_effect","list"))
}
