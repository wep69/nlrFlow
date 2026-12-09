# Synthetic crop growth: optimize.
set.seed(610)
x <- 1:20; y <- 12/(1+exp(-.35*(x-8)))+rnorm(length(x),0,.25)
code <- BayesRTMB::rtmb_code(
  setup={X <- .data$x; Y <- .data$y},
  parameters={a <- Dim(); b <- Dim(); sigma <- Dim(lower=0)},
  transform={x <- X; mu <- exp(a)/(1+exp(-exp(b)*(x-8)))},
  model={Y ~ normal(mu,sigma); a ~ normal(2.5,0.5);
          b ~ normal(-1,0.6); sigma ~ exponential(1)})
mdl <- BayesRTMB::rtmb_model(data=data.frame(x=x,y=y),code=code)
nl_bayes_rtmb(mdl,method="optimize")

# Synthetic soil saturation: variational.
set.seed(611)
x <- 1:20; y <- 9*x/(4+x)+rnorm(length(x),0,.25)
code <- BayesRTMB::rtmb_code(
  setup={X <- .data$x; Y <- .data$y},
  parameters={a <- Dim(); b <- Dim(); sigma <- Dim(lower=0)},
  transform={x <- X; mu <- exp(a)*x/(exp(b)+x)},
  model={Y ~ normal(mu,sigma); a ~ normal(2,0.5);
          b ~ normal(1.4,0.6); sigma ~ exponential(1)})
mdl <- BayesRTMB::rtmb_model(data=data.frame(x=x,y=y),code=code)
nl_bayes_rtmb(mdl,method="variational")

# Synthetic physiological recovery: optimize.
set.seed(612)
x <- 1:20; y <- 7*(1-exp(-.2*x))+rnorm(length(x),0,.25)
code <- BayesRTMB::rtmb_code(
  setup={X <- .data$x; Y <- .data$y},
  parameters={a <- Dim(); b <- Dim(); sigma <- Dim(lower=0)},
  transform={x <- X; mu <- exp(a)*(1-exp(-exp(b)*x))},
  model={Y ~ normal(mu,sigma); a ~ normal(2,0.5);
          b ~ normal(-1.6,0.6); sigma ~ exponential(1)})
mdl <- BayesRTMB::rtmb_model(data=data.frame(x=x,y=y),code=code)
nl_bayes_rtmb(mdl,method="optimize")
