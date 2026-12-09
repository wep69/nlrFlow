# Example 1: positive asymptote and rate in an okra Gompertz curve.
d <- nl_data("okra_growth_raw")
f <- brms::bf(fruit_length ~ exp(la)*exp(-exp(-exp(lk)*(day_after_flowering-tm))),
              la+lk+tm ~ 1, nl=TRUE)
p <- c(brms::set_prior("normal(3,1)",nlpar="la"),
       brms::set_prior("normal(-2,1)",nlpar="lk"),
       brms::set_prior("normal(12,5)",nlpar="tm"),
       brms::set_prior("exponential(1)",class="sigma"))
fit1 <- nl_bayes(f,d,p,seed=101)
# Example 2: positive soil yield response and cultivar-independent soil subset.
d2 <- subset(nl_data("soil_fertility_p"),soil_class=="Sandy")
f2 <- brms::bf(grain_yield_Mg_ha ~ exp(lbase)+exp(lgain)*(1-exp(-exp(lrate)*P2O5_kg_ha)),
               lbase+lgain+lrate ~ 1,nl=TRUE)
p2 <- c(brms::set_prior("normal(0.5,0.7)",nlpar="lbase"),
        brms::set_prior("normal(1,0.7)",nlpar="lgain"),
        brms::set_prior("normal(-4,1)",nlpar="lrate"),
        brms::set_prior("exponential(2)",class="sigma"))
fit2 <- nl_bayes(f2,d2,p2,seed=102)
# Example 3: positive light response with Student-t observation errors.
d3 <- subset(nl_data("plant_physiology_light"),water_regime=="WellWatered")
f3 <- brms::bf(A_umol_CO2_m2_s ~ exp(lcap)*PAR_umol_m2_s/(exp(lhalf)+PAR_umol_m2_s)-exp(lrd),
               lcap+lhalf+lrd ~ 1,nl=TRUE)
p3 <- c(brms::set_prior("normal(3,0.7)",nlpar="lcap"),
        brms::set_prior("normal(5,1)",nlpar="lhalf"),
        brms::set_prior("normal(0,0.7)",nlpar="lrd"),
        brms::set_prior("exponential(1)",class="sigma"),
        brms::set_prior("gamma(2,0.1)",class="nu"))
fit3 <- nl_bayes(f3,d3,p3,family=brms::student(),seed=103)
