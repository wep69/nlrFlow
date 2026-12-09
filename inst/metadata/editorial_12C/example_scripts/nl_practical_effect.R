# Yield differences, in t/ha, with a prespecified 0.3 t/ha margin.
nl_practical_effect(data.frame(estimate=c(.06,.8),se=c(.05,.15),df=24),
-.3,.3,prespecified=TRUE)
# Relative biomass: acceptable ratio between 0.90 and 1.10.
nl_practical_effect(data.frame(estimate=log(1.02),se=.02,df=40),
log(.90),log(1.10),scale="log_ratio")
# Synthetic posterior draws of a nutrient-uptake difference.
d <- matrix(seq(-.2,.4,length.out=101),ncol=1,
dimnames=list(NULL,"uptake"))
nl_practical_effect(d,-.1,.1,method="posterior")
