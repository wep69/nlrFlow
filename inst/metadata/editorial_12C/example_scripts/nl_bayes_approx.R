# Conditional amplitude posterior for crop growth (known rate and residual SD).
x <- 1:6; y <- c(2,4,6,7,8,9); g <- 1-exp(-.3*x)
nl_bayes_approx(function(p) sum((y-p[1]*g)^2)/2+p[1]^2/200, start=c(A=8))
# Soil: log rate with a prior on log rate (no additional Jacobian).
x <- 1:5; y <- c(.9,.65,.5,.4,.25)
nl_bayes_approx(function(p) sum((y-exp(-exp(p[1])*x))^2)/.02+p[1]^2/2, start=c(log_k=-1))
# Physiology: correlated Gaussian posterior in two coordinates.
H <- matrix(c(4,1,1,3),2); m <- c(a=2,b=1)
nl_bayes_approx(function(p) drop(crossprod(p-m,H%*%(p-m)))/2, start=c(a=0,b=0))
