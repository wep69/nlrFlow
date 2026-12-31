\name{nl_curve_features}
\alias{nl_curve_features}
\title{Describe rates and finite-support curve characteristics}
\usage{
nl_curve_features(model, parameters, grid, threshold = NULL,
  x_unit = "X", y_unit = "Y")
}
\arguments{
\item{model}{Registered model name.}
\item{parameters}{Named canonical scalar parameter vector.}
\item{grid}{Strictly increasing finite numeric vector of at least five values.}
\item{threshold}{Optional finite response threshold for inclusive above-threshold duration.}
\item{x_unit}{Predictor unit label; no conversion is performed.}
\item{y_unit}{Response unit label; van Genuchten requires a fraction or generic Y.}
}
\description{Evaluates a registered scalar curve and compares numerical geometry on two grids.}
\value{
A list of class \code{nlr_curve_features}, with the following contents.
List containing point rates, refined-grid rates at matching locations, grid differences, trapezoidal area, adaptive quadrature, threshold duration, supported exact growth maxima and analytical acceleration-phase lengths.}
\details{The first and second derivatives are nonuniform quadratic stencils, not analytical derivatives. Endpoints and stencils touching registered plateau transitions are excluded, including continuous-slope transitions. RGR is derivative divided by response only when response is positive. Every original interval is bisected; comparison uses identical x locations. Small differences are not proof of convergence. The maximum sampled slope is not a global maximum. For six growth models the existing exact growth contract provides a support-restricted maximum and phase lengths. Above-threshold duration is measured in predictor units using piecewise linear interpolation, counting flat intervals equal to threshold; it is not a certified continuous root solution. AUC is signed and uses predictor times response units. All quantities are conditional on supplied point parameters; there are no confidence intervals or automatic unit conversions.}

\references{
Ritz, C., Baty, F., Streibig, J. C. and Gerhard, D. (2015). Dose-response
analysis using R. PLOS ONE, 10, e0146021.

Seber, G. A. F. and Wild, C. J. (1989). Nonlinear Regression. Wiley.
}
\examples{
# Example 1: logistic growth geometry and time above half the asymptote.
library(nlrFlow)
nl_curve_features("logistic", c(Asym = 20, xmid = 12, scal = 3),
                  seq(0, 30, length.out = 101), threshold = 10,
                  x_unit = "day", y_unit = "g")

# Example 2: quadratic-plateau fertilizer response above a yield threshold.
library(nlrFlow)
nl_curve_features("quadratic_plateau", c(b0 = 2, b1 = 0.1, b2 = -0.001),
                  seq(0, 100, length.out = 101), threshold = 4,
                  x_unit = "kg/ha", y_unit = "Mg/ha")

# Example 3: rectangular-hyperbola light response above the compensation point.
library(nlrFlow)
nl_curve_features("rectangular_hyperbola", c(Amax = 20, alpha = 0.05, Rd = 2),
                  seq(0, 800, length.out = 101), threshold = 0,
                  x_unit = "light", y_unit = "CO2 flux")
}
\seealso{\code{\link{nl_derive}}, \code{\link{nl_interpret_parameters}}}
