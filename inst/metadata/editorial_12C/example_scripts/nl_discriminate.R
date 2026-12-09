o<-nl_data("okra_growth_means");d1<-nl_discover(o,"fruit_length","day_after_flowering",c("gompertz","logistic","richards"),engine="nls");nl_discriminate(d1,"day_after_flowering")
f<-subset(nl_data("soil_fertility_p"),soil_class=="Loamy");d2<-nl_discover(f,"grain_yield_Mg_ha","P2O5_kg_ha",c("mitscherlich","michaelis_menten"),engine="nls");nl_discriminate(d2,"P2O5_kg_ha")
s<-subset(nl_data("soil_p_sorption"),soil_class=="Clayey");d3<-nl_discover(s,"sorbed_P_mg_kg","solution_P_mg_L",c("langmuir","freundlich"),engine="nls");nl_discriminate(d3,"solution_P_mg_L")
