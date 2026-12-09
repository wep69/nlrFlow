# Explicit opt-in: native Stan compilation and sampling required.
stopifnot(requireNamespace("nlrFlow"),requireNamespace("brms"),requireNamespace("loo"),requireNamespace("posterior"))
library(nlrFlow)
set.seed(821)
d <- data.frame(x=seq(.1,3,length.out=30)); d$y <- 4*(1-exp(-1.2*d$x))+rnorm(nrow(d),0,.25)
f <- brms::bf(y~exp(a)*(1-exp(-exp(b)*x)),a+b~1,nl=TRUE)
p <- c(brms::set_prior("normal(1,1)",nlpar="a"),brms::set_prior("normal(0,1)",nlpar="b"),brms::set_prior("exponential(1)",class="sigma"))
backend <- Sys.getenv("NLRFLOW_STAN_BACKEND","cmdstanr")
a <- nl_bayes(f,d,p,backend=backend,chains=4,iter=2000,seed=821,save_pars=brms::save_pars(all=TRUE))
b <- nl_bayes(f,d,c(p,brms::set_prior("gamma(2,0.1)",class="nu")),family=brms::student(),backend=backend,chains=4,iter=2000,seed=822,save_pars=brms::save_pars(all=TRUE))
z <- nl_bayes_compare(list(gaussian=a,student=b),independent_rows=TRUE,seed=823)
stopifnot(inherits(z,"nlr_bayes_comparison"),length(z$diagnostics)==2L,all(vapply(z$audit,function(q) nrow(q$rows)==nrow(d),logical(1))))
if(z$status=="screen_pass") stopifnot(abs(sum(z$weights)-1)<1e-8) else stopifnot(is.null(z$weights),is.null(z$comparison))
print(z$status); print(z$comparison); print(z$weights)
# Native repair paths are deliberately separate; compare initial/final tables.
if(identical(Sys.getenv("NLRFLOW_RUN_LOO_REPAIRS"),"true")) {
  repaired <- nl_bayes_compare(list(gaussian=a,student=b),independent_rows=TRUE,moment_match=TRUE,reloo=TRUE,seed=824)
  print(repaired$diagnostics); print(repaired$status)
}
saveRDS(z,"08C_native_loo.rds"); sessionInfo()
