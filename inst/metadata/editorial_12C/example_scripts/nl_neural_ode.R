# Contract demonstration: dry_run does not train or validate a model.
d<-subset(nl_data("sciml_fruit_growth"),fruit_id==unique(nl_data("sciml_fruit_growth")$fruit_id)[1]);nl_neural_ode(d,"day_after_set","fruit_mass_g",c("temperature_C","soil_water_rel"),dry_run=TRUE)
d<-subset(nl_data("sciml_crop_growth"),plot_id==unique(nl_data("sciml_crop_growth")$plot_id)[1]);nl_neural_ode(d,"day","biomass_g_m2",c("temperature_C","PAR_MJ_m2_d","soil_water_rel","nitrogen_rel"),dry_run=TRUE)
d<-subset(nl_data("sciml_physiology_dynamic"),plant_id==unique(nl_data("sciml_physiology_dynamic")$plant_id)[1]);nl_neural_ode(d,"hour",c("A_umol_CO2_m2_s","gs_mol_H2O_m2_s"),c("PAR_umol_m2_s","VPD_kPa","leaf_temperature_C","soil_water_rel"),dry_run=TRUE)
