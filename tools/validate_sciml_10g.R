# Run in source root: Rscript tools/validate_sciml_10g.R core|julia
# Use an already configured dedicated project; never installs packages automatically.
args <- commandArgs(trailingOnly=TRUE)
profile <- if(length(args)) match.arg(args[1],c("core","julia")) else "core"
stopifnot(requireNamespace("pkgload",quietly=TRUE),requireNamespace("testthat",quietly=TRUE))
pkgload::load_all("."); print(sessionInfo()); print(nl_sciml_setup(FALSE))
for (name in c("environment-cache-03d","bridge-contract-01f7","sciml-consolidation-10g","ode-audit-10a","ode-inference-10b","neural-validation-10c","pinn-audit-10d","symbolic-10e","dynamic-design-10f")) {
  testthat::test_file(file.path("tests/testthat",paste0("test-",name,".R")),stop_on_failure=TRUE)
}
stopifnot(requireNamespace("deSolve",quietly=TRUE))
source("tools/benchmark_ode_10a.R"); source("tools/benchmark_ode_10b.R")
if (profile=="julia") {
  stopifnot(isTRUE(as.logical(nl_sciml_available(check_packages=TRUE))))
  source("tools/benchmark_neural_10c.R"); source("tools/benchmark_pinn_10d.R")
  # Small symbolic and control smoke; not a recovery/optimality certificate.
  d <- data.frame(t=0:7,y=10/(1+9*exp(-.3*(0:7))),soil_water_rel=rep(1,8))
  f <- nl_ude(d,"t","y","soil_water_rel",template="fruit_growth",known_parameters=c(r=.3,K=10),neural_scale=0,hidden=2,maxiters=10,refine=FALSE,validation_after=4,future_covariates_known=TRUE,seed=17)
  z <- nl_ude_discover(f,"time",state="y",niterations=10,seed=17)
  stopifnot(nrow(z$candidates)>0); print(z$candidates)
  a <- nl_control(f,"soil_water_rel",c(-2,2,7),c(.6,.7,.9),c(.6,.7,.9),"y")
  stopifnot(isTRUE(all.equal(a$control$duration,c(2,5,0))),a$optimizer_status$retcode=="fixed_schedule")
  print(a$summary)
}
cat("Executed selected profile; inspect skips, diagnostics and acceptance gates separately.\n")
