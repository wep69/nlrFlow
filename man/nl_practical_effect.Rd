\name{nl_practical_effect}
\alias{nl_practical_effect}
\title{Assess practical relevance of prespecified scientific effects}
\usage{
nl_practical_effect(effects, lower_margin, upper_margin,
  method = c("wald", "posterior"), alpha = .05,
  adjust = c("holm", "bonferroni", "none"),
  scale = c("difference", "log_ratio"), prespecified = FALSE)
}
\arguments{
\item{effects}{Wald data frame containing estimate, se and df (including Inf for normal reference), a typed \code{nlr_curve_contrast} result, or a finite numeric matrix of equally weighted posterior effect draws, with unique column names and aligned joint rows.}
\item{lower_margin}{Finite lower practical boundary; scalar or aligned vector.}
\item{upper_margin}{Finite upper practical boundary; scalar or aligned vector.}
\item{method}{Wald t/normal inference or empirical posterior mass.}
\item{alpha}{Error level for Wald tests and equal-tailed interval tail mass.}
\item{adjust}{Holm, Bonferroni or none over all five Wald claims per effect. Ignored for posterior mass.}
\item{scale}{Difference or log_ratio; supply effects and margins on that analysis scale. Typed curve contrasts inherit the stored scale; an explicitly different scale is rejected.}
\item{prespecified}{Declaration that margins and family were chosen before inspecting results; not independently verified.}
}
\description{Separates practical equivalence, benefit, harm, noninferiority and difference from zero, or describes posterior mass relative to practical boundaries.}
\details{Larger effects are assumed desirable. Reverse contrasts if smaller is better. Margins must straddle zero. Wald equivalence uses the maximum of the two one-sided p-values. Adjustment covers the five claims for every effect, not just equivalence. The pointwise confidence intervals and TOST intervals are unadjusted; the classification uses adjusted p-values. No automatic calibration of Wald approximations or determination of agronomic margins. Zero or invalid standard errors are rejected. Posterior summaries use strictly interior full empirical ROPE mass with boundary mass separate; equal-tailed empirical intervals use type 1 quantiles. They are not an HDI rule or tests of frequentist significance. No automatic MCMC audit or posterior decision. Supply valid joint posterior effects; no fitting, covariance estimation or uncertainty generation is performed. All values remain on the analysis scale. Typed curve contrasts preserve target, quantity and interval labels. Mixed additive quantities require per-row margins because their dimensions differ.}
\value{
A list of class \code{nlr_practical_effect}, with the following contents.
A list with summary, method, scale, alpha, adjustment, family size, declared prespecification status and limitations.}
\examples{
# Yield differences, in t/ha, with a prespecified 0.3 t/ha margin.
nl_practical_effect(data.frame(estimate=c(.06,.8),se=c(.05,.15),df=24),
-.3,.3,prespecified=TRUE)
# Relative biomass: acceptable ratio between 0.90 and 1.10.
nl_practical_effect(data.frame(estimate=log(1.02),se=.02,df=40),
log(.90),log(1.10),scale="log_ratio")
# Synthetic posterior draws of a nutrient-uptake difference.
d <- matrix(seq(-.2,.4,length.out=101),ncol=1,
dimnames=list(NULL,"uptake"))
nl_practical_effect(d,-.1,.1,method="posterior")
}
