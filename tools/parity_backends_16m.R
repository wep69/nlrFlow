# 16M-09: R/Julia backend parity on the package templates (neural_scale = 0).
# The same template ODE is integrated twice: by the Julia SciML backend through
# nl_ude(neural_scale = 0) and by deSolve in R, on the same grid, parameters and
# initial condition. Differences are recorded, never rounded away.
suppressPackageStartupMessages(library(nlrFlow))
a <- commandArgs(TRUE); stopifnot(length(a)==1L, !file.exists(a[1]))
dir.create(a[1], recursive=TRUE)
stopifnot(isTRUE(as.logical(nl_sciml_available(check_packages=TRUE))))
stopifnot(requireNamespace("deSolve", quietly=TRUE))
out <- normalizePath(a[1])

problems <- list(
  list(name="fruit_growth", t=0:7, y=10/(1+9*exp(-.3*(0:7))), cov="soil_water_rel",
       par=c(r=.3, K=10),
       rhs=function(t, u, p) list(p["r"]*u[1]*(1-u[1]/p["K"])*1)),
  list(name="soil_carbon", t=0:9, y=100*exp(-.05*(0:9)), cov=c("temperature_C","soil_water_rel"),
       par=c(k=.05, Q10=2),
       rhs=function(t, u, p) list(-p["k"]*u[1]*(p["Q10"]^((20-20)/10))*1))
)

rows <- list()
for (pr in problems) {
  d <- data.frame(t=pr$t, y=pr$y)
  for (cv in pr$cov) d[[cv]] <- if (identical(cv, "temperature_C")) 20 else 1
  u <- nl_ude(d, "t", "y", pr$cov, template=pr$name, known_parameters=pr$par,
              neural_scale=0, hidden=2, maxiters=10, refine=FALSE,
              future_covariates_known=TRUE, seed=17, output_dir=tempfile())
  jl <- as.numeric(u$predictions$y_predicted)
  r0 <- deSolve::ode(y=c(u1=pr$y[1]), times=pr$t, func=function(tt, uu, pp) pr$rhs(tt, uu, pp),
                     parms=pr$par, rtol=1e-10, atol=1e-12, method="lsoda")
  rd <- as.numeric(r0[, 2])
  n <- min(length(jl), length(rd))
  absd <- abs(jl[seq_len(n)] - rd[seq_len(n)])
  reld <- absd/pmax(abs(rd[seq_len(n)]), 1e-8)
  # The Julia runner integrates these trajectories with abstol=1e-7, reltol=1e-6
  # (inst/julia/nlrflow_sciml_runner.jl). The parity acceptance budget is that
  # declared budget with a factor of 10 for accumulated error, evaluated against
  # the R reference trajectory; it is derived from the backend settings, not tuned.
  budget <- 10*(1e-7 + 1e-6*abs(rd[seq_len(n)]))
  rows[[length(rows)+1L]] <- data.frame(
    template=pr$name, n_common=n,
    max_abs_diff=max(absd), max_rel_diff=max(reld),
    julia_abstol=1e-7, julia_reltol=1e-6, safety_factor=10,
    max_budget_ratio=max(absd/budget),
    parity_ok=max(absd/budget) <= 1,
    neural_scale=0, julia_interpretation=u$optimizer_status$interpretation[1],
    backend_julia="OrdinaryDiffEq Tsit5 (abstol 1e-7, reltol 1e-6)",
    backend_R="deSolve lsoda (rtol 1e-10, atol 1e-12)",
    stringsAsFactors=FALSE)
  utils::write.csv(data.frame(time=pr$t[seq_len(n)], julia=jl[seq_len(n)], R=rd[seq_len(n)],
                              abs_diff=absd), file.path(out, paste0("parity_", pr$name, ".csv")),
                   row.names=FALSE)
}
tab <- do.call(rbind, rows)
utils::write.csv(tab, file.path(out, "parity_summary.csv"), row.names=FALSE)
writeLines(capture.output(sessionInfo()), file.path(out, "sessionInfo.txt"))
print(tab, row.names=FALSE)
cat("\nparity criterion: max|diff| <= 10*(abstol_julia + reltol_julia*|reference|)\n")
stopifnot(nrow(tab)==2L, all(is.finite(tab$max_budget_ratio)), all(tab$parity_ok))
