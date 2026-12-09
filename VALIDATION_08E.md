# nlrFlow 0.9.0 | 08E | development snapshot

**Native R NOT RUN.** No R or Rscript in the environment. No native backend validation, vignette rendering or R CMD check performed.

## Scope and decisions

- `nl_sbc()` adds one scientific export, preserving all 90 previous interfaces. 91 total exports, 84 scientific, seven infrastructure; 74 scientific blocks. Historical audits retain their original counts.
- Callbacks: `prior()` returns one named parameter vector, `simulate(theta)` creates data, each method receives `(data, n_draws, seed)` and returns `list(draws=matrix, status="ok", dependence="iid")`. Exact row count and parameter identity are enforced. Use `approx_independent`, `dependent` or `unknown` when appropriate; `iid` is a declaration, not a proven property. The `quantity(theta,data)` function must be deterministic, fixed before simulation and return consistently named finite quantities. All callbacks must honor supplied seeds, avoid changes to RNG kinds and external state, and never use hidden truth in fitting. Data and seeds are shared across methods; fit and rank stages have separate seeds.
- Rank = number strictly below truth plus an independent uniform integer between zero and tie count inclusive. Histogram null mass is exactly the count of possible ranks in each bin divided by M+1. Simultaneous binomial envelopes use Bonferroni over methods, quantities and bins; withheld for any method with failed/warning attempts or non-iid declarations. Missing generations and failed fits remain in the ledger; available ranks from diagnostic failures are descriptive, not a certified subset. Coverage is central randomized rank mass, not coverage of arbitrary credible intervals. Binomial intervals are marginal for eligible coverage summaries. No automatic thinning, backend inference or proof of calibration. Use native diagnostics and retain chain structure before drawing a prespecified approximately independent subset. No envelope flag is not a pass certificate. No scientific acceptance or backlog closure claim.
- `plot()` shows observed counts, expected counts, and available simultaneous reference limits. The method and quantity must be specified. Data-dependent quantities such as joint log likelihood should be included; marginal rank checks alone can miss incorrect inference.

## Independent reference

`python tools/reference_bayes_08e.py` executed using NumPy and SciPy, seed 8205, 2,000 replicates and 99 draws in each of nine scenarios. 30/30 checks passed. Exact finite central rank mass is 0.96 for the nominal 0.95 level. CSV tables include all histogram counts and summary metrics. Gaussian Laplace, correlated Gaussian mean-field and fixed-epsilon ABC targets are mathematical reference constructions, not measurements of native R or BayesRTMB. The repeated-draw case is ineligible for the iid envelope. No native elapsed-time or credible-interval coverage certification.

## Windows 11 validation

1. Verify SHA-256 using `Get-FileHash -Algorithm SHA256 <archive>`, extract `nlrFlow/` in a writable directory. Install R >= 4.2, compatible Rtools, digest, magrittr, testthat, knitr and rmarkdown. Install optional backend dependencies for the prior phases and record `sessionInfo()`.
2. From parent directory run `R CMD INSTALL nlrFlow`, `Rscript -e "testthat::test_local('nlrFlow', filter='bayes-sbc-08e')"`, then `Rscript -e "testthat::test_local('nlrFlow')"`. Record errors, warnings and skips.
3. From extracted source directory run `Rscript tools/benchmark_bayes_08e.R`. Inspect `08E_attempts.csv`, `08E_ranks.csv`, `08E_native_sbc.rds` and `08E_rank_histograms.pdf`. Compare exact and local Laplace for the conjugate amplitude model, and inspect the deliberately underdispersed control. These are stochastic screens, not automatic release criteria. Test all-failure, ties, names, unequal bin sizes, warnings and dependence cases. Re-run with a second seed; save full outputs.
4. For native MCMC/ADVI/ABC, implement callbacks on the same prior-predictive generator and parameter scales. Use `nl_bayes_diagnose()` for MCMC and retain chain structure, diagnose dependence per test quantity, record all fits and warnings; mark non-iid honestly. For ABC fixed tolerance, require the requested independent accepted draws; failure is recorded, never fill by duplicating draws. For Laplace and ADVI transform samples to the physical coordinates before returning. Compare both parameter and log-likelihood ranks, empirical credible interval coverage separately, and elapsed time. Native multi-engine replay remains an open gate.
5. Render v12 and v26, verify all examples, then `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.9.0.tar.gz` from the parent. Regenerate documentation with roxygen2 only after comparing with curated manuals. Historical static scripts may require version-specific checks on their original snapshots rather than the new export count.

## Sources

- Talts et al. (2018), https://arxiv.org/abs/1804.06788
- Modrak et al. (2025), https://doi.org/10.1214/23-BA1404
- Stan User's Guide, https://mc-stan.org/docs/stan-users-guide/simulation-based-calibration.html

## Next

09A: validation by prediction target; version 0.9.0.9001 proposed. Phase 08 source cycle complete, native and scientific acceptance pending.
