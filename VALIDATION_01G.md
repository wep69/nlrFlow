# Validation protocol | 0.3.1 (01G)

Status: NOT RUN in R/Julia/PySR. Verify the archive hash against the distributed SHA256SUMS.txt. Extract to a clean directory and preserve the exact source. Python 3 with NumPy/SciPy is required for the accumulated static/reference scripts.

```powershell
Set-Location C:\nlrflow\01G\nlrFlow
python tools/validate_01g.py
if ($LASTEXITCODE -ne 0) { throw 'Frozen source integrity failed' }
Rscript --version
Rscript tools/validate_release.R . core C:\nlrflow\check-core-01G
if ($LASTEXITCODE -ne 0) { throw 'Core gate not met' }
Rscript tools/validate_release.R . full C:\nlrflow\check-full-01G
if ($LASTEXITCODE -ne 0) { throw 'Full gate not met' }
```

Install R >=4.2, matching Rtools, Python and dependencies from DESCRIPTION (core: magrittr, digest, testthat, minpack.lm; full: all Suggests plus Pandoc and TeX). Use an isolated R library and new output directories. The core driver deliberately omits vignettes and PDF manual. Full build/check is necessary but not sufficient: review all skipped tests; record installed package versions, exact source hash, logs and seeds. Run separate backend checks from the 01F.7 validation instructions, preserve Julia Project/Manifest and Python environment. Inverse PINN and generic UDE remain blocked. Validate actual scientific estimands, numerical anchors, coverage, and design-aware resampling against the 74-block acceptance matrix. Review the 48 findings and 267 example plan; no skipped or dry-run example counts as a scientific execution. Do not rerun document generation on the frozen tree; use a copy for changes and create a new version.
