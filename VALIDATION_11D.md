# nlrFlow 0.11.0.9004 | 11D | Uncertainty and practical relevance

Base: 0.11.0.9003 (11C). Development source snapshot, not R CMD build output. R, Rscript and Julia unavailable; native execution, examples, vignettes and check NOT RUN. All 38 historical gates remain open.

## Scope and contracts

`nl_practical_effect()` accepts a Wald data frame with estimate, positive finite SE and positive reference df (including Inf), or a matrix of finite, equally weighted joint posterior effect draws. Margins are scalar or aligned vectors, chosen by the researcher; they must straddle zero on the analysis scale. Use positive effects for benefit. For outcomes such as disease incidence where lower is better, reverse the contrast. On the log-ratio scale use log margins and log estimates/SE, not exponentiated ratios. No automatic unit conversion. For common-fit curve effects, use `nl_curve_contrast(...)$wald` on the correct scale; preserve the original covariate and estimand definitions. For posterior derived effects, compute quantities within the same draw and preserve joint dependence. This adapter neither fits models nor computes covariance, and does not automatically propagate uncertainty to new nonlinear features. A user-declared prespecified family is not a verified confirmatory design.

### Wald t or normal inference

Given estimate e, standard error s, lower L and upper U, p_L is the upper-tail t probability at (e-L)/s and p_U the lower-tail probability at (e-U)/s. The intersection-union TOST p-value is max(p_L,p_U); for a single unadjusted test with alpha=.05, equivalence is equivalent to the 90% pointwise CI lying strictly inside the margins (apart from rounding at equality). Benefit and harm use the upper-tail test against U and lower-tail test against L respectively. Noninferiority uses p_L. Difference from zero uses a two-sided test. Report all five claims per effect; Holm (default), Bonferroni or no adjustment across the full family. Pointwise 95% and 90% intervals are not adjusted simultaneous intervals. Reject zero SE, missing or nonfinite inputs instead of silently dropping rows. Classification uses adjusted p < alpha for equivalence, benefit or harm, otherwise inconclusive. Noninferiority and difference from zero are separate flags. Validity depends on the supplied reference distribution and model/experiment assumptions; Wald approximations may be unreliable for nonlinear, boundary or weakly identified parameters.

### Posterior mass

Reports proportions strictly below L, strictly inside (L,U), strictly above U, and exactly at either boundary, with empirical type-1 equal-tailed intervals. Noninferiority is the mass strictly above L. No arbitrary probability threshold, HDI-ROPE decision, Bayes factor, MCSE, ESS audit or MCMC certification. The four disjoint masses sum to one. Use the posterior diagnostics and calibrated derived draws before interpreting mass; marginal mass is not a simultaneous decision rule. No frequentist p-adjustment is applied.

References: Lakens (2017), *Equivalence Tests: A Practical Primer for t Tests, Correlations, and Meta-Analyses*, https://doi.org/10.1177/1948550617697177; Kruschke (2018), *Rejecting or Accepting Parameter Values in Bayesian Estimation*, https://doi.org/10.1177/2515245918771304 (distinct HDI-ROPE rule, not implemented here).

## Independent evidence (executed)

Run `python tools/reference_11d.py` with NumPy and SciPy from source root. 64 checks passed: seven Wald scenarios, four analytic normal posterior masses approximated by deterministic quantile grids, one discrete mass example, Holm/Bonferroni identities and a 100,000-replicate known-SE normal simulation. Boundary false-equivalence rates: 0.04960 and 0.04991; FWER of a two-equivalence-only Holm family: 0.04923 (seed 1104). This simulation is not a coverage study of fitted nonlinear models or the full five-claim family. The combined fixture adjustment is a mathematical test of the algorithm, not a scientifically prespecified family. Files in `inst/metadata/validation_11D/` record all references. None executes the R implementation.

## Windows 11 validation (pending)

1. Verify SHA-256 with `Get-FileHash -Algorithm SHA256 nlrFlow_0.11.0.9004_11D_source_snapshot.tar.gz`. Extract with `tar -xzf nlrFlow_0.11.0.9004_11D_source_snapshot.tar.gz` into an empty folder.
2. Use R >= 4.2 and matching Rtools if needed. From parent folder, run:

```r
install.packages(c("digest","magrittr","testthat","pkgload"))
pkgload::load_all("nlrFlow")
testthat::test_file("nlrFlow/tests/testthat/test-practical-effect-11d.R")
example(nl_practical_effect)
```

Run all six test blocks; inspect failures, warnings and skips. If metadata cannot be found in a source load, install the extracted source and repeat in a clean session. Run 11C contrast tests, posterior diagnostics/SBC tests, and all existing tests with applicable dependencies. Record sessionInfo(). Refit realistic nonlinear simulations with weak identification and clustered data before applying inference; compare nominal error/coverage to appropriate reference methods.

3. Execute `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.11.0.9004.tar.gz` with required vignette packages. Render v08 and v12 and inspect the other vignettes. Follow VALIDATION_10G.md for the Julia environment. Do not count skipped tests as passing.

Next: 11E, interpretability of hybrid and SciML models. Pending: automatic uncertainty propagation for nonlinear landmarks, calibrated posterior decision rules and MCSE, hierarchical covariance adapters, native runtime validation. No scientific acceptance gate closed.
