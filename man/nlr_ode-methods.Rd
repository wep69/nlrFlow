\name{nlr_ode-methods}
\alias{nlr_ode-methods}
\alias{print.nlr_ode}
\alias{summary.nlr_ode}
\alias{as.data.frame.nlr_ode}
\alias{[.nlr_ode}
\title{Inspection and extraction methods for the nlr_ode result of nl_ode_solve().}
\description{Inspection and extraction methods for the nlr_ode result of nl_ode_solve().}
\usage{
\method{print}{nlr_ode}(x, ...)
\method{summary}{nlr_ode}(object, ...)
\method{as.data.frame}{nlr_ode}(x, row.names = NULL, optional = FALSE, ...)
\method{[}{nlr_ode}(x, i, j, ..., drop = TRUE)
}
\arguments{
\item{x}{An nlr_ode object.}
\item{object}{An nlr_ode object.}
\item{row.names}{Optional row names for conversion.}
\item{optional}{Passed to as.data.frame for the stored solution.}
\item{i}{Row index of the solution matrix.}
\item{j}{Column index of the solution matrix.}
\item{...}{Additional arguments to conversion or matrix extraction; unused in print and summary.}
\item{drop}{Whether to simplify a subset, as for a matrix.}
}
\details{The solution contains the requested time grid and state columns, plus auxiliary output when supplied by the solver. Subsetting delegates to the solution matrix; row and column indices refer to that matrix. Summary retains audit and backend evidence, which can be incomplete or not requested. Finite values at requested times do not establish numerical accuracy or conservation throughout the integration.}
\value{Printing invisibly returns the input. Summary returns a list with method, engine, states, parameters, time range, solution, audit and backend record. Conversion returns a data frame; subsetting returns the corresponding matrix subset or simplified value.}
