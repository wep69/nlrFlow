# Windows 11 validation, nlrFlow 0.4.0.9001

Runtime NOT RUN in the development environment. Validate in a fresh R library using a compatible R >=4.2 and Rtools for packages requiring compilation. Extract the source snapshot (not an R CMD build artifact) to a short local path, e.g. C:/nlrflow/04A/nlrFlow. Verify the external SHA-256 with PowerShell Get-FileHash -Algorithm SHA256 and compare with the supplied sums. From the extracted directory, verify `python -B tools/validate_01g.py` before scripts which may regenerate metadata. With NumPy installed, run `python -B tools/validate_04a.py` (optional positional argument: prior 03E TAR.GZ, followed by an external CSV output path). These are static and arithmetic references only.

In a clean R session, install the required Imports and testthat (>=3.0.0). From a terminal, `R CMD INSTALL --library=C:/nlrflow/lib04A C:/nlrflow/04A/nlrFlow` (create that library first). Start a new R session and run:

```r
.libPaths(c("C:/nlrflow/lib04A", .libPaths()))
library(nlrFlow)
stopifnot(as.character(packageVersion("nlrFlow")) == "0.4.0.9001")
stopifnot(nrow(nl_models()) == 24L)
str(nl_model_info("richards")$model_contract)
nl_model_info("van_genuchten")$parameter_table
nl_model_info("nonrectangular_hyperbola")$model_contract
res <- testthat::test_file("C:/nlrflow/04A/nlrFlow/tests/testthat/test-model-contract-04a.R", stop_on_failure=TRUE)
print(res)
```

Run all tests using the installed package and the full test directory with testthat::test_dir(..., stop_on_failure=TRUE), capturing skipped optional backends explicitly. Use the existing tools/validate_release.R core/full pipeline for build/check; consult its argument contract and VALIDATION_03E.md. Preserve complete logs, sessionInfo(), versions and system configuration. No static pass waives R CMD check warnings, errors, skipped required tests or failures. Check that the existing 0.4.0 object and migration behavior still works; no object schema changes were made. Julia is not needed for the nine 04A tests but remains required for full SciML validation.
