\name{vcov.nlrfit}
\alias{vcov.nlrfit}
\title{Covariance of fixed-effect nonlinear least-squares coefficients}
\usage{
\method{vcov}{nlrfit}(object, ...,
  type = c("model", "HC0", "HC1", "HC2", "HC3", "CR0", "CR1"),
  cluster = NULL, details = FALSE)
}
\arguments{
\item{object}{An nlrfit with verified NLS, GNLS or NLME estimation rows.}
\item{...}{No additional arguments are supported.}
\item{type}{Model-based, HC0-HC3 or CR0-CR1 covariance.}
\item{cluster}{Column name of independent cluster identifiers for CR methods.}
\item{details}{Return a list including the covariance and its evidence contract.}
}
\value{A named covariance matrix, or a list with diagnostics and assumptions.}
\description{Computes local covariance for converged, verified fixed-effect NLS fits.}
\details{Sandwich variants use Gauss-Newton bread and local leverage, not an exact nonlinear Hessian or a guarantee of coverage. Model-based covariance assumes independent errors with relative inverse-variance weights. HC variants assume independent rows; CR variants assume independent clusters. GNLS supports only model covariance for complete rows and constant mean parameters. NLME model covariance is the native fixed-effect covariance, not covariance of individual coefficients; details reports random-effect matrices separately. Declared designs and other backends require separate adapters. Near-boundary, rank-deficient and unverified fits are refused.}
\examples{
x <- rep(seq(1, 12, length.out=10), 24)
d <- data.frame(x=x, y=8*x/(2+x)+0.08*sin(seq_along(x)),
                g=rep(1:24, each=10))
f <- nl_fit(y~a*x/(b+x), d, start=list(a=7,b=1), engine="nls")
vcov(f)
vcov(f, type="HC3", details=TRUE)
vcov(f, type="CR1", cluster="g")
}
