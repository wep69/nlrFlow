# Growth rate: quadratic surrogate, distinct test grid.
X <- expand.grid(A=seq(15,22,length.out=8),k=seq(.2,.7,length.out=8))
s <- nl_surrogate(X,with(X,A*k/exp(1)),"quadratic")
V <- expand.grid(A=c(15.5,19.5,21.5),k=c(.23,.45,.68))
nl_surrogate_validate(s,V,with(V,A*k/exp(1)))
# Sorption: GP, new parameter combinations inside the training domain.
set.seed(45)
X <- data.frame(qmax=runif(50,300,800),K=runif(50,.02,.5))
s <- nl_surrogate(X,with(X,qmax*K*10/(1+K*10)),"gp")
V <- data.frame(qmax=c(420,570,740),K=c(.08,.18,.37))
nl_surrogate_validate(s,V,with(V,qmax*K*10/(1+K*10)))
# Photosynthesis: GP prediction on an extrapolation stress test.
set.seed(46)
X <- data.frame(Amax=runif(50,10,50),alpha=runif(50,.01,.2))
s <- nl_surrogate(X,with(X,Amax*alpha*1000/(Amax+alpha*1000)),"gp")
V <- data.frame(Amax=c(55,60,65),alpha=c(.12,.17,.23))
nl_surrogate_validate(s,V,with(V,Amax*alpha*1000/(Amax+alpha*1000)))
