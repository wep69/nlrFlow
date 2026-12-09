# nlrFlow 0.12.0.9012: 12G-R3 validation on Windows 11

## Scope and status

This archive is a development source snapshot, not a native-validated or R-built release. Eleven English mechanistic and SciML vignettes (v20 and v31–v40) now meet the approximate 4,000–4,800-word editorial guide. The lexical metric excludes fenced code and table lines but includes headings, mathematical tokens and link text. The capstones contain hypothetical teaching cases; no fitted output or experimental observations are claimed. No estimators, API, Julia code, existing tests, manuals or datasets changed. Generic UDE and inverse Richards PINN execution remain specification-only. Native R, Julia, rendering and R CMD check are NOT RUN.

## 1. Verify and extract

In PowerShell, in the download directory:

```powershell
Get-FileHash -Algorithm SHA256 .\nlrFlow_0.12.0.9012_12G_R3_source_snapshot.tar.gz
tar -xzf .\nlrFlow_0.12.0.9012_12G_R3_source_snapshot.tar.gz
Set-Location nlrFlow
Get-Content DESCRIPTION | Select-String '^Version:'
```

Compare the SHA-256 digest to the supplied checksum file before extraction. The version must be 0.12.0.9012. Review `VALIDATION_10G.md`, `VALIDATION_11G.md`, `VALIDATION_12G.md` and `VALIDATION_12G_R2.md` for dependency and backend setup. Use an isolated R library and Julia project. Keep the previous snapshots and validation evidence unchanged.

## 2. Reproduce the independent references

Install Python, NumPy and SciPy in a suitable isolated environment if they are not available. From the extracted root:

```powershell
python tools/reference_vignettes_12g_r3.py "$env:TEMP\nlrFlow12G-R3-reference"
python tools/reference_vignettes_12g_r2.py "$env:TEMP\nlrFlow12G-R2-replay"
python tools/reference_vignettes_12g.py "$env:TEMP\nlrFlow12G-replay"
```

Expected: 246, 128 and 102 passing independent comparisons, respectively. They test analytic identities, alternative numerical integration, matrix and finite design calculations and teaching decision references, not execution of the package. Several comparisons belong to the same scenario; the count is not the number of independent statistical experiments.

If the 12G-R2 archive is available, rerun the static audit against it (replace the archive path):

```powershell
python tools/audit_vignettes_12g_r3.py C:\path\to\nlrFlow_0.12.0.9011_12G_R2_source_snapshot.tar.gz "$env:TEMP\nlrFlow12G-R3-audit"
```

Expected: 87 static checks and 11 tutorials within the lexical length guide. The audit checks preserved content, chunk fences and labels, interface and source preservation, version metadata and existing independent reference results. It does not parse or evaluate R syntax or certify scientific correctness.

## 3. Native installation and vignette rendering

Install the required dependencies declared in DESCRIPTION, Rtools if required by compiled dependencies, and rmarkdown, knitr and Pandoc. From the parent directory of the package, using the intended R installation and library:

```powershell
R CMD INSTALL --no-multiarch nlrFlow
Set-Location nlrFlow
Rscript --vanilla tools/render_vignettes_12g_r3.R
```

The driver checks the installed version and renders each of the eleven vignettes in a fresh R subprocess. Logs, HTML, status and session information go to `vignette-validation-12G-R3/`. A vignette basename can be supplied as an argument for an individual render. The new capstone chunks use base R (including standard stats functions); existing `eval=FALSE` chunks remain disabled. A successful render does not execute those disabled examples. Separately run supported optional Julia-backed and nlmixr2 examples, following the prior native-validation instructions and recording actual backend versions, warnings, failures and Project/Manifest files. Do not try to execute specification-only features as fitted examples.

## 4. Capstone acceptance checklist

| Vignette | Inspect these additional teaching references and outputs |
|---|---|
| v20 | Three-pool analytic release; equal-rate limit; closed sum; identifiability of combined removal. |
| v31 | Same-origin forcing path; observation versus tray aggregation; initial-state uncertainty. |
| v32 | Adaptation history; correction versus integrated trajectory; decomposition penalty and uncertainty. |
| v33 | Downward sign convention; unequal-layer storage; propagated budget uncertainty; localized residual. |
| v34 | Coupled relaxation; periodic fixed point; carbon conversion; target/time-constant ambiguity. |
| v35 | Concentration-to-stock conversion; budget equivalence; flux integration; measurement uncertainty. |
| v36 | Candidate domain; restored units; prospective separation and reintegration. |
| v37 | Availability; fallback and penalty scores; physical gates; paired gain denominator. |
| v38 | Exhaustive pair enumeration; log-coordinate information; target variance; feasible allocation. |
| v39 | Discrete storage balance; dry and wet objectives; feedback information set; overflow and dose. |
| v40 | Paired unit gain and one-sided bound; physical gate; discrimination per unit cost. |

Inspect rendered equations, chunk results, references, and planned figure briefs. Compare the native outputs with independent references when the method and assumptions match; investigate differences. Do not reduce tolerances just to obtain a passing run. All physical and economic examples are conditional hypothetical references, not actual treatment or irrigation recommendations.

## 5. Release validation

Run the prior native test suite and optional backend validation, then build and check from the parent directory:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.12.0.9012.tar.gz
```

Record the full logs and environment. If optional dependencies are unavailable, explicitly document that limitation rather than declaring full acceptance. A release decision also requires the earlier 38 historic scientific gates, pending bibliographic review, figure production and the later documentation consolidation phases. No native gate is closed by this editorial snapshot.
