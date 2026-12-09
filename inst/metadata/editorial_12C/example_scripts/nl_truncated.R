# Synthetic growth with lower truncation at 2.
set.seed(81); x <- rep(1:20,each=10)
d <- data.frame(x=x,y=12/(1+exp(-.3*(x-10)))+rnorm(length(x)))
d <- subset(d,y>2)
nl_truncated(y~a/(1+exp(-k*(x-tm))),d,c(a=12,k=.3,tm=10),2,Inf,1)
# Synthetic fertilizer response with upper truncation at 7.
set.seed(82); x <- rep(seq(0,200,by=10),each=10)
d <- data.frame(x=x,y=8-5*exp(-.02*x)+rnorm(length(x),0,.5))
d <- subset(d,y<7)
nl_truncated(y~a-b*exp(-k*x),d,c(a=8,b=5,k=.02),-Inf,7,.5)
# Synthetic light response with two-sided truncation.
set.seed(83); x <- rep(seq(0,1000,by=50),each=10)
d <- data.frame(x=x,y=25*x/(200+x)-2+rnorm(length(x)))
d <- subset(d,y>0 & y<18)
nl_truncated(y~a*x/(b+x)-r,d,c(a=25,b=200,r=2),0,18,1)
