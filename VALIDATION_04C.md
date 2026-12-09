# Local validation, nlrFlow 0.4.0.9003 (04C)

R and Julia runtime NOT RUN in the development container. Use trusted local Windows 11 files. Install R (>=4.2), Rtools matching the R version if building dependencies, and optional dependencies for full validation. Extract the snapshot to a fresh directory; keep earlier versions in separate libraries. In PowerShell, with Rscript on PATH:

```powershell
cd C:\nlrflow\nlrFlow
python -B tools/validate_04c.py C:\nlrflow\04C-reference
python -B tools/validate_01g.py
Rscript -e "install.packages(c('digest','magrittr','testthat','minpack.lm'))"
R.exe CMD INSTALL .
Rscript -e "library(nlrFlow); testthat::test_file('tests/testthat/test-start-search-04c.R',stop_on_failure=TRUE,stop_on_warning=TRUE)"
Rscript -e "library(nlrFlow); testthat::test_dir('tests/testthat',stop_on_failure=TRUE,stop_on_warning=TRUE)"
Rscript tools/validate_release.R
```

Use the release driver's documented profile options in its source and the earlier validation instructions; run its full profile only with all optional backends available. The snapshot is not an R-built source package. Use a separate working directory for R CMD build/check so generated artifacts do not invalidate the frozen manifest. Verify the TAR.GZ checksum before extracting. Python reference checks require NumPy and SciPy. Do not confuse their success with execution of R code. Record R version, platform, installed package versions, test failures/warnings, seeds, test logs and the source hash. Compare exact and noisy curves, unequal weights, shifted starts, rank deficiency, open bounds and failed proposals. Confirm reproducible candidate generation and RNG restoration. If a search reports only a feasible proposal, inspect the attempts; do not claim convergence. For a final native fit, pass the required weights and bounds explicitly. Benchmark data leakage by repeating any optional initialization search inside each training fold, not on the entire dataset.
