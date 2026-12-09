# 01F.6 local validation

Source snapshot 0.3.0.9006; no R or Julia runtime available during preparation.

From the extracted source directory, run the following in R (R 4.2+):

```r
install.packages(c("magrittr", "digest", "testthat", "minpack.lm"))
# Install the snapshot from its extracted package source directory.
# Run from the package directory after installation:
library(nlrFlow)
testthat::test_file("tests/testthat/test-advanced-numeric-01f6.R")
testthat::test_dir("tests/testthat", load_package = "installed", package = "nlrFlow")
```

From its parent directory run `R CMD INSTALL nlrFlow`, `R CMD build nlrFlow`, and
`R CMD check --as-cran nlrFlow_0.3.0.9006.tar.gz` (install optional dependencies
for full checks; follow the existing Windows 11 setup). Test optional RTMB,
IPEC, BayesRTMB and Julia adapters separately. Do not classify skipped tests as
passed. Preserve logs, platform, installed versions and seeds. The Python
validator uses numpy/scipy and independent numerical references; it does not
execute R. Previous lexical validators remain part of the regression suite.

## Limits

- Cubature is exact for affine moments, not a general calibrated interval.
- Local Jacobian rank depends on design, point, finite difference and tolerance;
  column normalization is not a measure of absolute parameter sensitivity.
- Hessian checks are local; convergence code alone does not prove a global
  optimum, regular likelihood, valid coverage or absence of other constraints.
- Continuous OAT trajectories are not the classic discrete optimized Morris grid;
  Sobol assumes independent uniform inputs. No Monte Carlo confidence intervals.
- ABC excludes failed summaries and reports cutoff ties; validity depends on
  simulator, prior, summaries and acceptance threshold. Failure may select a
  conditional subset of prior draws.
- Greedy local design still uses ridge scoring; rank is computed separately.
- BayesRTMB/ADVI/Laplace, posterior sampling diagnostics, exact structural
  identifiability and complex design adapters need separate validation.
- Frequentist contrasts now return `statistic` and `df`, not `z`. Penalized
  quantile curvature inverse is not reported as frequentist `vcov`.
