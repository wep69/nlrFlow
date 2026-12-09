# Crop biomass, logistic growth; simulated independent units with repeated observations.
set.seed(720)
d <- expand.grid(TIME=0:12, ID=1:16)
d <- d[order(d$ID,d$TIME),]; d$EVID <- 0L; d$AMT <- 0
rates <- exp(log(0.25)+rnorm(16,0,.15))
rate <- rates[d$ID]; TIME <- d$TIME
d$DV <- 20/(1+19*exp(-rate*TIME))+rnorm(nrow(d),0,.25)
model <- function() {
  ini({lr <- log(.25); eta ~ 0.03; add.sd <- 0.3})
  model({r <- exp(lr+eta); B(0) <- 1; d/dt(B) <- r*B*(1-B/20);
         B ~ add(add.sd)})
}
nl_dynamic(model,d,est="saem")

# Soil mineralization, exponential loss; simulated independent units with repeated observations.
set.seed(721)
d <- expand.grid(TIME=0:12, ID=1:16)
d <- d[order(d$ID,d$TIME),]; d$EVID <- 0L; d$AMT <- 0
rates <- exp(log(0.12)+rnorm(16,0,.15))
rate <- rates[d$ID]; TIME <- d$TIME
d$DV <- 100*exp(-rate*TIME)+rnorm(nrow(d),0,.25)
model <- function() {
  ini({lr <- log(.12); eta ~ 0.03; add.sd <- 0.3})
  model({r <- exp(lr+eta); N(0) <- 100; d/dt(N) <- -r*N;
         N ~ add(add.sd)})
}
nl_dynamic(model,d,est="focei")

# Physiological recovery, first-order approach; simulated independent units with repeated observations.
set.seed(722)
d <- expand.grid(TIME=0:12, ID=1:16)
d <- d[order(d$ID,d$TIME),]; d$EVID <- 0L; d$AMT <- 0
rates <- exp(log(0.35)+rnorm(16,0,.15))
rate <- rates[d$ID]; TIME <- d$TIME
d$DV <- 30-25*exp(-rate*TIME)+rnorm(nrow(d),0,.25)
model <- function() {
  ini({lr <- log(.35); eta ~ 0.03; add.sd <- 0.3})
  model({r <- exp(lr+eta); A(0) <- 5; d/dt(A) <- r*(30-A);
         A ~ add(add.sd)})
}
nl_dynamic(model,d,est="saem")
