o<-nl_data("okra_growth_means");nl_discover(o,"fruit_length","day_after_flowering",c("gompertz","logistic","richards"),constraints=list(positive=TRUE,monotonic="increasing"),engine="nls")
f<-subset(nl_data("soil_fertility_p"),soil_class=="Loamy");nl_discover(f,"grain_yield_Mg_ha","P2O5_kg_ha",c("mitscherlich","michaelis_menten","linear_plateau"),constraints=list(positive=TRUE),engine="nls")
s<-subset(nl_data("soil_p_sorption"),soil_class=="Clayey");nl_discover(s,"sorbed_P_mg_kg","solution_P_mg_L",c("langmuir","freundlich"),constraints=list(positive=TRUE,monotonic="increasing"),engine="nls")
