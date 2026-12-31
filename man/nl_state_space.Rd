% Synchronized with roxygen source in 07E; regenerate before release.
\name{nl_state_space}
\alias{nl_state_space}
\title{Fit a continuous-time stochastic state-space model through ctsmTMB}
\usage{
nl_state_space(model, data, method = "ekf", ...)
}
\arguments{
\item{model}{Configured ctsmTMB R6 object or builder.}
\item{data}{Numeric data frame; finite strictly increasing t, with NA forwarded unchanged.}
\item{method}{Native filtering method.}
\item{...}{Additional native estimate arguments.}
}
\value{An nlr_state_space object with native fit, time grid, missingness and backend evidence.}
\description{Retains native state and observation outputs, without interchanging prior, posterior and smoothed estimates. Return is not proof of convergence.}
\references{
Kristensen, K., Nielsen, A., Berg, C. W., Skaug, H. and Bell, B. M.
(2016). TMB: Automatic differentiation and Laplace approximation.
\emph{Journal of Statistical Software}, 70(5), 1--21.
\doi{10.18637/jss.v070.i05}

Vetter, P., Moller, J., Thygesen, U., Bacher, P. and Madsen, H. (2026).
ctsmTMB: Continuous Time Stochastic Modelling using TMB. R package.
\doi{10.32614/CRAN.package.ctsmTMB}

Jazwinski, A. H. (1970). \emph{Stochastic Processes and Filtering
Theory}. Academic Press.
}
\examples{
# Example 1: regular grid; data setup runs, ctsmTMB fit is declared
library(nlrFlow)
builder <- function(m) {
  m$addSystem(dx ~ theta * (mu - x) * dt + sigma_x * dw)
  m$addObs(y ~ x); m$setVariance(y ~ sigma_y^2)
  m$setParameter(theta = c(initial = 1, lower = .01, upper = 10), mu = 1,
                 sigma_x = c(initial = .2, lower = .001, upper = 2),
                 sigma_y = .1)
  m$setInitialState(list(mean = 1, cov = .04)); m
}
make_data <- function(t, seed, sx = .2, sy = .1) {
  set.seed(seed)
  x <- numeric(length(t)); x[1] <- rnorm(1, 1, .2)
  for (i in 2:length(t)) {
    a <- exp(-(t[i] - t[i - 1]))
    x[i] <- 1 + a * (x[i - 1] - 1) +
      rnorm(1, 0, sx * sqrt((1 - a^2)/2))
  }
  data.frame(t = t, y = x + rnorm(length(t), 0, sy))
}
regular <- make_data(seq(0, 12, by = .2), seed = 71)
head(regular)
\dontrun{
fit1 <- nl_state_space(builder, regular)
}
# Example 2: irregular sampling times, same Ornstein-Uhlenbeck system
library(nlrFlow)
builder <- function(m) {
  m$addSystem(dx ~ theta * (mu - x) * dt + sigma_x * dw)
  m$addObs(y ~ x); m$setVariance(y ~ sigma_y^2)
  m$setParameter(theta = c(initial = 1, lower = .01, upper = 10), mu = 1,
                 sigma_x = c(initial = .2, lower = .001, upper = 2),
                 sigma_y = .1)
  m$setInitialState(list(mean = 1, cov = .04)); m
}
make_data <- function(t, seed, sx = .2, sy = .1) {
  set.seed(seed)
  x <- numeric(length(t)); x[1] <- rnorm(1, 1, .2)
  for (i in 2:length(t)) {
    a <- exp(-(t[i] - t[i - 1]))
    x[i] <- 1 + a * (x[i - 1] - 1) +
      rnorm(1, 0, sx * sqrt((1 - a^2)/2))
  }
  data.frame(t = t, y = x + rnorm(length(t), 0, sy))
}
set.seed(72)
irregular <- make_data(c(0, cumsum(runif(60, .1, .4))), seed = 72)
head(irregular)
\dontrun{
fit2 <- nl_state_space(builder, irregular)
}
# Example 3: missing observations forwarded unchanged as NA
library(nlrFlow)
builder <- function(m) {
  m$addSystem(dx ~ theta * (mu - x) * dt + sigma_x * dw)
  m$addObs(y ~ x); m$setVariance(y ~ sigma_y^2)
  m$setParameter(theta = c(initial = 1, lower = .01, upper = 10), mu = 1,
                 sigma_x = c(initial = .2, lower = .001, upper = 2),
                 sigma_y = .1)
  m$setInitialState(list(mean = 1, cov = .04)); m
}
make_data <- function(t, seed, sx = .2, sy = .1) {
  set.seed(seed)
  x <- numeric(length(t)); x[1] <- rnorm(1, 1, .2)
  for (i in 2:length(t)) {
    a <- exp(-(t[i] - t[i - 1]))
    x[i] <- 1 + a * (x[i - 1] - 1) +
      rnorm(1, 0, sx * sqrt((1 - a^2)/2))
  }
  data.frame(t = t, y = x + rnorm(length(t), 0, sy))
}
gaps <- make_data(seq(0, 18, by = .3), seed = 73)
gaps$y[seq(8, 55, 7)] <- NA
sum(is.na(gaps$y))
\dontrun{
fit3 <- nl_state_space(builder, gaps)
}
}
