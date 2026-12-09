# Native replay after local installation. No external Bayesian engine needed for these controls.
library(nlrFlow)
g <- 1-exp(-.3*(1:6)); v <- 1/(1+sum(g^2))
prior <- function() c(A=rnorm(1)); sim <- function(theta) rnorm(6,theta[1]*g,1)
exact <- function(data,n_draws,seed) list(draws=cbind(A=rnorm(n_draws,v*sum(g*data),sqrt(v))),status="ok",dependence="iid")
laplace <- function(data,n_draws,seed) {
  a <- nl_bayes_approx(function(p) sum((data-p[1]*g)^2)/2+p[1]^2/2,start=c(A=0))$fit
  list(draws=cbind(A=rnorm(n_draws,a$mode[1],sqrt(a$covariance[1,1]))),status="ok",dependence="iid")
}
under <- function(data,n_draws,seed) list(draws=cbind(A=rnorm(n_draws,v*sum(g*data),.3*sqrt(v))),status="ok",dependence="iid")
q <- function(theta,data) c(A=unname(theta[1]), loglik=sum(dnorm(data,theta[1]*g,1,log=TRUE)))
z <- nl_sbc(prior,sim,list(exact=exact,laplace=laplace,under=under),n_sim=500,n_draws=99,quantity=q,seed=8205)
print(z$screen); print(z$coverage); write.csv(z$attempts,"08E_attempts.csv",row.names=FALSE)
write.csv(z$ranks,"08E_ranks.csv",row.names=FALSE); saveRDS(z,"08E_native_sbc.rds")
pdf("08E_rank_histograms.pdf"); for(m in z$screen$method) for(qn in z$config$quantity_names) plot(z,m,qn); dev.off()
sessionInfo()
