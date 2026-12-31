\name{nl_conformal_group}
\alias{nl_conformal_group}
\title{Cluster-aware and Mondrian conformal prediction}
\description{Splits entire clusters between training and calibration to preserve the independence unit in repeated-measures experiments. Optional `strata` creates Mondrian score distributions for qualitative groups such as cultivar, soil class or water regime. The default maximum score targets joint coverage in a new exchangeable cluster. The random-row target selects one uniformly sampled observation per calibration cluster and does not guarantee simultaneous coverage. Optional positive predictor-only scales standardize residual scores. Insufficient calibration units produce infinite bounds. No pooled stratum fallback.}
\usage{nl_conformal_group(object, cluster, newdata = NULL, strata = NULL, alpha = 0.05, calibration_fraction = 0.25, min_scores = 5L, seed = 20260817, prespecified = FALSE,
  target = c("joint", "random_row"), calibration_clusters = NULL,
  scale = NULL, evaluate = FALSE)}
\arguments{
  \item{object}{Refit-capable `nlrfit`.}
  \item{cluster}{Cluster/unit identifier column.}
  \item{newdata}{Prediction data; defaults to original data.}
  \item{strata}{Optional qualitative column defining Mondrian calibration groups.}
  \item{alpha}{Miscoverage probability.}
  \item{calibration_fraction}{Fraction of clusters held out for calibration.}
  \item{min_scores}{Minimum number of calibration clusters per stratum; otherwise return unbounded intervals,
  not a pooled fallback.}
  \item{seed}{Random seed.}
  \item{prespecified}{Analyst declaration that model choices and preprocessing were fixed independently of held-out outcomes; exchangeable clusters are required.}
  \item{target}{Joint coverage (default) or one uniformly selected row per new cluster.}
  \item{calibration_clusters}{Optional distinct known calibration cluster labels, fixed independently of outcomes.}
  \item{scale}{Optional positive finite scale column, determined without calibration or test responses.}
  \item{evaluate}{Compute descriptive external coverage and widths on newdata with response and disjoint cluster labels.}
}
\value{An `nlr_conformal_group` object.}
\references{
Lei, J., G'Sell, M., Rinaldo, A., Tibshirani, R. J. and Wasserman, L. (2018).
Distribution-free predictive inference for regression. Journal of the
American Statistical Association, 113, 1094-1111.

Vovk, V., Gammerman, A. and Shafer, G. (2005). Algorithmic Learning in a
Random World. Springer.
}
\examples{
# Example 1: joint interval for a new exchangeable plot (synthetic clustered data).
library(nlrFlow)
set.seed(51)
d <- do.call(rbind, lapply(1:24, function(g) {
  x <- seq(0, 50, by = 10)
  data.frame(x = x, unit = g,
             y = 10 * (1 - exp(-0.05 * x)) + rnorm(1, 0, 0.4) + rnorm(length(x), 0, 0.3))}))
f <- nl_fit(y ~ Asym * (1 - exp(-k * x)), d, start = list(Asym = 9, k = 0.04), engine = "nls")
nl_conformal_group(f, "unit", newdata = data.frame(x = c(10, 30)),
                   alpha = 0.2, prespecified = TRUE)$interval

# Example 2: Mondrian strata by treatment, random-row target (synthetic data).
library(nlrFlow)
set.seed(52)
d <- do.call(rbind, lapply(1:40, function(g) {
  x <- seq(0, 50, by = 10)
  data.frame(x = x, unit = g, trt = ifelse(g \%\% 2, "A", "B"),
             y = 10 * (1 - exp(-0.05 * x)) + rnorm(1, 0, 0.4) + rnorm(length(x), 0, 0.3))}))
f <- nl_fit(y ~ Asym * (1 - exp(-k * x)), d, start = list(Asym = 9, k = 0.04), engine = "nls")
nl_conformal_group(f, "unit", strata = "trt", newdata = data.frame(x = 20, trt = "A"),
                   alpha = 0.2, calibration_fraction = 0.4, prespecified = TRUE,
                   target = "random_row")$interval

# Example 3: agronomy growth, cultivar-by-block units (package data).
library(nlrFlow)
a <- nl_data("agronomy_growth")
a$unit <- interaction(a$cultivar, a$block, drop = TRUE)
fa <- nl_fit(biomass_Mg_ha ~ Asym / (1 + exp(-k * (day - xmid))), a,
             start = list(Asym = 18, k = 0.08, xmid = 50), engine = "nls")
nl_conformal_group(fa, "unit", newdata = data.frame(day = c(30, 60)),
                   alpha = 0.2, calibration_fraction = 0.5,
                   prespecified = TRUE)$interval
}
