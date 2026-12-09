# Growth: scalable vector output to a temporary path.
f <- nl_fit(data=nl_data("okra_growth_means"),model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls")
path <- tempfile(fileext=".pdf"); nl_save_plot(nl_plot(f),path); unlink(path)
# Fertility: high-resolution raster output.
d <- subset(nl_data("soil_fertility_p"),soil_class=="Loamy")
f <- nl_fit(data=d,model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls")
path <- tempfile(fileext=".tiff"); nl_save_plot(nl_plot(f),path,dpi=300); unlink(path)
# Infiltration: portable PNG teaching graphic.
d <- subset(nl_data("soil_infiltration"),management=="NoTill")
f <- nl_fit(data=d,model="michaelis_menten",response="cumulative_infiltration_mm",predictor="time_min",engine="nls")
path <- tempfile(fileext=".png"); nl_save_plot(nl_plot(f),path,dpi=150); unlink(path)
