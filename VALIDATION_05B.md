# Local validation of 0.5.0.9002 (Windows 11)

1. Extract `nlrFlow_0.5.0.9002_05B_source_snapshot.tar.gz` to a directory containing `nlrFlow`. Verify SHA-256 from the external checksum file. In PowerShell use `Get-FileHash <archive> -Algorithm SHA256`. Use an isolated R library and Rtools matching your R version.
2. In R, install declared dependencies (including testthat), then `devtools::load_all("C:/nlrflow/nlrFlow")`. Run `testthat::test_file("C:/nlrflow/nlrFlow/tests/testthat/test-contrast-contract-05b.R")` and the previous 05A test file. Run `devtools::test("C:/nlrflow/nlrFlow")`. Record all skips, warnings, and failures; do not interpret a skipped backend as success.
3. From package source, run `Rscript tools/validate_release.R` according to the existing release driver and `R CMD build`/`R CMD check` with required dependencies. Run local NIST benchmarks under the existing 04E protocol.
4. Independent Python checks: `python tools/reference_contrasts_05b.py <output-dir>` with NumPy, SciPy and Statsmodels. Verify reference CSVs and run `python tools/validate_05b.py <path-to-05A-tar.gz>`. Static checks are not R runtime checks.
5. Inspect DIC, DBC, factorial decisions, failure of unsupported designs, joint rank, multiplicity and same-fit covariance. Check all scientific assumptions separately. No release certification until native checks and later coverage simulations pass.
