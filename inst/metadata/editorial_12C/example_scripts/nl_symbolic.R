o <- nl_data("okra_growth_means"); nl_symbolic(o,"fruit_length","day_after_flowering",niterations=100)
f <- nl_data("soil_fertility_p"); nl_symbolic(f,"grain_yield_Mg_ha","P2O5_kg_ha",niterations=100)
p <- nl_data("plant_physiology_light"); nl_symbolic(p,"A_umol_CO2_m2_s","PAR_umol_m2_s",niterations=100)
