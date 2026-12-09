o<-nl_data("okra_growth_means"); nl_structural_identify(fruit_length~Asym*exp(-exp(-k*(day_after_flowering-xmid))),o,c(Asym=18,k=.4,xmid=4))
s<-subset(nl_data("soil_p_sorption"),soil_class=="Clayey"); nl_structural_identify(sorbed_P_mg_kg~qmax*K*solution_P_mg_L/(1+K*solution_P_mg_L),s,c(qmax=600,K=.2))
f<-subset(nl_data("soil_fertility_p"),soil_class=="Loamy"); nl_structural_identify(grain_yield_Mg_ha~Asym-delta*exp(-k*P2O5_kg_ha),f,c(Asym=8,delta=5,k=.02))
