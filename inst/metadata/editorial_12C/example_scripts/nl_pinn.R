# Contract demonstration: dry_run does not train or validate a model.
s<-nl_data("sciml_soil_water");nl_pinn(s,"richards_1d","day","theta_cm3_cm3",depth="depth_cm",covariates=c("rain_mm_d","ET0_mm_d"),parameters=c(theta_r=.06,theta_s=.46,alpha=.035,n=1.55,Ks=12),dry_run=TRUE)
f<-subset(nl_data("sciml_fruit_growth"),fruit_id==unique(nl_data("sciml_fruit_growth")$fruit_id)[1]);nl_pinn(f,"logistic_growth","day_after_set","fruit_mass_g",parameters=c(r=.2,K=200),dry_run=TRUE)
n<-subset(nl_data("sciml_fertility_dynamic"),plot_id==unique(nl_data("sciml_fertility_dynamic")$plot_id)[1]);nl_pinn(n,"first_order_nutrient","day","plant_N_g_m2",parameters=c(k=.08,K=18),dry_run=TRUE)
