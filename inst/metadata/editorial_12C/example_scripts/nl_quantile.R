okra <- nl_data("okra_growth_raw"); nl_quantile(fruit_length~Asym*exp(-exp(-k*(day_after_flowering-xmid))),okra,list(Asym=18,k=.4,xmid=4),tau=.5)
fert <- subset(nl_data("soil_fertility_p"),soil_class=="Clayey"); nl_quantile(grain_yield_Mg_ha~Asym-delta*exp(-k*P2O5_kg_ha),fert,list(Asym=9,delta=5,k=.03),tau=.9)
soil <- subset(nl_data("soil_infiltration"),management=="CoverCrop"); nl_quantile(cumulative_infiltration_mm~Vmax*time_min/(Km+time_min),soil,list(Vmax=145,Km=34),tau=.1)
