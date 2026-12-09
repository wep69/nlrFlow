\name{nl_migrate_fit}
\alias{nl_migrate_fit}
\title{Migrate a supported legacy nonlinear fit}
\usage{nl_migrate_fit(object)}
\arguments{\item{object}{A trusted nlrfit object, for example from a local RDS file.}}
\value{An nlrfit with the current object schema, or an error requiring refit.}
\description{Validate a current fit or migrate an eligible 03C/03D built-in NLS fit without refitting. Original execution identity and evidence are preserved.}
\details{Requires the original sample mapping, backend record, convergence evidence and matching R/backend versions. Unsupported legacy objects require a refit. RDS files from untrusted sources must not be loaded. No scientific certification is implied.}
\examples{
d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15)))+0.01*cos(1:15))
f <- nl_fit(y~a*(1-exp(-k*x)),d,start=list(a=3,k=0.2),engine="nls")
nl_migrate_fit(f)
path <- tempfile(fileext=".rds")
saveRDS(f,path)
restored <- nl_migrate_fit(readRDS(path)); unlink(path)
d$id <- seq_len(nrow(d))
g <- nl_fit(y~a*(1-exp(-k*x)),d,start=list(a=3,k=0.2),engine="nls",
  design=list(type="custom",experimental_unit="id",observational_unit="id",
              resampling_unit="id"))
nl_migrate_fit(g)
}
