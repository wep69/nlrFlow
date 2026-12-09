# nlrFlow 0.9.0.9001 | 09A | target-aware predictive validation

**Native R NOT RUN.** No R or Rscript found. Native tests, replay, vignette rendering and R CMD check remain pending.

## Scope and choices

The existing recorded Gaussian NLS refit route (`nls`, `nlsLM`, `multistart`) is extended, not generalized to other engines. Legacy calls with `target="auto"` retain row/group assignment. `new_row` holds out rows, `new_group` holds out entire declared independent units, and `future` evaluates contiguous disjoint future blocks using expanding past-only windows. Time can be numeric, Date or POSIXct; sort unique times, retain ties together, and optionally exclude `gap` distinct times immediately before each test block. `initial` defaults to half the distinct times, excluding the initial window from the target score. The horizon counts distinct times since the last training time, not physical duration. Later origins can incorporate earlier observed test responses. Combined future/new-group, spatial dependence beyond user-supplied group blocks, latent-state forecasting, random effects, quantile predictions, probability scores and interval coverage need separate adapters. No change to the 91 exports or 74-block architecture.

Return row-pooled RMSE, MAE and signed bias (observed minus predicted), and equal-unit versions based on average within-unit losses. Unit-weighted RMSE is the square root of the average within-unit MSE, not average within-unit RMSE. Units are rows, groups or distinct test times. Preserve source-row IDs, split indices, warnings, failures, and test membership including deliberately unscored initial rows. Failed folds suppress all pooled metrics. The range flag is a marginal numeric predictor check only. Remove the held-out response column before prediction and reject a response symbol on the RHS or named response as group/time. Training-only registered automatic starts are recomputed by the inherited refit adapter. The analyst must establish predictor availability, dependence structure, formula environment, starts, weights, preprocessing and selection protocol: `prespecified=TRUE` is a declaration, not proof. Requiring an already fitted converged object can itself cause selection bias; independent external testing or nested selection is needed for an unconditional evaluation. No automatic leak detection of arbitrary transformed predictors or external code. `nl_compare` continues to use shared row/group folds and reports exploratory scope; target-aware model comparison/averaging is deferred to 09C. No changes to conformal algorithms in 09A.

## Independent reference and audit

`python tools/reference_validation_09a.py` executed: 100/100 checks passed, seven reference scenarios including four temporal designs, 12 bounded nonlinear SciPy least-squares fits, hand-computable unbalanced-group and signed-loss controls, and a fixed whole-group split control. These are independent references, not R runtime evidence. See `inst/metadata/validation_09A/09A_reference_*.csv` for precise metrics, time cutoffs and checks. All 38 historical backlog items remain open. Six new native test blocks are authored but not executed. Static example and roxygen checks cover 84 scientific functions and 91 exports, respectively; lexical counts do not establish executable examples.

## Windows 11 native validation

1. Compare `Get-FileHash -Algorithm SHA256 <snapshot>` with SHA256SUMS.txt. Extract the snapshot in a writable directory. Install R >= 4.2, compatible Rtools, digest, magrittr, testthat, knitr and rmarkdown; install optional backends needed by the prior suite.
2. From the parent directory run `R CMD INSTALL nlrFlow`, then `Rscript -e "testthat::test_local('nlrFlow', filter='validation-target-09a|validation-01f4')"`. Save logs and sessionInfo. Verify tied times, group isolation, gap, failure ledger, exact source IDs, unscored rows, signed bias, stable metrics and legacy calls. Repeat with date/time classes, irregular times, group vectors and reordered rows.
3. From the extracted source directory run `Rscript tools/benchmark_validation_09a.R`. It compares actual R point-prediction errors to independent SciPy results at tolerance 1e-5, records out-of-fold CSVs and RDS objects. Any discrepancy must be investigated rather than relaxed without justification. Confirm the same train/test membership and all fit warnings; the four temporal examples are deterministic synthetic controls, not real-world performance claims.
4. Run the complete test suite `Rscript -e "testthat::test_local('nlrFlow')"` from the parent directory. Render v13 and v16 and execute the updated nl_cv examples. Use actual deployment studies with independent held-out sites/seasons and prespecified selection/preprocessing; compare row vs unit risk and record available covariates at forecast origin. Do not treat training folds as independent replicates for a naive standard error.
5. Run `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.9.0.9001.tar.gz`. Capture warnings, errors and skips. Re-run historical validation stages on their respective snapshots or adapt their version-specific assertions transparently. No release gate closes before native validation.

## Scientific sources

- Roberts et al. (2017). Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. https://doi.org/10.1111/ecog.02881
- Hyndman and Athanasopoulos. Forecasting: Principles and Practice, 3rd ed., section 5.10. https://otexts.com/fpp3/tscv.html

## Next

09B: hierarchical conformal prediction, proposed 0.9.0.9002. Target-specific coverage, exchangeability and hierarchical scoring require their own validation.
