\name{nl_interpret_parameters}
\alias{nl_interpret_parameters}
\title{Interpret registered nonlinear model parameters}
\usage{
nl_interpret_parameters(model, parameters, x_unit = "X", y_unit = "Y", support = NULL, lang = c("en", "pt"))
}
\arguments{
\item{model}{Registered model name.}
\item{parameters}{Finite named numeric vector in the canonical parameterization.}
\item{x_unit}{Predictor unit label; no unit conversion is performed.}
\item{y_unit}{Response unit label; van Genuchten requires "1" or "fraction" (or the generic default "Y").}
\item{support}{Optional length-two finite ordered observed predictor range in the same units.}
\item{lang}{Language of the \code{interpretation} sentence: \code{"en"} (default) or \code{"pt"}.}
}
\value{
A list of class \code{nlr_parameter_interpretation}, with the following contents.
List of canonical and alternative point parameters, model-specific cautions, and characteristic predictor locations with range and extrapolation flags, named estimand/scale columns, and a bilingual-ready interpretation sentence.}
\description{Interprets one named scalar parameter vector in its registered equation.}
\details{Point interpretation only. Neither a fitted object nor a covariance is accepted. Alternative expressions are evaluated only from the internal registry, not user code. Range flags are marginal descriptions, not evidence of identifiability or precision. Nonfinite alternatives or locations are flagged rather than silently omitted. For van Genuchten, the landmark uses the signed convention of support when given; otherwise it is a suction magnitude. No biological mechanism is certified.}
\references{Bates DM, Watts DG (1988) Nonlinear Regression Analysis and Its Applications. Wiley. doi:10.1002/9780470316757. Ritz C, Baty F, Streibig JC, Gerhard D (2015) Dose-Response Analysis Using R. PLoS ONE 10(12):e0146021. doi:10.1371/journal.pone.0146021.}
\examples{
# Example 1: Richards growth parameters with units and observed support
library(nlrFlow)
nl_interpret_parameters("richards", c(Asym=20, xmid=12, scal=3, nu=2),
                        "day", "g", c(0, 18))
# Example 2: Mitscherlich fertilizer-response parameters
library(nlrFlow)
nl_interpret_parameters("mitscherlich", c(Asym=8, delta=5, k=.03),
                        "kg P2O5/ha", "Mg/ha", c(0, 100))
# Example 3: non-rectangular hyperbola, interpretation sentence in
# Portuguese
library(nlrFlow)
nl_interpret_parameters("nonrectangular_hyperbola",
                        c(Amax=20, alpha=.05, theta=.8, Rd=2),
                        "umol photons/m2/s", "umol CO2/m2/s", c(0, 800),
                        lang="pt")$interpretation
}
