# nlrFlow 0.11.0.9002 | 11B | Finite-support curve geometry

Base: 0.11.0.9001 (11A). Source development snapshot; native R, Julia and R CMD check NOT RUN. Historical acceptance gates remain open.

## Implementation and scope

`nl_curve_features()` accepts explicit canonical scalar parameters for the 24 registered families, a strictly increasing grid, unit labels and an optional response threshold. It reuses the 11A point and domain contract and leaves `nl_derive()` and its fitted-model uncertainty interfaces unchanged. The nonuniform three-point quadratic stencil provides numerical first and second derivatives on interior points. RGR is the signed slope divided by a positive response; otherwise it is undefined. Endpoint derivatives and stencils touching linear/quadratic plateau or theta=1 nonrectangular-hyperbola transitions are omitted, rather than interpolated across a kink. This exclusion is conservative even for the continuous first derivative of the quadratic plateau.

The refined grid bisects all original intervals and inserts known plateau transitions inside support. The comparison uses the same original predictor coordinates. Audit fields give the number of finite comparisons and maximum absolute differences in their respective units. These are descriptive diagnostics, not an error bound or a statistical test. The sampled maximum slope is not a continuous optimum. The exact growth contract supplies a support-restricted maximum for the six existing growth families, with undefined maxima at singular boundaries. Phase lengths are partitioned at the analytical inflection (where defined) or classified as decelerating for Chapman-Richards or Weibull shape <=1. No additional phase boundaries are inferred.

The signed AUC is computed using trapezoids on both grids and adaptive quadrature via the existing estimand contract. Above-threshold duration is the measure of the predictor interval where the piecewise linear interpolant is at least the threshold. Equality on a flat interval counts; a single isolated equality point has zero length. It is not a certified root solution. When the predictor is dose or irradiance, duration is a width in predictor units, not time. AUC over irradiance is not carbon accumulation over time. No unit conversions, confidence intervals, simultaneous bands or group comparisons are supplied by the new API. Use `nl_derive()` for its existing fit-based inference where supported.

## Independent reference evidence (executed)

Run `python tools/reference_11b.py` from the extracted source root with NumPy and SciPy. The independent reference computes stencils via local polynomial solves, 120 grid fixtures across the 24 registered models, four analytic smooth-curve scenarios, threshold-duration edge cases and phase partitions. All 107 checks passed. The CSV evidence is under `inst/metadata/validation_11B/`. It is not execution of the R implementation. The four smooth scenarios show reduced derivative error after bisection, but this is not a guarantee for arbitrary grids, singular derivatives or finite-precision saturation.

## Windows 11 native validation (pending)

1. Install R >= 4.2 and matching Rtools where needed. In PowerShell verify the source snapshot with `Get-FileHash -Algorithm SHA256 nlrFlow_0.11.0.9002_11B_source_snapshot.tar.gz` against the accompanying SHA256SUMS file. Extract `tar -xzf nlrFlow_0.11.0.9002_11B_source_snapshot.tar.gz`.
2. From the directory containing the extracted nlrFlow folder, run in R:

```r
install.packages(c("digest", "magrittr", "testthat", "pkgload"))
pkgload::load_all("nlrFlow")
testthat::test_file("nlrFlow/tests/testthat/test-curve-features-11b.R")
```

If source-loaded `system.file()` does not locate installed metadata, install the source with `install.packages("nlrFlow", repos=NULL, type="source")`, restart R, load `library(nlrFlow)`, and rerun the test file. Inspect all failures, skips and warnings; do not treat a skipped test as acceptance. Check the three examples in `?nl_curve_features`, all 120 fixture rows, the exact growth singularity case, transition masks, and signed area/threshold semantics. The test file has five test blocks. The previous `nl_derive()` interface should be regression-tested with the existing tests (particularly `test-derived-estimands-04d.R` and `test-model-math-01f2.R`).
3. For the cumulative suite use `testthat::test_local("nlrFlow")` with relevant optional dependencies. Retain logs and `sessionInfo()`. Follow `VALIDATION_10G.md` for native SciML verification and all earlier phase-specific gates.
4. Run `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.11.0.9002.tar.gz` in a configured shell, with required vignette dependencies. Render the updated vignettes. The delivered archive is a source snapshot, not an R CMD build artifact.

Next: 11C, scientific contrasts between treatments, genotypes and environments. The 38 historical gates remain open.
