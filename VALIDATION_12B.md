# nlrFlow 12B: Windows 11 manual validation

Version 0.12.0.9002. Baseline 0.12.0.9001 (12A). Documentation-only source snapshot, not R CMD build output. Native R, Julia and example execution NOT RUN.

## Static audit performed

`python tools/audit_manuals_12b.py` checks all Rd topics using a lexical balanced-delimiter scanner. It compares argument order and literal defaults (equivalent decimal formatting normalized), not runtime evaluation of defaults. It checks aliases, argument coverage, return sections and explicit local links. It does not parse the full R or Rd grammar, validate semantic descriptions, or resolve imported package help. Review the CSVs in `inst/metadata/editorial_12B/`. All original executable R lines (after removing roxygen comment lines), NAMESPACE, test files, examples, data and Julia source are preserved. The earlier 38 findings remain open.

## Local validation

1. In PowerShell verify the TAR.GZ hash using `Get-FileHash .\nlrFlow_0.12.0.9002_12B_source_snapshot.tar.gz -Algorithm SHA256` and compare with SHA256SUMS. Extract with `tar -xzf .\nlrFlow_0.12.0.9002_12B_source_snapshot.tar.gz` and `Set-Location nlrFlow`. Use an isolated R library.
2. Run `python tools/audit_manuals_12b.py`, `python tools/check_roxygen_params.py`, `python tools/check_example_coverage.py`, and `python tools/check_generated_rd_examples.py`. The last two count example calls, not scientific diversity.
3. With R >= 4.2, run `Rscript tools/validate_manuals_12b.R` from the package root. Review the generated CSV and all warnings. Run `R CMD INSTALL .` and inspect `help("nlrfit-methods", package="nlrFlow")`, `help("nlr_ode-methods", package="nlrFlow")`, `help("nlrFlow-datasets", package="nlrFlow")` and `help("nl_curve_test", package="nlrFlow")`.
4. In a disposable extracted copy, install roxygen2 compatible with the declared configuration, record its version, then run `Rscript -e "roxygen2::roxygenise('.', roclets=c('rd','namespace'))"`. Compare generated Rd and NAMESPACE with the snapshot, including manually maintained help, S3 aliases, examples, details, defaults and links. Do not overwrite the working tree blindly: the historical materializer is not a complete Rd generator. Reconcile any differences and rerun native checks.
5. Run `Rscript -e "testthat::test_local('.')"`, and with supported optional dependencies and Pandoc configured run `R CMD build .` then `R CMD check --as-cran nlrFlow_0.12.0.9002.tar.gz` from the directory containing the built package. Retain the full check logs, especially documentation mismatch, missing documentation, Rd cross-references and examples. Optional backend execution and scientific acceptance require separate evidence.
6. Subphase 12C will audit at least 279 genuinely contrastive examples, classify skipped examples and prepare fresh-session execution. The current stage neither verifies that diversity nor claims example success. Existing bibliography keys and references are unchanged; external metadata verification remains pending.
