# nlrFlow 0.9.0.9002 | 09B | hierarchical conformal prediction

**Native R NOT RUN.** No R/Rscript in the development environment. Native tests, examples, vignette rendering and R CMD check remain pending.

## Scope and decisions

Preserve the existing split conformal maximum-score and Mondrian routes. Add `target="random_row"` to sample one row uniformly in each calibration cluster. The target is one uniformly sampled observation in a new exchangeable cluster, not an arbitrary fixed row, not within-existing-cluster prediction, and not joint coverage over multiple new clusters. The default `joint` maximum score targets the entire observation protocol of one future cluster. Cluster exchangeability (within each fixed stratum if applicable), a prespecified outcome-independent split and scoring procedure, and unchanged observation protocol are needed. A fixed RNG seed must be chosen without inspecting outcomes. Optional explicit `calibration_clusters` requires distinct known IDs and both training/calibration units in each stratum. Legacy `min_scores` applies only to strata. At alpha=.05 at least 19 independent calibration units are needed in each calibration pool; fewer yield infinite bounds. No pooling fallback. Scale is an optional positive column determined without calibration or future responses; software cannot prove that it is leakage-free. Response removed from prediction data; response on RHS rejected. Group IDs and strata must be finite/nonmissing/nonblank. Original-row output is not independent validation.

`evaluate=TRUE` requires newdata with finite response and disjoint cluster IDs. Reports row-weighted coverage, equal-cluster marginal coverage, simultaneous coverage within clusters, widths and fraction of finite widths, by cluster and by stratum. Disjoint identifiers alone cannot prove independence or absence of duplicated data. Coverage is descriptive and not a conditional guarantee for a particular fitted model. Infinite intervals are retained in the denominators; widths can be infinite. No naive binomial CI is attached to dependent rows. Neither hierarchical conformal prediction with weighted empirical CDFs, nested multilevel models, nor calibration for future temporal/spatial shifts is implemented. The full-data fitted object and externally chosen preprocessing can introduce selection bias; prespecified=TRUE is a declaration only.

## Independent references

Run `python tools/reference_conformal_09b.py` from the source tree (NumPy/SciPy). Executed: 66/66 reference checks; 8 scenarios x 3,000 = 24,000 simulated experiments using a fixed prediction function; each compares maximum-score, one-row-per-cluster and naive pooled-row calibration. Two Mondrian scenarios simulate separate calibration strata with different scales; no full multistratum simulation. Nominal 90% target; the check tolerance of 0.035 is a deliberately broad MC sanity screen, not a formal acceptance test. One separate nonlinear SciPy refit provides deterministic parameters and cutoff. The output CSVs are under `inst/metadata/validation_09B`. These references are not execution of the R functions. In the informative-size scenario, pooled rows under-cover the equal-cluster target; a deliberate distribution shift defeats exchangeability. Small samples return unbounded intervals.

## Windows 11 validation

1. Compare PowerShell `Get-FileHash -Algorithm SHA256 <snapshot>` to SHA256SUMS. Extract the source in a writable directory. Install R >= 4.2, compatible Rtools and dependencies; use `R CMD INSTALL nlrFlow` from the parent directory.
2. Execute `Rscript -e "testthat::test_local('nlrFlow', filter='conformal-09b|validation-01f4|interface-contract|numerical-golden')"`. Confirm explicit split, no unit overlap, random-row alignment and RNG restoration, scales, Mondrian rejection and unbounded intervals, coverage aggregation and legacy behavior. All five new test blocks have been authored, not executed.
3. From the extracted source directory run `Rscript tools/benchmark_conformal_09b.R`; compare actual R coefficients and cutoff to the independent deterministic SciPy reference within 1e-5. Preserve logs and sessionInfo. Investigate differences; do not silently relax tolerances.
4. Execute all tests with `Rscript -e "testthat::test_local('nlrFlow')"` from parent. Render v22 and v16; execute all user-facing examples and inspect plots (unbounded intervals should not be interpreted as finite). For scientific acceptance, repeat coverage experiments using native fitting and prediction, genuinely independent groups, unequal sizes, multiple strata, prespecified scales and a separate validation dataset. Include Monte Carlo uncertainty and rates of fit failure; do not exclude failed fits without reporting.
5. `R CMD build nlrFlow`; `R CMD check --as-cran nlrFlow_0.9.0.9002.tar.gz`. Capture errors, warnings, notes and skips. Keep all 38 historical backlog gates open until native evidence is obtained.

## Scientific source

Dunn, R., Wasserman, L., and Ramdas, A. (2023). Distribution-Free Prediction Sets for Two-Layer Hierarchical Models. Journal of the American Statistical Association, 118(544), 2491–2502. https://doi.org/10.1080/01621459.2022.2060112. This phase implements simple exchangeable cluster-score approaches, not all methods proposed in that article.

Next: 09C, predictive model comparison and combination (proposed 0.9.0.9003).
