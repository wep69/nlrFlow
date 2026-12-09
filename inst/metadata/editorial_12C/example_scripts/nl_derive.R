f <- nl_fit(data=nl_data("okra_growth_means"),model="richards",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_derive(f)
f <- nl_fit(data=subset(nl_data("soil_fertility_p"),soil_class=="Loamy"),model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_derive(f)
f <- nl_fit(data=subset(nl_data("soil_infiltration"),management=="NoTill"),model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls"); nl_derive(f)
x <- seq(0,20,length.out=50)
d <- data.frame(x=x,y=10*x/(2+x)+.02*sin(x))
f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",
            start=list(Vmax=10,Km=2),engine="nls")
nl_derive(f,quantities=c("critical","economic","AUC_integral"),
          derive_control=list(target=5,product_price=2,input_cost=1))
