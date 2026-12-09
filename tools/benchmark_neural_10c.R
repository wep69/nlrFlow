# Run only in a verified Julia project with nlrFlow loaded.
d <- data.frame(t=0:7,y=10/(1+9*exp(-.3*(0:7))),soil_water_rel=1)
fit <- function(d) nl_ude(d,'t','y','soil_water_rel',template='fruit_growth',known_parameters=c(r=.3,K=10),neural_scale=0,hidden=2,maxiters=10,refine=FALSE,validation_after=4,future_covariates_known=TRUE,nonnegative='y',seed=17)
a <- fit(d); d$y[d$t>4] <- d$y[d$t>4]+100; b <- fit(d)
stopifnot(isTRUE(all.equal(a$predictions$y_predicted,b$predictions$y_predicted,tolerance=1e-6)),max(abs(a$predictions$y_predicted-a$predictions$y_mechanistic))<1e-4)
print(a$temporal_validation); print(b$temporal_validation)
# Additional actual trainable-network holdout smoke test.
n <- nl_neural_ode(data.frame(t=0:7,y=1+.1*(0:7)),'t','y',hidden=2,maxiters=10,refine=FALSE,validation_after=4,seed=17)
print(n$temporal_validation)

# Check trainable neural correction with changed holdout responses.
d2 <- data.frame(t=0:7,y=1+.1*(0:7))
d2$y[d2$t>4] <- d2$y[d2$t>4]+100
n2 <- nl_neural_ode(d2,'t','y',hidden=2,maxiters=10,refine=FALSE,validation_after=4,seed=17)
stopifnot(isTRUE(all.equal(n$predictions$y_predicted,n2$predictions$y_predicted,tolerance=1e-6)))
