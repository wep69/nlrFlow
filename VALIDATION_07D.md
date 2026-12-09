# 07D: Gaussian observation mechanisms and functional EIV

Development source snapshot 0.7.0.9004, not an R-built release. Public signatures and NAMESPACE remain unchanged. No new dependencies. Censored placeholders and inactive bounds are ignored, including during initialization. Fully observed unrestricted fits may use NLS as a starting reference; other observation mechanisms do not use a naive NLS preliminary fit. The multistart ledger reports scale starts and optimizer codes, not evidence of global optimality. `fitted` is the latent conditional mean; no imputation or selected-population mean is implied. Truncation is conditional on known, row-aligned selection limits. The functional EIV model assumes known positive SDs, independent Gaussian errors, one latent fixed predictor per row and no structural predictor distribution. Its optimization coordinates are standardized displacements; covariance is joint local curvature restricted to mean parameters, not sampling coverage evidence. Parameter starts must be unique and named; reserved names `sigma` and `log_sigma` and data-column conflicts are rejected. Named EIV bounds must match the parameter names. The measurement-error optimization field `par` now contains standardized latent coordinates; use `latent_predictor` for original units. Refit old objects before relying on new fields.

Independent reference: `python -B tools/reference_observation_07d.py <new-directory>` with NumPy and SciPy. 61/61 checks and 9/9 optimizer success flags. Shifted-density quadrature tests normal interval mass to approximately 40 SD; conditional densities compared to SciPy truncated normal; linear EIV profile compared to joint optimization; ordinary Gaussian ML compared to analytical least squares. Mixed censoring contributions checked by quadrature. This does not certify nonlinear parameter recovery, R execution, coverage, finite/global optimum existence or identifiability.

## Windows 11 replay

Extract the source snapshot into a fresh directory, open R >= 4.2 in the package root and run:

```r
install.packages(c("digest","magrittr","testthat","minpack.lm"))
for (f in list.files("R",pattern="[.]R$",full.names=TRUE)) parse(f)
install.packages(".",repos=NULL,type="source")
library(nlrFlow)
testthat::test_file("tests/testthat/test-observation-contract-07d.R")
testthat::test_local(".")
sessionInfo()
```

From PowerShell, with Rscript on PATH:

```
Rscript tools/benchmark_observation_07d.R C:/nlrFlow-validation/07D-replay
Rscript tools/validate_release.R . core C:/nlrFlow-validation/07D-core
```

After installing all optional dependencies and vignette tooling, run `Rscript tools/validate_release.R . full C:/nlrFlow-validation/07D-full`. Use new directories. Regenerate help files using roxygen2 before release. Preserve warnings and error logs; inspect fitted row contributions, scale, local curvature, sensitivity to starts and parameter domains. Extend native benchmarks to severe censoring, interval-only data, narrow truncation, extreme scale, nonlinear EIV and incidental-parameter uncertainty. Unknown error variances, structural EIV, latent-coordinate bounds, informative censoring, correlated errors and non-Gaussian responses are not supported. All 38 historical backlog items remain open. Native R tests, R CMD build/check and vignette rendering NOT RUN here.
