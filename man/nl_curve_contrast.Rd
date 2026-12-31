\name{nl_curve_contrast}
\alias{nl_curve_contrast}
\title{Compare scientific curve quantities in a common nonlinear fit}
\usage{
nl_curve_contrast(object, predictor, targets, reference,
  quantities = c("response", "AUC"), scale = c("difference", "ratio"),
  level = .95, covariance = "model", cluster = NULL, adjust = "holm",
  joint = FALSE, design_confirmed = FALSE)
}
\arguments{
\item{object}{Converged fixed-effect NLS fit with verified covariance and sample.}
\item{predictor}{Name of the numeric predictor shared by every grid.}
\item{targets}{Named list of covariate data frames, one per target curve.}
\item{reference}{Covariate data frame for the common reference curve.}
\item{quantities}{Unique subset of response, AUC and rate (interval-average slope).}
\item{scale}{Difference or ratio; ratios require strictly positive quantities and exclude rate.}
\item{level}{Confidence level.}
\item{covariance}{Covariance adapter as in nl_contrast.}
\item{cluster}{Explicit independent-cluster column where supported.}
\item{adjust}{P-value adjustment method for the entire specified family.}
\item{joint}{Request a full-rank joint Wald F test; redundant families are rejected.}
\item{design_confirmed}{Explicit confirmation of supported declared design assumptions.}
}
\description{Compares point responses, signed areas and interval-average slopes within a common fitted mean function.}
\value{
A list of class \code{nlr_curve_contrast}, with the following contents.
List of contrasts on reporting scale, original Wald output and covariance on analysis scale, support and grids.}
\details{Uses one common fit and its full coefficient covariance. All grids must have identical predictor coordinates and fixed remaining covariates, within observed stratum ranges. AUC is signed trapezoidal area on the specified grid; rate is a secant slope, not an instantaneous derivative. Ratios are analyzed as differences of logs of positive quantities, then back-transformed; their standard errors and covariance remain on the log-ratio scale. Holm-adjusted p-values by default and separate Bonferroni intervals cover the finite family across all requested targets and quantities. Not a continuous band, a causal contrast, an equivalence test, or mixed-effects inference. Choose the family and grid before inspecting results. No automatic selection of landmarks.}
\references{
Hothorn, T., Bretz, F. and Westfall, P. (2008). Simultaneous inference in
general parametric models. Biometrical Journal, 50, 346-363.

Oehlert, G. W. (1992). A note on the delta method. American Statistician,
46, 27-29.
}
\examples{
# Example 1: fertilized versus reference saturation curve, response and AUC.
library(nlrFlow)
d <- expand.grid(x = 1:12, tr = 0:1, rep = 1:5)
d$y <- (8 + 2 * d$tr) * d$x / (2 + d$x) + 0.03 * sin(seq_len(nrow(d)))
f <- nl_fit(y ~ (a + c1 * tr) * x / (b + x), d, start = list(a = 7, c1 = 1, b = 1.5),
            engine = "nls")
r <- data.frame(x = c(2L, 5L, 8L), tr = 0L); a <- transform(r, tr = 1L)
nl_curve_contrast(f, "x", list(fertilized = a), r, c("response", "AUC"))

# Example 2: cultivar monomolecular curves, interval-average rate contrast.
library(nlrFlow)
d <- expand.grid(x = 1:12, tr = 0:1, rep = 1:5)
d$y <- (10 + 3 * d$tr) * (1 - exp(-0.2 * d$x)) + 0.03 * cos(seq_len(nrow(d)))
f <- nl_fit(y ~ (a + c1 * tr) * (1 - exp(-b * x)), d,
            start = list(a = 9, c1 = 2, b = 0.15), engine = "nls")
r <- data.frame(x = c(2L, 5L, 8L), tr = 0L); a <- transform(r, tr = 1L)
nl_curve_contrast(f, "x", list(cultivar = a), r, "rate")

# Example 3: storage decay curves on the ratio scale.
library(nlrFlow)
d <- expand.grid(x = 1:12, tr = 0:1, rep = 1:5)
d$y <- (15 + 4 * d$tr) * exp(-0.1 * d$x) + 0.04 * sin(seq_len(nrow(d)))
f <- nl_fit(y ~ (a + c1 * tr) * exp(-b * x), d, start = list(a = 14, c1 = 3, b = 0.08),
            engine = "nls")
r <- data.frame(x = c(2L, 5L, 8L), tr = 0L); a <- transform(r, tr = 1L)
nl_curve_contrast(f, "x", list(storage = a), r, c("response", "AUC"), scale = "ratio")
}
