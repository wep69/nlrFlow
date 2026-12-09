# Run after installing nlrFlow from this source. Optional BayesRTMB native integration.
library(nlrFlow)
x <- 1:6; y <- c(2,4,6,7,8,9)
g <- list(crop=1-exp(-.3*x),soil=x/(2+x),physiology=plogis(.8*(x-3)))
sig <- c(1,.7,1.4)
for(i in seq_along(g)) {
  u <- g[[i]]; s <- sig[i]; v <- 1/(sum(u^2)/s^2+.01); m <- v*sum(u*y)/s^2
  z <- nl_bayes_approx(function(p) sum((y-p[1]*u)^2)/(2*s^2)+p[1]^2/200,start=c(A=8))$fit
  stopifnot(abs(z$mode-m)<1e-4,abs(z$covariance[1,1]-v)<1e-4); print(z$diagnostics)
}
prior <- function(n) cbind(theta=rnorm(n,0,2)); sim <- function(p) unname(rnorm(1,p[1],1))
for(e in c(.1,.5,1)) {
  z <- nl_abc(1.5,sim,prior,identity,n_sim=100000,seed=8104,scale=1,epsilon=e,strict=TRUE)
  w <- function(t) dnorm(t,0,2)*(pnorm(1.5+e-t)-pnorm(1.5-e-t))
  a <- integrate(w,-20,20)$value; m <- integrate(function(t)t*w(t),-20,20)$value/a
  v <- integrate(function(t)(t-m)^2*w(t),-20,20)$value/a
  print(c(epsilon=e,acceptance=z$acceptance_rate,mean=mean(z$accepted),variance=var(drop(z$accepted)),target_mean=m,target_variance=v))
  stopifnot(abs(mean(z$accepted)-m)<5*sqrt(v/nrow(z$accepted)))
}
if(identical(Sys.getenv('NLRFLOW_RUN_BAYESRTMB'),'true')) {
  stopifnot(requireNamespace('BayesRTMB',quietly=TRUE))
  # Native conditional amplitude target with proper prior and known residual SD.
  code <- BayesRTMB::rtmb_code(setup={Y <- .data$y; G <- .data$g},
    parameters={A <- Dim()}, model={Y ~ normal(A*G,1); A ~ normal(0,10)})
  mdl <- BayesRTMB::rtmb_model(data=data.frame(y=y,g=g[[1]]),code=code)
  fit <- list(map=nl_bayes_approx(mdl,'laplace',num_estimate=3,seed=8104),
    mf=nl_bayes_approx(mdl,'advi',variational_family='meanfield',seed=8104),
    fr=nl_bayes_approx(mdl,'advi',variational_family='fullrank',seed=8104),
    nuts=nl_bayes_rtmb(mdl,'sample',seed=8104))
  for(z in fit) print(z$fit$summary())
  # Inspect native summary/ELBO and compare to analytic m and v; no automated certification.
  print(c(mean=sum(g[[1]]*y)/(sum(g[[1]]^2)+.01),variance=1/(sum(g[[1]]^2)+.01)))
  saveRDS(fit,'08D_native_bayesrtmb.rds')
}
sessionInfo()
