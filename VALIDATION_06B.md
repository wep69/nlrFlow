# 06B validation (Windows 11)
Native R and Julia NOT RUN. Extract source into a clean directory. Install R and corresponding Rtools, configure isolated library and use PowerShell:

```powershell
Rscript -e "install.packages(c('remotes','testthat'))"
Rscript -e "remotes::install_deps('.',dependencies=TRUE)"
R CMD INSTALL .
Rscript -e "library(nlrFlow); stopifnot(as.character(packageVersion('nlrFlow'))=='0.6.0.9002'); testthat::test_file('tests/testthat/test-hierarchical-bootstrap-06b.R',stop_on_failure=TRUE)"
Rscript -e "library(nlrFlow); testthat::test_dir('tests/testthat',stop_on_failure=TRUE)"
Rscript tools/validate_release.R
python tools/validate_01g.py
python tools/validate_06b.py
python tools/reference_hierarchical_06b.py ../reference_06B
```

Run manifest before generating files in source tree. Keep sessionInfo(), logs, all failures and skips; do not certify on install alone. Verify unequal sizes, source rows, weights, nested occurrence keys, DBC/DIC gates and interval consumers. Test split-plot/repeated/multisite and factorial additionally before scientific use. Run paired repeatability tests across identical RNG contexts, compare plans rather than timestamps. Historical 06A validator must be run on the 06A source, not the v4 contract. Full nonlinear coverage and multilevel random-effect models remain pending. Do not treat the known-Km reference as validation of fitted Km.
