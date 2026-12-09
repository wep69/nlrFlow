% Synced with R/advanced.R for 08C; regenerate with roxygen2 during native validation.
\name{nl_bayes_compare}
\alias{nl_bayes_compare}
\title{Compare Bayesian nonlinear models with PSIS-LOO}
\usage{
nl_bayes_compare(fits, method = c("stacking", "pseudobma"),
  moment_match = FALSE, reloo = FALSE, ..., independent_rows = FALSE,
  seed = NULL)
}
\arguments{
\item{fits}{List of brms-backed nlrfit objects refitted using 08C or later.}
\item{method}{Predictive weighting: stacking or pseudobma (Bayesian bootstrap).}
\item{moment_match}{Request native moment matching, normally requiring save_pars(all=TRUE).}
\item{reloo}{Request native exact refits for problematic observations.}
\item{...}{Named native controls: cores and save_psis only.}
\item{independent_rows}{Explicit confirmation of independent predictive units; named only.}
\item{seed}{Optional seed for weighting; named only, restores caller RNG.}
}
\description{Compare continuous univariate Gaussian/Student identity-link models on identical independent rows. Native retained data, Stan response, and reversed likelihood replay are checked.}
\details{Row-wise LOO is not leave-group-out or leave-future-out. No automatic assertion of independence, units, model adequacy or repair success is made.}
\value{An nlr_bayes_comparison list with native LOO objects, estimates, pointwise diagnostics, sampling evidence, comparison and weights (NULL if screened out).}
\examples{
\dontrun{
# Crop growth, Gaussian observation model. Synthetic independent observations, not field evidence.
set.seed(301)
x <- rep(seq(1,20,length.out=20),each=3)
d <- data.frame(x=x,y=12/(1+exp(-.35*(x-8)))+rnorm(length(x),0,.25))
f <- brms::bf(y ~ exp(a)/(1+exp(-exp(b)*(x-8))), a+b ~ 1, nl=TRUE)
pr <- c(brms::set_prior("normal(2.5,0.5)",nlpar="a"),
        brms::set_prior("normal(-1,0.6)",nlpar="b"),
        brms::set_prior("exponential(1)",class="sigma"))
fit <- nl_bayes(f,d,pr,family=gaussian(),backend="rstan",
                chains=4,iter=2000,cores=1,seed=401,
                save_pars=brms::save_pars(all=TRUE))
# A distinct candidate on precisely the same observed rows.
f_alt <- brms::bf(y ~ exp(a)/(1+exp(-exp(b)*(x-8)))+c0, a+b+c0 ~ 1,nl=TRUE)
pr_alt <- c(pr,brms::set_prior("normal(0,0.5)",nlpar="c0"))
fit_alt <- nl_bayes(f_alt,d,pr_alt,family=gaussian(),backend="rstan",
                    chains=4,iter=2000,cores=1,seed=501,
                    save_pars=brms::save_pars(all=TRUE))
nl_bayes_compare(list(base=fit,offset=fit_alt),independent_rows=TRUE)

# Soil saturation, Gaussian observation model. Synthetic independent observations, not field evidence.
set.seed(302)
x <- rep(seq(1,20,length.out=20),each=3)
d <- data.frame(x=x,y=9*x/(4+x)+rnorm(length(x),0,.25))
f <- brms::bf(y ~ exp(a)*x/(exp(b)+x), a+b ~ 1, nl=TRUE)
pr <- c(brms::set_prior("normal(2,0.5)",nlpar="a"),
        brms::set_prior("normal(1.4,0.6)",nlpar="b"),
        brms::set_prior("exponential(1)",class="sigma"))
fit <- nl_bayes(f,d,pr,family=gaussian(),backend="rstan",
                chains=4,iter=2000,cores=1,seed=402,
                save_pars=brms::save_pars(all=TRUE))
# A distinct candidate on precisely the same observed rows.
f_alt <- brms::bf(y ~ exp(a)*x/(exp(b)+x)+c0, a+b+c0 ~ 1,nl=TRUE)
pr_alt <- c(pr,brms::set_prior("normal(0,0.5)",nlpar="c0"))
fit_alt <- nl_bayes(f_alt,d,pr_alt,family=gaussian(),backend="rstan",
                    chains=4,iter=2000,cores=1,seed=502,
                    save_pars=brms::save_pars(all=TRUE))
nl_bayes_compare(list(base=fit,offset=fit_alt),method="pseudobma",independent_rows=TRUE,seed=42)

# Physiological recovery, Student-t observation model. Synthetic independent observations, not field evidence.
set.seed(303)
x <- rep(seq(1,20,length.out=20),each=3)
d <- data.frame(x=x,y=7*(1-exp(-.2*x))+rnorm(length(x),0,.25))
f <- brms::bf(y ~ exp(a)*(1-exp(-exp(b)*x)), a+b ~ 1, nl=TRUE)
pr <- c(brms::set_prior("normal(2,0.5)",nlpar="a"),
        brms::set_prior("normal(-1.6,0.6)",nlpar="b"),
        brms::set_prior("exponential(1)",class="sigma"))
pr <- c(pr,brms::set_prior("gamma(2,0.1)",class="nu"))
fit <- nl_bayes(f,d,pr,family=brms::student(),backend="rstan",
                chains=4,iter=2000,cores=1,seed=403,
                save_pars=brms::save_pars(all=TRUE))
# A distinct candidate on precisely the same observed rows.
f_alt <- brms::bf(y ~ exp(a)*(1-exp(-exp(b)*x))+c0, a+b+c0 ~ 1,nl=TRUE)
pr_alt <- c(pr,brms::set_prior("normal(0,0.5)",nlpar="c0"))
fit_alt <- nl_bayes(f_alt,d,pr_alt,family=brms::student(),backend="rstan",
                    chains=4,iter=2000,cores=1,seed=503,
                    save_pars=brms::save_pars(all=TRUE))
nl_bayes_compare(list(base=fit,offset=fit_alt),moment_match=TRUE,independent_rows=TRUE)
}
}
