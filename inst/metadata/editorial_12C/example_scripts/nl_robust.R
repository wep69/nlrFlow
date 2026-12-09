okra <- nl_data("okra_growth_means"); nl_robust(fruit_length~Asym*exp(-exp(-k*(day_after_flowering-xmid))),okra,list(Asym=18,k=.4,xmid=4))
fert <- subset(nl_data("soil_fertility_p"),soil_class=="Loamy"); nl_robust(grain_yield_Mg_ha~Asym-delta*exp(-k*P2O5_kg_ha),fert,list(Asym=8,delta=5,k=.02))
soil <- subset(nl_data("soil_infiltration"),management=="NoTill"); nl_robust(cumulative_infiltration_mm~Vmax*time_min/(Km+time_min),soil,list(Vmax=130,Km=30))
# Global-search methods need finite bounds:
nl_robust(fruit_length~Asym*exp(-exp(-k*(day_after_flowering-xmid))),okra,list(Asym=18,k=.4,xmid=4),
          method="MM",lower=c(Asym=0,k=0,xmid=0),upper=c(Asym=40,k=2,xmid=15))
