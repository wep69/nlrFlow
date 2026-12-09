\name{nl_conformal}
\alias{nl_conformal}
\title{Split conformal prediction for nonlinear regression}
\description{Creates finite-sample split-conformal prediction intervals by refitting an `nlrfit` on a proper training subset and calibrating absolute residual scores on held-out observations. The returned interval concerns future observations, not uncertainty of the conditional mean curve. Too few calibration scores produce unbounded intervals. A nominal coverage claim requires a prespecified training procedure and exchangeability; predictions on original rows are not independent coverage assessments. The response is removed from prediction data.}
\usage{nl_conformal(object, newdata = NULL, alpha = 0.05, calibration_fraction = 0.25, seed = 20260817, indices = NULL, prespecified = FALSE)}
\arguments{
  \item{object}{Refit-capable `nlrfit` object.}
  \item{newdata}{Data frame for prediction; defaults to the original data.}
  \item{alpha}{Miscoverage probability.}
  \item{calibration_fraction}{Fraction allocated to calibration.}
  \item{seed}{Random seed controlling the split.}
  \item{indices}{Optional explicit calibration-row indices chosen independently of outcomes.}
  \item{prespecified}{Analyst declaration that model choices and preprocessing were fixed independently of held-out outcomes; exchangeability is additionally required.}
}
\value{An `nlr_conformal` object containing predictions and intervals.}
\examples{
# Independent simulated plants: finite split-conformal interval.
set.seed(41); x <- rep(1:20,each=5)
d <- data.frame(x=x,y=12/(1+exp(-.3*(x-10)))+rnorm(length(x),0,.4))
f <- nl_fit(y~a/(1+exp(-k*(x-tm))),d,list(a=11,k=.25,tm=9),engine="nls")
nl_conformal(f,newdata=data.frame(x=c(5,10,15)),alpha=.1,prespecified=TRUE)
# Independent simulated soil cores: deliberately inadequate calibration size.
set.seed(42); x <- 1:24
d <- data.frame(x=x,y=8*x/(4+x)+rnorm(length(x),0,.15))
f <- nl_fit(y~a*x/(b+x),d,list(a=7,b=3),engine="nls")
nl_conformal(f,newdata=data.frame(x=12),alpha=.05,indices=1:5,prespecified=TRUE)
# Independent simulated plots: fixed calibration rows selected by design.
set.seed(43); x <- rep(seq(0,100,by=5),each=4)
d <- data.frame(x=x,y=8-5*exp(-.025*x)+rnorm(length(x),0,.2))
f <- nl_fit(y~a-b*exp(-k*x),d,list(a=8,b=5,k=.02),engine="nls")
nl_conformal(f,newdata=data.frame(x=c(20,50,80)),alpha=.1,indices=seq(1,nrow(d),by=4),prespecified=TRUE)
}
