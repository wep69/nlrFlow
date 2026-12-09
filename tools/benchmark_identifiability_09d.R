# Native replay, not executed in the development environment.
pkgload::load_all(".")
for(x in list(early=seq(.01,.1,length.out=20),wide=seq(.1,30,length.out=20),single=rep(1,20))) {
  d <- data.frame(x=x,y=0); b <- c(A=8,k=.3)
  z <- nl_structural_identify(y~A*(1-exp(-k*x)),d,b,rel_step=1e-6)
  J <- z$jacobian*sqrt(seq(1,2,length.out=20))
  print(nlrFlow:::.nl_information_screen(J,.2))
}
r <- rbind(a=c(0,1),b=c(0,1))
for(fun in list(function(p)p[1]+2*p[2],function(p)p[1]*p[2],function(p)p[1])) {
  z <- nl_sensitivity(fun,r,"sobol",n=60000,B=60,seed=191209)
  print(z$indices); print(z$monte_carlo)
}
print(sessionInfo())
