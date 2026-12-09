# nlrFlow 0.8.0.9003 | 08C | development snapshot

**Native R NOT RUN.** R/Rscript not available in this environment. No native compilation, PSIS replay, Stan refit, vignette rendering or R CMD check is claimed.

## Scope and decisions

- `nl_bayes_compare()` is enabled only for posterior sampling fits newly created by `nl_bayes()` from 08C onward, with a conservative allow-list of fit options, continuous univariate Gaussian/Student identity-link response, simple formulas and identical complete ordered data. It requires `independent_rows=TRUE`. Native retained data, Stan N/Y and reversed-data likelihood replay are checked. The native standata and data checks deliberately fail closed when the backend representation cannot be matched.
- No observation or response reordering between candidates is silently performed. Same response name and data do not by themselves establish units or independence; the investigator must check the actual design. No leave-group-out, leave-future-out, censoring, weighting, custom Stan modifications or hierarchical prediction targets are supported here.
- PSIS-LOO uses `loo::loo()` dispatch to brms. Pointwise and aggregate estimates are checked, and Pareto k uses `min(1 - 1/log10(S), 0.7)` for retained draws S. A finite k at or above the threshold is a failure; missing or otherwise undefined evidence is incomplete. Sampling screen fail/incomplete also withholds ranking/weights. Warnings from sampling and native LOO are retained; repair errors preserve the initial diagnostic result and withhold ranking. An unresolved repair is not evidence of a successful correction. Native `reloo` may return unavailable diagnostics; in that event the conservative screen remains incomplete.
- The native weighting methods are stacking and pseudo-BMA with Bayesian bootstrap (native default). The seed controls weighting, not Stan refits. Weights are not model probabilities. Predictive performance is not causal or biological model adequacy. `nl_curve_test()` directs Bayesian callers to the explicit comparison interface rather than inferring independence.

## Independent references executed

`python tools/reference_bayes_08c.py`: 63/63 checks. Three normal-normal conjugate scenarios, six observations and two candidate priors per scenario. Exact LOO log predictive scores checked by numerical integration; aggregate LOOIC, SE, paired SE, stacking against a dense grid and unbootstrapped pseudo-BMA identities. These references do not exercise PSIS smoothing, bootstrap pseudo-BMA, or native repairs. CSV artifacts in `inst/metadata/bayes_08C/`.

## Windows 11 native validation

1. Extract the source snapshot into a writable directory; the folder is `nlrFlow`. In PowerShell verify the archive with `Get-FileHash -Algorithm SHA256 <archive>` against the accompanying SHA256 file. This is a source snapshot, not an R-built tarball.
2. Install R (>=4.2), compatible Rtools, a supported Stan backend and the packages `digest`, `magrittr`, `testthat`, `brms`, `posterior`, `loo`, `knitr`, `rmarkdown` plus the other optional dependencies used by the package. For CmdStanR install CmdStan and verify its toolchain; alternatively set `NLRFLOW_STAN_BACKEND=rstan` for the benchmark. Use the versions installed on the PC and save `sessionInfo()`.
3. From the parent directory of the extracted source, run `R CMD INSTALL nlrFlow` and then `Rscript -e "testthat::test_local('nlrFlow')"`. Specifically run `Rscript -e "testthat::test_local('nlrFlow', filter='bayes-loo-contract-08c')"`. Run the earlier tests as well, including backend registry changes and 08A/08B. Record actual errors, warnings, skips and versions.
4. With package installed, from the extracted package directory run `Rscript tools/benchmark_bayes_08c.R`. Verify both candidates fit, the native row audit succeeds and the pointwise identities hold. This compiles two nonlinear Stan models. A withheld ranking is an acceptable diagnostic outcome, not evidence of passing MCMC. Run with `$env:NLRFLOW_RUN_LOO_REPAIRS='true'` for the native repair paths; record the initial and final Pareto diagnostics and any repair errors. Also test a deliberately high-influence case and compare selected observations against exact held-out refits, and verify actual bootstrap pseudo-BMA outputs; the provided driver is a smoke test, not full calibration.
5. Use the same folder to regenerate Rd with roxygen2 if available; inspect the changes, do not automatically replace curated Rd. Run `R CMD build nlrFlow` from the parent, then `R CMD check --as-cran nlrFlow_0.8.0.9003.tar.gz` on the **built** archive, not the development snapshot. Render v12 and the case study vignettes with knitr/rmarkdown, recording all warnings. Scientific/release gates remain open until actual results are reviewed.

## Sources

- https://paulbuerkner.com/brms/reference/loo.brmsfit.html
- https://paulbuerkner.com/brms/reference/log_lik.brmsfit.html
- https://paulbuerkner.com/brms/reference/standata.brmsfit.html
- https://paulbuerkner.com/brms/reference/loo_moment_match.brmsfit.html
- https://mc-stan.org/loo/reference/loo-glossary.html
- https://mc-stan.org/loo/reference/loo_model_weights.html
- https://mc-stan.org/loo/reference/loo_compare.html

## Next subphase

08D: Laplace, ADVI and ABC approximation contracts; compare against exact posterior references and document method-specific limitations. All 38 historical backlog items remain open.
