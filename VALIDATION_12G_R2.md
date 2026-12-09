# nlrFlow 0.12.0.9011: 12G-R2 validation on Windows 11

## Status and scope

This is a source snapshot, not an R-built or native-validated release. The eleven vignettes v20 and v31–v40 are further expanded, but the editorial length guide (4000–4800 approximate prose words each) is still open. No estimators, API, Julia code, test implementation or datasets were changed. All new numerical scenarios are hypothetical teaching references. Generic UDE execution and inverse Richards PINN remain specification-only, as previously documented. No figures were generated. All native checks remain NOT RUN.

## 1. Integrity and setup

Download the source archive and SHA256SUMS file. In PowerShell:

```powershell
Get-FileHash -Algorithm SHA256 .\nlrFlow_0.12.0.9011_12G_R2_source_snapshot.tar.gz
tar -xzf .\nlrFlow_0.12.0.9011_12G_R2_source_snapshot.tar.gz
Set-Location nlrFlow
```

Compare the digest before extraction; check `Version: 0.12.0.9011` in `DESCRIPTION`. Follow `VALIDATION_10G.md`, `VALIDATION_11G.md` and `VALIDATION_12G.md` for the native setup, optional dependency versions and bridge tests. Use a clean library, compatible Rtools when necessary, and a dedicated Julia environment. Do not assume a specific backend is installed.

## 2. Independent mathematical references

With Python, NumPy and SciPy installed:

```powershell
python tools/reference_vignettes_12g_r2.py "$env:TEMP\nlrFlow12G-R2-reference"
python tools/reference_vignettes_12g.py "$env:TEMP\nlrFlow12G-replay"
```

Expected: 128/128 new and 102/102 earlier independent comparisons. These scripts use analytic formulas, independent numerical integration, matrix calculations, quadrature and linear programming; they do not execute R or Julia. A prior 12G source snapshot may be used to replay the static audit:

```powershell
python tools/audit_vignettes_12g_r2.py C:\path\to\nlrFlow_0.12.0.9010_12G_source_snapshot.tar.gz "$env:TEMP\nlrFlow12G-R2-audit"
```

Replace the archive path with the actual downloaded file. Do not overwrite earlier archived evidence.

## 3. Native install and render

From the parent folder, after installing required R dependencies:

```powershell
R CMD INSTALL --no-multiarch nlrFlow
Set-Location nlrFlow
Rscript --vanilla tools/render_vignettes_12g_r2.R
```

The render script checks the installed version and launches each selected vignette in an independent R process. The output and logs are saved under `vignette-validation-12G-R2`. A specific basename can be passed to render only one vignette. Install rmarkdown, knitr and Pandoc as appropriate. A rendered vignette does not imply execution of disabled chunks: review and run the optional examples with their prerequisites separately in a controlled environment. Record actual errors, warning messages, backend versions and Julia Project/Manifest. Use `VALIDATION_10G.md` and `VALIDATION_11G.md` for the native scientific tests. Do not reinterpret dry runs as fits.

## 4. Additional scientific teaching gates

| Vignette | New references and limitations to check |
|---|---|
| v20 | Explicit/implicit stability, RK4 refinement, pulse handling, direct versus terminal adjoint gradient, profile; adjoint theory is not a native implementation claim. |
| v31 | State/time scaling, hidden-state conservation, state-weighted versus pooled error and long-horizon stability. |
| v32 | Nonidentifiable decomposition, ablation reintegration, local rank and independent process assays. |
| v33 | Retention inversion, downward-positive flux convention, finite-volume balance and boundary residual; the stipulated flux example is not a Richards solver. |
| v34 | Carbon conversion, physiological induction, sensor lag and interchangeable time constants. |
| v35 | Layer stocks, residual budget equivalence, cancellation and covariance of uncertainty. |
| v36 | Symbolic domain, restoring physical units and dynamic reintegration. |
| v37 | Matched prediction completeness, seed dispersion and unit-specific evidence thresholds. |
| v38 | Determinant, target variance, local information and correlated observation designs. |
| v39 | Exposure budget and path-constrained linear reference; these are not additional native control features. |
| v40 | Matched evidence gates, discriminating experiment and paired independent-unit gains. |

After native validation, document the final results and investigate discrepancies rather than modifying reference tolerances merely to pass. Render all revised documents, inspect their equations and code output, and run `R CMD build` and `R CMD check` according to the local release guide. The editorial length gap and earlier scientific acceptance gates remain open.
