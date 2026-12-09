okra <- nl_data("okra_growth_means")
f1 <- nl_fit(data=okra, model="gompertz", response="fruit_length", predictor="day_after_flowering", engine="nls")
fert <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy"); f2 <- nl_fit(data=fert, model="mitscherlich", response="grain_yield_Mg_ha", predictor="P2O5_kg_ha", engine="nls")
soil <- subset(nl_data("soil_infiltration"), management=="NoTill"); f3 <- nl_fit(data=soil, model="michaelis_menten", response="cumulative_infiltration_mm", predictor="time_min", engine="nls")
