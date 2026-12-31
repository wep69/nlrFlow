\name{nlrfit-methods}
\alias{nlrfit-methods}
\alias{print.nlrfit}
\alias{summary.nlrfit}
\alias{coef.nlrfit}
\alias{predict.nlrfit}
\alias{fitted.nlrfit}
\alias{residuals.nlrfit}
\alias{logLik.nlrfit}
\alias{AIC.nlrfit}
\alias{BIC.nlrfit}
\alias{nobs.nlrfit}
\alias{deviance.nlrfit}
\alias{df.residual.nlrfit}
\alias{confint.nlrfit}
\alias{anova.nlrfit}
\alias{model.frame.nlrfit}
\title{Methods for the wrapped nonlinear fit. Native outputs depend on the selected backend.}
\description{Methods for the wrapped nonlinear fit. Native outputs depend on the selected backend.}
\usage{
\method{print}{nlrfit}(x, ...)
\method{summary}{nlrfit}(object, ...)
\method{coef}{nlrfit}(object, ...)
\method{predict}{nlrfit}(object, newdata = NULL, interval = NULL, se.fit = NULL, ...)
\method{fitted}{nlrfit}(object, ...)
\method{residuals}{nlrfit}(object, ...)
\method{logLik}{nlrfit}(object, ...)
\method{AIC}{nlrfit}(object, ..., k = 2)
\method{BIC}{nlrfit}(object, ...)
\method{nobs}{nlrfit}(object, ...)
\method{deviance}{nlrfit}(object, ...)
\method{df.residual}{nlrfit}(object, ...)
\method{confint}{nlrfit}(object, parm = NULL, level = 0.95, ...)
\method{anova}{nlrfit}(object, ...)
\method{model.frame}{nlrfit}(formula, ...)
}
\arguments{
\item{x}{An nlrfit object for printing.}
\item{object}{An nlrfit object wrapping a native fitted model.}
\item{formula}{An nlrfit object for model.frame.}
\item{newdata}{Optional data frame for point prediction.}
\item{interval}{NULL or none only.}
\item{se.fit}{NULL or FALSE for point prediction; TRUE is refused.}
\item{k}{AIC penalty supplied to the native backend.}
\item{parm}{Parameter selection passed to the native confint method.}
\item{level}{Confidence level for native confidence intervals.}
\item{...}{Backend-specific arguments where supported; multi-model ANOVA, additional
model.frame arguments, and extra arguments to specialized/custom prediction are refused.}
}
\details{Prediction is point-only; interval requests other than none and
se.fit = TRUE are refused. Use nl_predict() for supported uncertainty
calculations. logLik, AIC and BIC reject resistant, quantile, nlsr and
drcte fits and do not establish likelihood comparability; use nl_compare()
for checked comparisons. For \code{engine = "nlsr"},
prediction/fitted/residuals/deviance are computed from the recorded formula
and coefficients because the native object has no such methods; for
\code{engine = "drcte"}, prediction is the native cumulative event
proportion and nobs counts interval rows, not seeds. Native drcte
covariance/confidence intervals remain on the object in \code{$fit}.
Summary, information criteria, confidence intervals and ANOVA require the
applicable design contract. Multi-model anova is refused; use nl_lrt() with
explicit nesting. Single-fit anova may return only a residual line.
model.frame returns verified NLS estimation rows, not a transformed design
matrix, and refuses additional arguments. Native summaries and coefficients
are not a convergence or inferential certificate. See vcov.nlrfit for
covariance adapters.}
\value{Printing invisibly returns the input. Other methods return native coefficients,
summaries, predictions, fitted values, residuals, likelihood or fit statistics, or
confidence intervals as supported. nobs returns a checked scalar count. anova returns a
native ANOVA or residual-only table. model.frame returns the verified estimation data
frame.}
\examples{
# Example 1: base-engine coefficients and predictions
d1 <- data.frame(x=1:15); d1$y <- 8*d1$x/(2+d1$x)+0.01*sin(d1$x)
f1 <- nl_fit(y~a*x/(b+x),d1,start=list(a=7,b=1),engine="nls")
coef(f1); head(predict(f1))
# Example 2: nlsr adapter methods, guarded when absent
d2 <- data.frame(x=1:15); d2$y <- 2+9*exp(-0.25*d2$x)+0.01*cos(d2$x)
if (requireNamespace("nlsr",quietly=TRUE)) {
  f2 <- nl_fit(y~plateau+amplitude*exp(-k*x),d2,
    start=list(plateau=1,amplitude=8,k=0.2),engine="nlsr")
  coef(f2); deviance(f2); f2$fit_status$state
}
# Example 3: drcte cumulative-proportion prediction, guarded
d3 <- data.frame(timeBef=0:9,timeAf=c(1:9,Inf),
                 nSeeds=c(0,1,3,6,8,5,3,1,0,3))
if (requireNamespace("drcte",quietly=TRUE)) {
  f3 <- nl_fit(nSeeds~timeBef+timeAf,d3,engine="drcte")
  coef(f3); predict(f3)
}
}
