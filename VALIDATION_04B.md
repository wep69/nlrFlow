# Windows 11 validation: nlrFlow 0.4.0.9002

R and Julia were not available at build time. The TAR.GZ is a source snapshot, not an R CMD build product. Verify the archive SHA-256 with PowerShell Get-FileHash, extract to C:/nlrflow/04B/nlrFlow, and in that folder run `python -B tools/validate_01g.py` before any script that may regenerate files. With Python NumPy and SciPy installed, run `python -B tools/validate_04b.py C:/nlrflow/04B_reference_checks.csv`. These are static and independent arithmetic checks only.

Create C:/nlrflow/lib04B; install Imports, testthat and minpack.lm into an appropriate R library (Rtools for compiled dependencies). Run `R CMD INSTALL --library=C:/nlrflow/lib04B C:/nlrflow/04B/nlrFlow` from a shell with R on PATH. In a fresh R session:

```r
.libPaths(c("C:/nlrflow/lib04B", .libPaths()))
library(nlrFlow)
stopifnot(as.character(packageVersion("nlrFlow")) == "0.4.0.9002")
stopifnot(nrow(nl_models()) == 24L)
str(nl_model_info("van_genuchten")$parameter_bounds)
str(nl_model_info("log_logistic4")$gradient_method)
testthat::test_file("C:/nlrflow/04B/nlrFlow/tests/testthat/test-model-numerics-04b.R", stop_on_failure=TRUE)
testthat::test_dir("C:/nlrflow/04B/nlrFlow/tests/testthat", stop_on_failure=TRUE)
sessionInfo()
```

Then run the fail-closed release script in a new output folder: `Rscript tools/validate_release.R . core C:/nlrflow/check04B-core` and, with all optional dependencies installed, `Rscript tools/validate_release.R . full C:/nlrflow/check04B-full`. Retain complete logs, skipped tests, R version and backend versions; investigate all failures. In addition, run registered fits on each nominal grid with noise, nls/nlsLM and user bounds, test unsupported domains, zero doses, theta=0/1, local gradient checks and existing saved objects. Compare native fitted values and derivative estimates to the external CSV references. Do not waive failures or treat a skipped test as approval. The full SciML environment and scientific benchmarks remain separate pending gates. Use the original 04A archive for its historical verifier.
