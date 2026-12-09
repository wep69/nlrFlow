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
\item{...}{Backend-specific arguments where supported; multi-model ANOVA, additional model.frame arguments, and extra arguments to specialized/custom prediction are refused.}
}
\details{Prediction is point-only; interval requests other than none and se.fit = TRUE are refused. Use nl_predict() for supported uncertainty calculations. logLik, AIC and BIC reject resistant and quantile fits and do not establish likelihood comparability; use nl_compare() for checked comparisons. Summary, information criteria, confidence intervals and ANOVA require the applicable design contract. Multi-model anova is refused; use nl_lrt() with explicit nesting. Single-fit anova may return only a residual line. model.frame returns verified NLS estimation rows, not a transformed design matrix, and refuses additional arguments. Native summaries and coefficients are not a convergence or inferential certificate. See vcov.nlrfit for covariance adapters.}
\value{Printing invisibly returns the input. Other methods return native coefficients, summaries, predictions, fitted values, residuals, likelihood or fit statistics, or confidence intervals as supported. nobs returns a checked scalar count. anova returns a native ANOVA or residual-only table. model.frame returns the verified estimation data frame.}
