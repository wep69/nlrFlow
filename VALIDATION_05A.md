# 05A local validation (Windows 11)

This is a development source snapshot, not a CRAN-certified release. R and Julia were not available in the authoring environment. No R tests have been executed. Use a fresh R library with R >= 4.2 and compatible Rtools if required by dependencies. Do not overwrite a working library. Extract the TAR.GZ and run from the directory containing DESCRIPTION. From PowerShell, with the R bin directory in PATH:

```powershell
Rscript -e "dir.create('C:/nlrflow/lib05A',recursive=TRUE,showWarnings=FALSE); .libPaths(c('C:/nlrflow/lib05A',.libPaths())); install.packages(c('digest','magrittr','testthat','minpack.lm','nls.multstart','quantreg'),lib='C:/nlrflow/lib05A',repos='https://cloud.r-project.org')"
R CMD INSTALL --library=C:/nlrflow/lib05A .
Rscript -e ".libPaths(c('C:/nlrflow/lib05A',.libPaths())); library(nlrFlow); testthat::test_file('tests/testthat/test-covariance-contract-05a.R',stop_on_failure=TRUE); sessionInfo()"
Rscript -e ".libPaths(c('C:/nlrflow/lib05A',.libPaths())); library(nlrFlow); testthat::test_dir('tests/testthat',stop_on_failure=TRUE); sessionInfo()"
```

Optional backends should be installed for their corresponding tests. Missing optional dependencies are not a pass. Follow `VALIDATION_04E.md` for the 103 planned comparative benchmarks; follow `tools/validate_release.R` for the complete release gate. Run both core and full dependency modes according to its documented CLI, preserve logs, and treat failures or warnings as unresolved until investigated. On the extracted untouched source tree, `python -B tools/validate_01g.py` verifies the source manifest. `python -B tools/validate_05a.py` verifies static contracts, and `python -B tools/reference_covariance_05a.py C:/nlrflow/reference05A` reproduces the independent references (NumPy, SciPy and Statsmodels installed). Python success does not validate R.

Acceptance: native covariance agrees on complete and omitted rows and weighted fits; HC/CR matrices agree with independent formulas; all failures (rank, boundary, leverage, invalid groups, unknown sample and unsupported engine) remain explicit; exact native backend version and sessionInfo are retained. For clusters, independently justify the grouping and review few-cluster behavior. Coverage and interval width are deferred to 05E. CR methods currently reject declared designs, not a substitute for design-specific inference. Preserve all failures and skip reasons. Do not change tolerances after seeing failures without documented justification.
