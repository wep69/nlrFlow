# Integrated development validation: nlrFlow 0.3.0.9008 (01F.8)

This is a source snapshot, not an R-built release. All R/Julia/PySR execution, installation, examples, vignette rendering and R CMD check remain NOT RUN here. The previous 0.3.0.9000 validation record is historical only. The core profile is not a release certificate. The full profile still requires separate scientific/backend evidence. Treat all skipped tests as unvalidated capabilities.

## Windows 11: clean workspace

Extract the source to a new writable directory with the `nlrFlow` package root. Install R (>=4.2), matching Rtools and, for the full profile, Pandoc and a working TeX installation. In R, install core dependencies (`magrittr`, `digest`, `minpack.lm`, `testthat`), and separately install the optional engines required for the analyses you intend to validate. Use an isolated R library. Record package versions. Do not regenerate Rd before checking the delivered source; do that in a separate copy and review the diff.

From PowerShell (replace paths with the local paths):

```powershell
Set-Location C:\nlrflow\01F8\nlrFlow
Rscript --version
python tools/validate_01f8.py C:\nlrflow\audit01F8
Rscript tools/validate_release.R . core C:\nlrflow\check-core-01F8
if ($LASTEXITCODE -ne 0) { throw 'Core validation failed or needs review' }
# After installing all Suggests and document-build tools:
Rscript tools/validate_release.R . full C:\nlrflow\check-full-01F8
if ($LASTEXITCODE -ne 0) { throw 'Full validation failed or needs review' }
```

The driver checks dependencies and parses R source/tests, then runs R CMD build and R CMD check. It records process return codes and requires `Status: OK` in the check log. The core profile deliberately skips vignette building/checking and the PDF manual; all optional engine skips must be inspected. The full profile requests all Suggests and default build/check documentation. No profile runs dedicated SciML benchmarks automatically. Warnings and notes must be resolved or explicitly reviewed; nonzero driver exit means the gate was not met. Output directories must not exist before invocation. Do not overwrite the supplied snapshot.

## Consolidated regression suite

The `tests/testthat` directory includes all prior seven 01F regression files and the original baseline tests. Inspect `nlrFlow.Rcheck/tests/` and the check log; a count of test_that blocks is not a count of passing assertions. To diagnose individual files, install devtools, then use `devtools::load_all('.')` and `testthat::test_file('tests/testthat/<file>.R')` from the source directory. See the 01F1–01F7 reports for method-specific requirements. Record skip reasons, failures, package versions and seeds. Verify that all enabled examples and the planned optional backend workflows actually execute; commented or disabled examples do not count.

## Scientific gates not established by R CMD check

- Verify numerical accuracy, sampling coverage, independent-unit bootstrap and conformal calibration using the frozen reference scenarios and independent simulations. Extend the tests to the actual experimental design.
- Validate Bayesian LOO observation identity and diagnostic completeness before comparing posterior models (currently only equal sample sizes checked).
- Validate Julia/SciML and PySR using VALIDATION_01F7.md; inverse PINN and generic UDE execution remain blocked. Preserve exact environments and run artifacts. No claims of model recovery, physical validity or deterministic portability without independent evidence.
- Regenerate all teaching simulations and render all vignettes; audit three contrasting executable examples per export. References require external verification in phase 02.
- Do not infer structural identifiability from the local Jacobian screen or nominal coverage from a finite number of accepted draws.

## Acceptance records

Keep the original snapshot SHA-256, `steps.tsv`, `environment.txt`, build/check logs, test logs, dependency versions, source changes, and backend-specific manifests. A successful check of a changed source tree must be assigned to that exact tree, not the input archive. See the integrated traceability matrices supplied with the 01F.8 documentation. The next phase 01G may freeze the source as a development reference, but certification requires the runtime/scientific gates above.
