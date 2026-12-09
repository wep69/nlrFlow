# Run from package root after pkgload::load_all('.'). Native replay only.
ref <- read.csv('inst/metadata/validation_10B/10B_exact.csv')
for (nm in unique(ref$scenario)) {
  d <- subset(ref,scenario==nm); tt <- unique(d$time)
  cfg <- switch(nm,
    decay=list(y=c(N=100),p=log(c(k=.1)),f=function(t,y,p) list(-exp(p[[1]])*y)),
    logistic=list(y=c(B=1),p=log(c(r=.3,K=20)),f=function(t,y,p) list(exp(p[[1]])*y*(1-y/exp(p[[2]])))),
    pools=list(y=c(N=100,P=0),p=log(c(k=.2)),f=function(t,y,p) {v<-exp(p[[1]])*y[[1]];list(c(-v,v))}),
    recovery=list(y=c(A=5),p=log(c(k=.3,A=30)),f=function(t,y,p) list(exp(p[[1]])*(exp(p[[2]])-y))),
    confounded=list(y=c(N=100),p=log(c(a=.2,b=.5)),f=function(t,y,p) list(-exp(sum(p))*y)))
  ix <- cbind(match(d$time,tt),d$state_index,d$parameter_index)
  for(m in c('forward','finite_difference')) {
    z <- nl_ode_sensitivity(cfg$y,tt,cfg$f,cfg$p,method=m)
    err <- max(abs(z$sensitivity[ix]-d$sensitivity)/(1e-5+1e-3*abs(d$sensitivity)))
    stopifnot(is.finite(err),err<=1)
    cat(nm,m,'scaled max error',err,'\n')
  }
}
print(sessionInfo())
