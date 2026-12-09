obs <- nl_data("okra_growth_means")$fruit_length
prior <- function(n) cbind(Asym=runif(n,15,25),k=runif(n,.1,1),xmid=runif(n,1,8))
sim <- function(p) p["Asym"]*exp(-exp(-p["k"]*((1:10)-p["xmid"]))) + rnorm(10,0,.5)
nl_abc(obs,sim,prior,function(z)c(mean=mean(z),sd=sd(z),max=max(z)),n_sim=2000)
nl_abc(c(1,2,4,7),function(p)p[1]*(1-exp(-p[2]*(1:4))),function(n)cbind(A=runif(n,5,10),k=runif(n,.1,1)),function(z)c(z),n_sim=1000)
nl_abc(c(.4,.3,.2),function(p)exp(-p[1]*(1:3))+rnorm(3,0,p[2]),function(n)cbind(k=runif(n,.01,2),sd=runif(n,.01,.3)),function(z)c(mean(z),diff(range(z))),n_sim=1000)
