# nlrFlow 0.8.0.9004 | 08D | development snapshot

**Native R NOT RUN.** R and Rscript unavailable in this environment. Native tests, RTMB/BayesRTMB execution, vignettes and R CMD check remain open.

## Scope and decisions

- Native `nl_bayes_approx(model, "laplace")` requests BayesRTMB MAP/ML with random-effect Laplace integration. It is not joint posterior sampling. `nl_bayes_approx(function(p) ..., start=c(...))` is a new base-R route for smooth, finite negative log posterior on user-declared unconstrained coordinates. BFGS, independent finite-difference stationarity, positive definite Hessian, condition threshold 1e12 and standardized gradient tolerance 1e-3 are local numerical checks. Probes at +/-1 and +/-2 local SDs report deviations from quadratic shape, with unavailable probes as NA. No guarantee of global mode, posterior propriety or interval calibration; no automatic Jacobian, no marginal likelihood or Bayes factor. The default thresholds are numerical choices, not inferential tests. Use multiple starts and compare with a trusted posterior if consequential.
- BayesRTMB optimization and VB native `diagnose()` results and printed output are retained if available, but not classified as passing. `variational_family` chooses the backend family without collision with the wrapper's `method`; direct `nl_bayes_rtmb(..., backend_args=list(method="fullrank"))` can specify native controls. Native arguments now must be named uniquely (positional native calls should be migrated to named arguments); the wrapper controls `laplace` in its Laplace route. Native defaults, constraints, fixed variables and integration decisions remain under backend control. No ADVI reimplementation, no automatic draw alignment or calibration claim.
- ABC preserves the default adaptive fraction and all cutoff ties. Fixed `epsilon` overrides fraction selection; with explicit fixed `scale` it specifies the finite-tolerance target. Scale fallbacks, accepted IDs, cutoff ties and failure status are retained. `strict=TRUE` aborts on failed simulations or nonfinite distances; default false preserves prior behavior but flags incomplete evidence. Simulator failures can bias the accepted target. A smaller threshold trades bias against Monte Carlo variability; summary sufficiency is not established. The stable norm avoids intermediate squaring overflow, but nonrepresentable standardized differences remain failures. No ABC-SMC or regression adjustment implemented.

## Independent references executed

`python tools/reference_bayes_08d.py` with NumPy and SciPy: 60/60 checks, 13 scenarios. Three conditional amplitude posteriors with nonlinear basis functions checked by optimization/quadrature and curvature probes; three gamma shapes with log-coordinate Laplace and exact physical moments; four correlated Gaussian reverse-KL mean-field optima; three finite ABC cutoffs with quadrature and 600,000 shared prior predictive draws (fixed seed). Monte Carlo checks use five standard errors. `inst/metadata/bayes_08D/08D_approximation_metrics.csv` records exact/approximate means, variances and either posterior interval mass or simulated acceptance fraction, explicitly labeled. These are not runtime measurements of native R/ADVI, not a repeated simulation coverage study, and do not validate arbitrary nonlinear models. The native benchmark prints and compares results for one conjugate conditional-amplitude target; broader multi-parameter benchmarks and repeated coverage remain open.

## Windows 11 native validation

1. Verify archive hash using `Get-FileHash -Algorithm SHA256 <archive>` against the supplied hash. Extract `nlrFlow/` into a writable directory. This is a source snapshot, not an R-built archive.
2. Install R >= 4.2, compatible Rtools and package dependencies, including `digest`, `magrittr`, `testthat`, `RTMB`, `BayesRTMB`, `knitr`, `rmarkdown`; use the installed CRAN versions, record `sessionInfo()` and verify compiler availability. For earlier phases install their optional backends too.
3. From parent directory: `R CMD INSTALL nlrFlow` then `Rscript -e "testthat::test_local('nlrFlow', filter='bayes-approx-contract-08d')"`. Run all tests (`Rscript -e "testthat::test_local('nlrFlow')"`), especially phase-d and ABC tests. Record failures, warnings and skips; do not assume skipped tests are successful.
4. From extracted source folder: `Rscript tools/benchmark_bayes_08d.R`. For native BayesRTMB smoke tests, set `$env:NLRFLOW_RUN_BAYESRTMB='true'` in PowerShell and rerun. Inspect MAP, mean-field, full-rank and NUTS native summaries, ELBO and optimization histories. Compare mean and variance to the analytic target; check prior and Jacobian coordinates, and NUTS diagnostics before treating draws as reference. Repeat at correlations 0.5, 0.9, 0.99 and across skewness/multimodality; verify actual approximation errors, interval coverage across independently simulated datasets, and elapsed time on the same PC. Do not infer equivalence from successful execution. Native seed and defaults depend on the installed backend version.
5. Render v21 and v26 plus v12, inspect examples and warnings. If regenerating Rd with roxygen2, compare against curated manuals before replacing them. From parent: `R CMD build nlrFlow`, then `R CMD check --as-cran nlrFlow_0.8.0.9004.tar.gz` on the built tarball. Keep the full check logs and native benchmark outputs for release review.

## Sources consulted

- https://norimune.github.io/BayesRTMB/articles/rtmb_internals.html
- https://cran.r-project.org/web/packages/BayesRTMB/vignettes/analysis_reference.html
- https://rdrr.io/cran/BayesRTMB/man/RTMB_Model-class.html

## Next subphase

08E: simulation-based calibration (SBC), rank uniformity, discrete ties, failed fits, posterior draw dependence and calibration evidence. All 38 historical backlog items remain open.
