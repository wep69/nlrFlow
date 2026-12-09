# Validation 06C (Windows 11)
Development snapshot 0.6.0.9003. R/Julia NOT RUN here. Extract to a clean path, use a separate R library and install matching Rtools. In PowerShell, from source directory:

```powershell
Rscript -e "install.packages(c('remotes','testthat'))"
Rscript -e "remotes::install_deps('.',dependencies=TRUE)"
R CMD INSTALL .
Rscript -e "library(nlrFlow); stopifnot(as.character(packageVersion('nlrFlow'))=='0.6.0.9003'); testthat::test_file('tests/testthat/test-dependent-bootstrap-06c.R',stop_on_failure=TRUE)"
Rscript -e "library(nlrFlow); testthat::test_dir('tests/testthat',stop_on_failure=TRUE)"
Rscript tools/validate_release.R
python tools/validate_01g.py
python tools/validate_06c.py
python tools/reference_dependent_06c.py ../reference_06C
```
Verify manifest before writing any new files in source. Retain sessionInfo(), test logs, failures and skips. Historical 06B validator applies to 06B source, not v5. Verify old v4 objects are rejected. Run native full nonlinear coverage, sensitivity to L, and calibration of percentile intervals before scientific use. Explicit dependence confirmation is not a statistical test. Do not use block resampling with irregular times, multiple trajectories or nonstationary errors. No null-imposed/studentized wild cluster hypothesis tests. The reference uses known Km and does not validate fitted Km.
