# Growth: finite-grid contrast between times within one fit.
d <- data.frame(x=1:25); d$y <- 12/(1+exp(-.3*(d$x-10)))+.05*sin(d$x)
f <- nl_fit(y~a/(1+exp(-k*(x-tm))),d,list(a=11,k=.25,tm=9),engine="nls")
nl_curve_test(f,newdata=data.frame(x=c(10,15)),reference=data.frame(x=c(5,10)))
# Fertility: nested saturation curves with and without a baseline.
x <- rep(1:20,2); d <- data.frame(x=x,y=8*x/(4+x)+.3+.05*cos(seq_along(x)))
f0 <- nl_fit(y~a*x/(b+x),d,list(a=8,b=3),engine="nls")
f1 <- nl_fit(y~a*x/(b+x)+c0,d,list(a=8,b=3,c0=.1),engine="nls")
nl_curve_test(f0,f1,nested=TRUE)
# Infiltration: paired mean response differences at two times.
d <- data.frame(x=1:30); d$y <- 120*(1-exp(-.08*d$x))+.2*sin(d$x)
f <- nl_fit(y~a*(1-exp(-k*x)),d,list(a=110,k=.07),engine="nls")
nl_curve_test(f,newdata=data.frame(x=c(10,20)),reference=data.frame(x=c(3,7)),adjust="bonferroni")
