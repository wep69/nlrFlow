okra <- nl_data("okra_growth_means"); nl_fit_many(okra,"fruit_length","day_after_flowering",c("logistic","gompertz","richards"),engine="nls")
fert <- subset(nl_data("soil_fertility_p"),soil_class=="Clayey"); nl_fit_many(fert,"grain_yield_Mg_ha","P2O5_kg_ha",c("mitscherlich","michaelis_menten"),engine="nls")
soil <- subset(nl_data("soil_infiltration"),management=="CoverCrop"); nl_fit_many(soil,"cumulative_infiltration_mm","time_min",c("michaelis_menten","monomolecular"),engine="nls")
