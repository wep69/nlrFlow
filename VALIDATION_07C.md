# 07C: specialized quantile and resistant regression

Version 0.7.0.9003; development source snapshot, not an R-built release.

## Scope and decisions

The four existing public entry points remain unchanged. Complete model rows and explicit finite named starts are required for formula-based fitting. Native `nlrob` status is distinguished from internal NLS status. Native `nlrq` convergence remains unknown. Quantile fitting accepts one tau per call; mixed quantiles may use several distinct taus. Gaussian likelihood, generic uncertainty, automatic refitting and inference are not licensed by these adapters. Point prediction is restricted to native/formula agreement and retains target metadata; native estimation-row alignment remains uncertified. The pinball and empirical tie-bracket scores are descriptive and are not independent predictive validation.

The QRNLMM adapter validates input dimensions, records supplied arguments, RNG state and quantile order, and retains native output without claiming native row alignment or marginal quantiles. The penalized group estimator records the smooth loss and ridge penalty separately, rejects nonconvergence, and treats inverse penalized curvature as numerical geometry, not sampling covariance. Parameter units affect the ridge penalty. No cGAL implementation is claimed. Independently fitted quantile curves can cross; no noncrossing claim. Legacy specialized fits require refitting for point prediction.

Consulted API references (HTML): https://rdrr.io/cran/quantreg/man/nlrq.html ; https://cran.r-project.org/web/packages/robustbase/refman/robustbase.html ; https://search.r-project.org/CRAN/refmans/qrNLMM/html/QRNLMM.html . Native implementation/version compatibility must be confirmed locally. See existing bibliography for scientific references; no new bibliographic claim is made here.

## Executed independent evidence

`python -B tools/reference_quantile_07c.py <new-output-folder>` (numpy/scipy). 132/132 tolerance checks; 45 recorded numerical attempts; 42 optimizer success flags. Three penalized-group comparisons reported at least one optimizer unsuccessful flag, although their objective, parameter and gradient checks met the declared tolerances. Retain these as flagged, not as successful converged fits. Known-Km saturation amplitudes use weighted empirical quantiles vs linear programming; group penalties compare two parameterizations with gradients. These restricted mathematical references are not R implementation tests, full nonlinear parameter recovery, calibration or evidence of resistance to arbitrary leverage contamination.

## Windows 11 replay

Extract the snapshot to a fresh folder and work in the nlrFlow root in R >=4.2. Install compatible R packages and Rtools if needed. Do not reuse old fit objects.

```r
install.packages(c("digest","magrittr","testthat","minpack.lm","robustbase","quantreg","qrNLMM"))
for (f in list.files("R",full.names=TRUE,pattern="[.]R$")) parse(f)
install.packages(".",repos=NULL,type="source")
library(nlrFlow)
testthat::test_file("tests/testthat/test-quantile-contract-07c.R")
testthat::test_local(".")
sessionInfo()
```

Native backend replay, from the package root (use a fresh output path):

```
Rscript tools/benchmark_quantile_07c.R C:/nlrFlow-validation/07C-replay
Rscript tools/validate_release.R . core C:/nlrFlow-validation/07C-core
```

After installing all Suggests and vignette tooling, run `Rscript tools/validate_release.R . full C:/nlrFlow-validation/07C-full` in a separate output directory. Preserve logs, warnings, skips and failed attempts. Run the three QRNLMM help examples (agronomy, physiology and soil) with multiple seeds; check native quantile order, group mapping, trajectories, convergence criteria and prediction identity. No native QRNLMM comparison is certified by the current snapshot. Expand later to independent-unit calibration, quantile crossing, heteroscedasticity, vertical and leverage contamination, stochastic stability and estimator-specific inference. All 38 prior backlog items remain OPEN. R/Rscript, native tests, vignette execution, R CMD build and R CMD check: NOT RUN here.
