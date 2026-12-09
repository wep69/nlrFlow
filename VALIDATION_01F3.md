# 01F.3 uncertainty contracts (development snapshot 0.3.0.9003)

Implemented, pending R runtime testing. No empirical coverage, convergence rate, or release certification is claimed.

## Scientific scope

Fixed-effect NLS-compatible engines with a verified fit specification, finite coefficients, confirmed convergence, and aligned estimation rows. For error simulation, the response must be an untransformed numeric column. Independent case sampling assumes independent rows; cluster sampling assumes independent clusters and keeps all rows and labels of the sampled cluster. A user must establish the design. Stratified, hierarchical and time-block resampling, correlated/complex variance functions and mixed-model/new-cluster prediction require separate adapters and are not certified here.

For weights proportional to inverse error variance, explicitly set `error_model="inverse_variance"` in weighted residual, parametric or wild bootstrap, and weighted prediction intervals. Raw residuals are observed minus fitted; standardized residuals are sqrt(w) times raw residuals. The residual bootstrap centers them and applies a residual degrees-of-freedom correction, then divides sampled values by sqrt(w). Parametric Gaussian simulation uses the plug-in weighted residual scale sqrt(sum(w*e^2)/df). Wild bootstrap uses raw residuals and Rademacher multipliers, without leverage correction. Case and cluster sampling transport original weights with row indices. Weighted prediction for newdata requires positive weights in the same scale; prediction intervals with cluster bootstrap are blocked. The assumption is not inferred from the presence of weights.

BCa is restricted to independent case/cluster units, with at least five units and ten accepted draws (minimum computational gates, not sample-size recommendations). Full deletion of each independent unit is required; degenerate acceleration, infinite bias correction, or a pole causes an explicit error. Ties use midrank correction. Tail-resolution warnings and conditional draw counts do not establish unconditional coverage. Failed profile intervals cannot silently become Wald intervals. Wald uses a residual t quantile under a local NLS approximation. Bounds and scientific domain checks reject invalid parameter-simulation draws; coverage near boundaries is not assured. For custom formulas only finite predictions and recorded bounds are checked, not scientific admissibility.

Pointwise prediction and confidence intervals use parameter draws or accepted bootstrap coefficients. Finite-grid simultaneous mean bands use the quantile of maximum absolute deviation from the fitted curve divided by the root mean squared draw deviation at each nonconstant grid row. This is an approximate joint mean band on the specified grid, not a simultaneous prediction interval or a continuum guarantee. Gaussian new-observation noise is independent and uses plug-in scale, so it omits uncertainty in residual scale and is not a general heteroscedastic/mixed-model adapter. Bayesian pointwise prediction retains backend posterior expected/predictive draws; Bayesian calibration is outside 01F.3.

## Local validation

Run from the extracted source directory in R >= 4.2 with dependencies installed:

```r
# In an R session with devtools/testthat installed:
devtools::load_all(".")
testthat::test_file("tests/testthat/test-uncertainty-01f3.R")
devtools::test(".")
```

Then from a shell in the parent directory run `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.3.0.9003.tar.gz` (adjust the source directory name if needed). Run all static scripts separately. For R versions requiring MASS for the profile method, install the suggested package.

The new ten testthat scenarios have not been executed here. Simulations of bias, coverage, cluster size imbalance and prediction calibration are required in later phases; no performance claims are based on static checks.
