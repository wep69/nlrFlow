\name{nl_lrt}
\alias{nl_lrt}
\title{Likelihood-ratio test for explicitly nested models}
\description{Performs an approximate nonlinear F test (default) or asymptotic Gaussian likelihood-ratio test after the user explicitly declares mathematical nesting. Both require regular interior parameter values and compatible Gaussian NLS likelihoods.}
\usage{nl_lrt(reduced, full, nested=FALSE, test=c("F","LRT"))}
\arguments{
  \item{reduced}{Reduced `nlrfit`.}
  \item{full}{Full `nlrfit`.}
  \item{nested}{Must be explicitly set to `TRUE`; otherwise the test is blocked.}
  \item{test}{Approximate nonlinear F test or asymptotic Gaussian likelihood-ratio test.}
}
\value{A data frame with statistic, degrees of freedom and p-value.}
\examples{
# Fertilizer response: unrestricted baseline versus zero baseline, F test.
x <- rep(1:20,2); d <- data.frame(x=x,y=10*x/(4+x)+.1*sin(seq_along(x)))
f0 <- nl_fit(y~a*x/(b+x),d,list(a=9,b=3),engine="nls")
f1 <- nl_fit(y~a*x/(b+x)+c0,d,list(a=9,b=3,c0=.1),engine="nls")
nl_lrt(f0,f1,nested=TRUE,test="F")
# Physiological recovery: nested nonzero baseline, likelihood-ratio test.
x <- 1:40; d <- data.frame(x=x,y=8*(1-exp(-.2*x))+.3+.1*cos(x))
g0 <- nl_fit(y~a*(1-exp(-k*x)),d,list(a=8,k=.2),engine="nls")
g1 <- nl_fit(y~a*(1-exp(-k*x))+c0,d,list(a=8,k=.2,c0=.1),engine="nls")
nl_lrt(g0,g1,nested=TRUE,test="LRT")
# Negative control: equal-dimensional models are not a valid nested test.
err <- try(nl_lrt(f0,f0,nested=TRUE),silent=TRUE)
stopifnot(inherits(err,"try-error"))
}
