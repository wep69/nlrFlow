# Example 1: okra fruit growth
okra <- nl_data("okra_growth_means")
# Example 2: soil fertility
fert <- nl_data("soil_fertility_p")
# Example 3: plant physiology
phys <- nl_data("plant_physiology_light")
nl_audit(okra, "fruit_length", "day_after_flowering")
nl_audit(fert, "grain_yield_Mg_ha", "P2O5_kg_ha", "soil_class")
nl_audit(phys, "A_umol_CO2_m2_s", "PAR_umol_m2_s", "water_regime")
d <- data.frame(id=1:6, dose=rep(1:3, each=2), y=1:6)
sp <- list(type="DIC", experimental_unit="id", observational_unit="id",
           resampling_unit="id", treatment="dose")
nl_audit(d, "y", "dose", design=sp)$design$counts
