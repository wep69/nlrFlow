# nlrFlow 0.10.0.9006 | 10F Dynamic design and control (Windows 11)

Development snapshot. Native R NOT RUN; Julia NOT RUN. No historical backlog item closed.

## Scope

`nl_dynamic_design(..., criterion="information", sensitivities=..., observation_sd=..., prior_precision=...)` supports one independent scalar measurement per candidate time, known observation SD, fixed local sensitivity matrix and explicit positive definite baseline precision. Rows are aligned to input candidates before sorting. Greedy incremental log determinant uses the determinant lemma and Cholesky solves. Baseline information is kept separate from data information and data-only rank. `complete=FALSE` marks fewer than the requested points; no global optimality claim. `score` denotes initial marginal gains and `selection_gain` denotes the successive chosen gains. Curvature and ensemble criteria retain their definitions but require common finite interpolation support; explicit state required for multistate objects. Richards long-form results remain averaged over the other axis; no joint space-time design.

`nl_control()` rejects recycled malformed bounds, unknown state/covariate and invalid iteration count; stores source grid. Julia clips exposure to the simulated horizon; inactive knots are excluded from the simulated control path, and fixed/zero-duration controls are excluded from optimization. Native optimizer status and initial objective are retained. R checks time grid, durations, exposure and reconstructed final objective. Source runner changes invalidate old model artifacts for control; refit with the locked current runner. Optimization remains bounded local Nelder-Mead, not globally certified. See https://docs.sciml.ai/Optimization/stable/optimization_packages/optim/ for documented optimizer support. Current implementation does not add aggregate budgets, stochastic/robust control, general path constraints or physically linked irrigation and nutrient budgets. Control trajectories are conditional scenarios, not field recommendations. Numerical accuracy across discontinuities and optimizer behavior require native tests.

## Independent reference

From extracted source root with NumPy and SciPy installed:

```powershell
python tools/reference_dynamic_10f.py
```

40 checks: 21 for three local information designs (including exhaustive-search reference), 16 for four schedules (clipped durations, quadrature, inactive exposure invariance and piecewise exact vs numerical terminal state), 3 for bounded analytic optima. Results in `inst/metadata/validation_10F/`. This does not run R/Julia or train a neural network. The heteroscedastic design is intentionally not globally optimal.

## Windows 11 execution

1. Verify `Get-FileHash -Algorithm SHA256 .\nlrFlow_0.10.0.9006_10F_source_snapshot.tar.gz` against accompanying checksum; extract to a clean directory. Install R and matching Rtools; follow `OFFLINE_INSTALL.md` and `SCIML_BACKEND.md` for dependencies and locked Julia environment. Record `sessionInfo()`, Julia version, runner and manifest hashes.
2. Install `devtools`, `testthat`, `remotes`, `roxygen2`; from parent directory run `remotes::install_deps("nlrFlow", dependencies=TRUE)` and `devtools::load_all("nlrFlow")`. Run `testthat::test_file("nlrFlow/tests/testthat/test-dynamic-design-10f.R")` and `devtools::test("nlrFlow")`. Render v38 and v39. Build with `R CMD build nlrFlow` and check `R CMD check --as-cran nlrFlow_0.10.0.9006.tar.gz`; preserve logs.
3. Native Julia smoke test after locked backend setup. Refit using current runner, then compare a fixed schedule and a free schedule, including prestart and terminal knots:

```r
library(nlrFlow)
d <- nl_data("sciml_fruit_growth")
d <- subset(d, fruit_id == unique(d$fruit_id)[1])
f <- nl_ude(d,"day_after_set","fruit_mass_g",c("temperature_C","soil_water_rel"),
            template="fruit_growth",known_parameters=c(r=.2,K=200),seed=42)
t <- range(d$day_after_set)
k <- c(t[1]-2,t[1]+5,t[2]); fixed <- c(.6,.7,.9)
a <- nl_control(f,"soil_water_rel",k,fixed,fixed,"fruit_mass_g")
stopifnot(isTRUE(all.equal(a$control$duration,c(5,diff(t)-5,0))),
          a$optimizer_status$retcode=="fixed_schedule")
b <- nl_control(f,"soil_water_rel",k,c(.4,.4,.4),c(.95,.95,.95),"fruit_mass_g",maxiters=300)
print(b$summary); print(b$optimizer_status)
```

Compare against an independent integration with piecewise constant forcing and tightened tolerances, including changes only at the terminal knot, several starting schedules and boundary solutions. Confirm objective reconstruction and bounds; preserve failures, do not label them as convergence. Evaluate external agronomic and physical feasibility before any application.

## Acceptance gates

R, Julia, native optimization, vignette builds and full R CMD check are pending. All 38 historical open items remain open. Robust/stochastic control, globally optimal schedules, general constraints and joint space-time design require further implementation. No certification of release or scientific validity.
