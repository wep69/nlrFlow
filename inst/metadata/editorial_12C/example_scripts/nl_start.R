okra <- nl_data("okra_growth_means")
nl_start(okra,"fruit_length","day_after_flowering","richards")
fert <- nl_data("soil_fertility_p"); nl_start(fert,"grain_yield_Mg_ha","P2O5_kg_ha","mitscherlich")
phys <- nl_data("plant_physiology_light"); nl_start(phys,"A_umol_CO2_m2_s","PAR_umol_m2_s","nonrectangular_hyperbola")
# Optional transformed search on a synthetic saturation curve
d <- data.frame(x=seq(0,10,length.out=20)); d$y <- 8*d$x/(2+d$x)
nl_start(d,"y","x","michaelis_menten",strategy="varpro",control=list(iter=3))
