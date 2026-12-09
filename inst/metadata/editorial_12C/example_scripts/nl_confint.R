# Wald intervals for growth parameters.
f <- nl_fit(data=nl_data("okra_growth_means"),model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls")
nl_confint(f,"wald")
# Profile likelihood for synthetic saturating soil response.
x <- rep(1:20,2); d <- data.frame(x=x,y=8*x/(3+x)+.1*sin(seq_along(x)))
g <- nl_fit(y~a*x/(b+x),d,list(a=7,b=2),engine="nls")
nl_confint(g,"profile")
# Case bootstrap of simulated independent physiological endpoints.
set.seed(72); x <- rep(1:20,each=3)
d <- data.frame(x=x,y=7*(1-exp(-.2*x))+rnorm(length(x),0,.15))
h <- nl_fit(y~a*(1-exp(-k*x)),d,list(a=7,k=.15),engine="nls")
b <- nl_boot(h,R=100,type="case",seed=1)
nl_confint(h,"bootstrap",boot=b,bootstrap_interval="percentile")
# 100 draws illustrate the API; use more draws and inspect failures for inference.
