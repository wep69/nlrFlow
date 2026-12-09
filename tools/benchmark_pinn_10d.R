# Run from package root after pkgload::load_all() and locked Julia setup.
stopifnot(isTRUE(as.logical(nl_sciml_available(check_packages=TRUE))))
t <- c(0,.17,.6,1.2,2,3); y <- 4/(1+3*exp(-.3*t))
a <- nl_pinn(data.frame(t=t,y=y),'logistic_growth','t','y',parameters=c(r=.3,K=4),audit_points=101,seed=12)
print(a$diagnostics);print(a$backend_record)
b <- nl_pinn(data.frame(t=t,y=2-1.5*exp(-.4*t)),'first_order_nutrient','t','y',parameters=c(k=.4,K=2),audit_points=101,seed=12)
print(b$diagnostics);print(b$backend_record)
sw <- nl_data('sciml_soil_water')
c <- nl_pinn(sw,'richards_1d','day','theta_cm3_cm3',depth='depth_cm',covariates=c('rain_mm_d','ET0_mm_d'),parameters=c(theta_r=.06,theta_s=.46,alpha=.035,n=1.55,Ks=8),audit_points=201,seed=12)
print(c$diagnostics);print(c$backend_record)
# Scientific tolerances must be specified before fitting; these runs are smoke/diagnostic evidence only.
