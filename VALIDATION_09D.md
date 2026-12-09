# nlrFlow 0.9.0.9004 — 09D: validation on Windows 11

Status: source development; Native R NOT RUN. Python reference calculations are independent, not execution of package routines. All 38 historical items remain open.

## Changes and scope

- `nl_identify`: preserves existing arguments, adds `tol` and optional known `sigma`. `information$matrix` is weighted J'J or J'J/sigma^2, conditional independent Gaussian mean information when weights are relative precisions. This is neither a covariance estimate nor an observed Hessian. `step_check` compares two derivative steps (analytic derivatives may be identical). `information$weakest_scaled_direction` is in column-normalized coordinates; its sign is arbitrary and ties need not yield a unique vector. Numerical rank depends on tolerance and supplied design. Existing profile grid is retained; local nuisance optima and finite grids cannot establish global identifiability.
- `nl_structural_identify`: adds a two-step stability diagnostic. No formal symbolic structural proof.
- `nl_sensitivity`: optional `B` paired bootstrap for Morris trajectories or Sobol pick-freeze rows; MCSE is conditional computational uncertainty, not fitted parameter uncertainty. Requires deterministic model summaries; no correlated inputs, stochastic simulators or automatic parameter fixing. Local half-step comparison is numerical, not stochastic uncertainty. Finite-sample Sobol estimates are not clipped. Failed resamples are counted; few valid draws are insufficient.
- `nl_design`: rank uses unregularized sensitivity rows, not the squared Gram matrix; existing greedy ridge scoring remains. Not a global optimization proof.

## Windows 11 execution

Install R >= 4.2 and the matching Rtools if compilation is necessary. Extract the archive into a clean directory, e.g. C:/nlrFlow09D, retaining the nlrFlow directory. In PowerShell, change to the directory containing nlrFlow:

```powershell
Rscript -e 'install.packages(c("testthat","pkgload","digest","magrittr","minpack.lm","knitr","rmarkdown","roxygen2"), repos="https://cloud.r-project.org")'
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_file("nlrFlow/tests/testthat/test-identifiability-09d.R")'
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_dir("nlrFlow/tests/testthat", stop_on_failure=TRUE)'
R CMD build nlrFlow --no-build-vignettes
R CMD check nlrFlow_0.9.0.9004.tar.gz --no-manual --ignore-vignettes
```

If executables are not on PATH, use the full path to the R installation. Install optional backends according to DESCRIPTION and OFFLINE_INSTALL.md. A check with unavailable Suggests is preliminary only; do not suppress required checks when certifying the release. Rebuild with vignettes and run full `R CMD check --as-cran` after resolving dependencies and documenting platform-specific skips. Preserve logs, package versions and sessionInfo(). Do not treat source snapshot as an R CMD build output. Review the manually synchronized Rd files against regenerated documentation in a separate checkout (the inherited generator has known limitations).

## Independent reference replay

With Python 3, NumPy and SciPy available, execute `python tools/reference_identifiability_09d.py` from source. It writes the checks, geometry and Sobol tables to inst/metadata/validation_09D. The 40 assertions passed in the development environment. For native comparison run `Rscript tools/benchmark_identifiability_09d.R` from the source root; it prints results and session info. Stochastic results differ across RNGs; use declared tolerances and report the MCSE. The Python tests include exact weighted information, analytic gradients, additive/interaction/inactive Sobol cases, unit-range Morris, cubic central differences, small D design exhaustive reference, and profile RSS nuisance optimization. No R result is reported yet.

## Acceptance gates

1. All six new native test blocks and previous regression tests pass, including weighted and unweighted NLS. Test `nl_identify` on real fits, with and without `sigma`, and compare information to the explicitly constructed weighted cross-product. Inspect full null directions in aliased cases and parameter units.
2. Independently compare numerical profile grids with the analytic nuisance-amplitude elimination case. Report any incomplete profiles, lower objective than the reference fit, boundary and nonconvergence flags.
3. Check MCSE reproducibility, valid counts and index bias as sample size increases; test inactive and interacting inputs. Monte Carlo bootstrap does not correct estimator bias.
4. Confirm a single-point design is singular and compare small greedy designs to exhaustive candidates. Full-rank diagnostics are conditional on nominal parameters.
5. Render the two updated vignettes; run full package checks and record all unresolved findings. The 38 historical backlog items are not closed by this phase.
