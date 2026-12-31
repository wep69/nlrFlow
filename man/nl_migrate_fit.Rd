\name{nl_migrate_fit}
\alias{nl_migrate_fit}
\title{Migrate a supported legacy nonlinear fit}
\usage{nl_migrate_fit(object)}
\arguments{\item{object}{A trusted nlrfit object, for example from a local RDS file.}}
\value{An nlrfit with the current object schema, or an error requiring refit.}
\description{Validate a current fit or migrate an eligible 03C/03D built-in NLS fit without refitting. Original execution identity and evidence are preserved.}
\details{Requires the original sample mapping, backend record, convergence evidence and matching R/backend versions. Unsupported legacy objects require a refit. RDS files from untrusted sources must not be loaded. No scientific certification is implied.}
\references{Peng RD (2011) Reproducible Research in Computational Science. Science 334(6060):1226-1227. doi:10.1126/science.1213847. Wickham H et al. (2019) Welcome to the Tidyverse. Journal of Open Source Software 4(43):1686. doi:10.21105/joss.01686.}
\examples{
# Example 1: validate a current fit in memory (no refit)
library(nlrFlow)
d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15))
f <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls")
nl_migrate_fit(f)
# Example 2: round-trip through a local RDS file, then migrate
library(nlrFlow)
d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15))
f <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls")
path <- tempfile(fileext=".rds")
saveRDS(f, path)
restored <- nl_migrate_fit(readRDS(path)); unlink(path)
restored
# Example 3: fit carrying explicit design metadata
library(nlrFlow)
d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15))
d$id <- seq_len(nrow(d))
g <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls",
            design=list(type="custom", experimental_unit="id",
                        observational_unit="id", resampling_unit="id"))
nl_migrate_fit(g)
}
