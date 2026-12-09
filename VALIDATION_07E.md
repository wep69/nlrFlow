# 07E: state-space adapters (0.8.0 development source snapshot)

Two public functions revised. `nl_state_space()` requires numeric columns, a finite strictly increasing numeric time grid and at least two rows. No sorting or imputation; NA is passed to the native backend, which must validate observation/input-specific missingness. Native numeric convergence code and finite objective/estimates are recorded, not scientific certification. `nl_error_decompose()` rejects duplicate, overlapping and unresolved noise names. Supply known fixed values via the new optional `fixed_parameters` argument; they are user-declared, not verified by the backend. Estimated covariance is used only if aligned, finite, symmetric and numerically positive definite after native convergence. Absolute cross-component correlation >= .95 is a heuristic screen, not an identifiability test. No additive variance shares or generic forecast intervals are asserted. Native prior/posterior/smoothed quantities are preserved without assuming a common scale. Existing objects with unknown parameters must be refitted or explicitly supplied known fixed values.

The internal exact scalar OU reference assumes direct Gaussian measurements, known parameters, independent noise, positive mean-reversion rate and measurement SD, nonnegative diffusion and initial variance. Its initial state is the prior at the first observation time; NA skips measurement update. It separates transition variance, latent-state variance and measurement variance. The reference is not a replacement for ctsmTMB. Independent Python recursive results were compared with dense Gaussian conditioning and joint density: 51/51 checks, six cases, 120 fixture rows; absolute tolerance 2e-9. Python requires NumPy and SciPy. Run `python tools/reference_state_space_07e.py` in a disposable source copy (overwrites the reference CSVs).

## Windows 11 replay

Extract this snapshot to a fresh directory. In R >= 4.2, set the working directory to its package root. Install dependencies and the optional backend (Rtools may be needed for source dependencies).

```r
install.packages(c("digest","magrittr","testthat","ctsmTMB"))
for(f in list.files("R",pattern="[.]R$",full.names=TRUE)) parse(f)
install.packages(".",repos=NULL,type="source")
library(nlrFlow)
testthat::test_file("tests/testthat/test-state-space-contract-07e.R")
testthat::test_local(".")
sessionInfo()
```

PowerShell with Rscript on PATH (use new output folders):

```powershell
Rscript tools/benchmark_state_space_07e.R C:/nlrFlow-validation/07E-backend
Rscript tools/validate_release.R . core C:/nlrFlow-validation/07E-core
```

After installing optional dependencies and vignette tools, run `Rscript tools/validate_release.R . full C:/nlrFlow-validation/07E-full`. Regenerate Rd with roxygen2 before release. Native benchmark compares exact and backend NLL at native estimates under small RK4 steps (absolute difference <= .05 is a provisional audit gate). Investigate likelihood normalization, initial-time conventions and solver tolerance before attributing differences to numerical failure. Benchmark outputs retain warnings/errors, native fits and exact tables. Inspect native state alignment and innovations, then compare prior and posterior moments explicitly; these backend comparisons, nonlinear/multivariate state models, forecasting, likelihood profiles, coverage and full R CMD check remain pending. Do not interpret parameter correlation as a global identifiability result. All 38 prior backlog items remain open. Native R NOT RUN in this environment. Phase 08A (Bayesian priors and transforms) is the next source development stage, not a certification of phase 07.
