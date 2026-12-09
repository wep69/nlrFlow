# Crop growth, Gaussian observation model. Synthetic independent observations, not field evidence.
set.seed(301)
x <- rep(seq(1,20,length.out=20),each=3)
d <- data.frame(x=x,y=12/(1+exp(-.35*(x-8)))+rnorm(length(x),0,.25))
f <- brms::bf(y ~ exp(a)/(1+exp(-exp(b)*(x-8))), a+b ~ 1, nl=TRUE)
pr <- c(brms::set_prior("normal(2.5,0.5)",nlpar="a"),
        brms::set_prior("normal(-1,0.6)",nlpar="b"),
        brms::set_prior("exponential(1)",class="sigma"))
fit <- nl_bayes(f,d,pr,family=gaussian(),backend="rstan",
                chains=4,iter=2000,cores=1,seed=401,
                save_pars=brms::save_pars(all=TRUE))
nl_ppcheck(fit,type="dens_overlay",ndraws=50,seed=101)

# Soil saturation, Gaussian observation model. Synthetic independent observations, not field evidence.
set.seed(302)
x <- rep(seq(1,20,length.out=20),each=3)
d <- data.frame(x=x,y=9*x/(4+x)+rnorm(length(x),0,.25))
f <- brms::bf(y ~ exp(a)*x/(exp(b)+x), a+b ~ 1, nl=TRUE)
pr <- c(brms::set_prior("normal(2,0.5)",nlpar="a"),
        brms::set_prior("normal(1.4,0.6)",nlpar="b"),
        brms::set_prior("exponential(1)",class="sigma"))
fit <- nl_bayes(f,d,pr,family=gaussian(),backend="rstan",
                chains=4,iter=2000,cores=1,seed=402,
                save_pars=brms::save_pars(all=TRUE))
nl_ppcheck(fit,type="stat",stat="sd",ndraws=200,seed=102)

# Physiological recovery, Student-t observation model. Synthetic independent observations, not field evidence.
set.seed(303)
x <- rep(seq(1,20,length.out=20),each=3)
d <- data.frame(x=x,y=7*(1-exp(-.2*x))+rnorm(length(x),0,.25))
f <- brms::bf(y ~ exp(a)*(1-exp(-exp(b)*x)), a+b ~ 1, nl=TRUE)
pr <- c(brms::set_prior("normal(2,0.5)",nlpar="a"),
        brms::set_prior("normal(-1.6,0.6)",nlpar="b"),
        brms::set_prior("exponential(1)",class="sigma"))
pr <- c(pr,brms::set_prior("gamma(2,0.1)",class="nu"))
fit <- nl_bayes(f,d,pr,family=brms::student(),backend="rstan",
                chains=4,iter=2000,cores=1,seed=403,
                save_pars=brms::save_pars(all=TRUE))
nl_ppcheck(fit,type="scatter_avg",seed=103)
