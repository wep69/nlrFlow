# nlrFlow 0.11.0.9003 | 11C | Scientific curve contrasts

Base: 0.11.0.9002 (11B). Development source snapshot. Native R, Julia and R CMD check NOT RUN. All 38 historical gates remain open.

## Implementation and restrictions

`nl_curve_contrast()` accepts one verified converged fixed-effect NLS fit, a named list of target covariate frames and a common reference. The predictor coordinates must be identical, finite and strictly increasing, with at least two distinct points. All other covariates in the mean formula must be constant within each curve and the exact combination must occur in the estimation sample; the grid is restricted to the observed predictor range in that stratum. Range overlap does not demonstrate continuous or causal support. Numeric covariates must match the observed fixed values exactly; no marginal averaging is performed. Existing `nl_curve_test()`, `nl_contrast()` and derived functions are preserved.

Quantities: point response, signed composite trapezoidal AUC on the common grid, and interval-average slope (secant, not instantaneous rate). Differences use null zero. Ratios use log(target)-log(reference) with null zero on analysis scale and null one on reporting scale. All quantities must be positive for ratios, including all numerical perturbations; rate ratios are excluded. The full coefficient covariance from the audited common-fit adapter is used, including cross-curve covariance. Numerical gradients of primitive quantities use the existing deterministic, smoothness and step-size checks before combining by the chain rule. The method may conservatively reject near-zero or nonsmooth derivatives. `wald` and `contrast_covariance` are on the analysis scale; the reported intervals are exponentiated for ratios. Zero-SE inference is undefined. Joint Wald tests require independent full-rank contrasts; redundant contrasts are not silently reduced. `adjust="holm"` is the default; pointwise intervals remain distinct from simultaneous Bonferroni intervals over the entire specified finite family. There is no continuous band or equivalence claim. Design/covariance rules remain those of the 05B contract, including supported simple DIC, DBC and factorial declarations, HC/CR restrictions and explicit confirmation. No new GNLS/NLME or Bayesian adapter, automatic inflection/peak/critical dose contrasts, or cross-fit pooling is provided. Smooth user-defined landmark and parameter contrasts can use existing `nl_contrast(functional=...)` where supported.

For background on log-ratio back-transformation and finite-family multiplicity, see https://rvlenth.github.io/emmeans/articles/comparisons.html and https://rvlenth.github.io/emmeans/articles/confidence-intervals.html (documentation consulted; nlrFlow does not call emmeans).

## Independent reference evidence (executed)

From source root, run `python tools/reference_11c.py` with NumPy and SciPy. Three fixed-effect nonlinear least-squares fits (saturating response, exponential growth, exponential decay) are generated from deterministic synthetic data. Analytic gradients of point, AUC and secant quantities are compared with independent finite differences. The script verifies shared covariance identities, covariance rank and positive semidefiniteness, Holm monotonicity, Bonferroni interval nesting, log-ratio transformations and stratum overlap. All 78 checks passed; 78 contrast rows are recorded under `inst/metadata/validation_11C/`. These are mathematical reference calculations, not execution of the R implementation or a repeated-sampling coverage study.

## Windows 11 native validation (pending)

1. Install R >= 4.2 and matching Rtools if needed. Verify `Get-FileHash -Algorithm SHA256 nlrFlow_0.11.0.9003_11C_source_snapshot.tar.gz` and extract with `tar -xzf nlrFlow_0.11.0.9003_11C_source_snapshot.tar.gz`.
2. In R from the parent folder:

```r
install.packages(c("digest","magrittr","testthat","pkgload"))
pkgload::load_all("nlrFlow")
testthat::test_file("nlrFlow/tests/testthat/test-curve-contrast-11c.R")
example(nl_curve_contrast)
```

Run all five new test blocks, inspect warnings/errors/skips, and compare the analytic covariance and ratio identities. Run the prior contrast tests and `testthat::test_local("nlrFlow")` with applicable optional packages. Record `sessionInfo()`. Do not infer acceptance from skipped tests. If the source load cannot find metadata, install from the extracted source first and repeat in a fresh session. Check sensitivity of local Wald approximations in weakly identified cases before scientific use.
3. Run `R CMD build nlrFlow`, then `R CMD check --as-cran nlrFlow_0.11.0.9003.tar.gz` with all needed vignette packages. Render updated vignettes. Follow `VALIDATION_10G.md` for R/Julia verification. The supplied TAR.GZ is a source snapshot, not an R CMD build artifact.

Next: 11D, uncertainty and practical relevance. Pending: native inference and coverage, automatic derived landmarks, mixed/hierarchical comparisons, Bayesian contrasts and support beyond fixed strata. No scientific acceptance gate closed.
