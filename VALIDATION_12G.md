# nlrFlow 0.12.0.9010: 12G validation on Windows 11

## Status

Eleven source vignettes revised (v20 and v31-v40). Independent Python checks passed; native R/Rscript/Julia execution and rendering NOT RUN. No scientific implementation was changed. The editorial guide of 4000–4800 approximate words per thematic vignette is not yet met; 12G-R2 must deepen the texts. No infographics were generated. All synthetic examples are teaching demonstrations. Do not infer scientific acceptance from this revision.

## 1. Verify and extract

Download the source archive and SHA256SUMS file. In PowerShell, use `Get-FileHash -Algorithm SHA256 .\nlrFlow_0.12.0.9010_12G_source_snapshot.tar.gz` and compare to the provided digest. Extract with `tar -xzf .\nlrFlow_0.12.0.9010_12G_source_snapshot.tar.gz`. Enter the extracted `nlrFlow` folder. Check the version in `DESCRIPTION`. Use a clean R library and the local setup detailed in `VALIDATION_10G.md` and `VALIDATION_11G.md`. Install the Rtools version matching your R installation if compilation is required. Install only trusted dependencies. Use a separate Julia environment and record the actual dependency versions.

## 2. Independent reference checks (Python)

From the package root, with Python, NumPy and SciPy installed:

```powershell
python tools/reference_vignettes_12g.py "$env:TEMP\nlrFlow12G-references"
python tools/replay_sciml_10g.py
```

Expected: 102/102 teaching reference comparisons and 263/263 earlier 10A–10F reference comparisons. These are not R/Julia executions. The static audit can be replayed with the prior 12F-R2 snapshot path as its first argument and a fresh output directory as the second argument.

## 3. Native install, rendering and optional examples

From the parent directory after installing required R dependencies:

```powershell
R CMD INSTALL --no-multiarch nlrFlow
Set-Location nlrFlow
Rscript --vanilla tools/render_vignettes_12g.R
```

The script verifies version 0.12.0.9010 and renders each of the eleven sources in a separate R process. It records `render_status.csv`, logs and `sessionInfo.txt` under `vignette-validation-12G`. Pass a specific vignette basename to render only that file. Install `rmarkdown`, `knitr`, Pandoc and appropriate plotting dependencies before rendering. A rendered page does not imply execution of `eval=FALSE` blocks. Review every disabled block individually and run it in a controlled native session with its prerequisite chunks, recording statuses and warnings. The population examples in v20 require nlmixr2. Confirm optional SciML setup and validate the bridge before training, following `VALIDATION_10G.md` and `SCIML_BACKEND.md`. Run the native benchmarks and tests specified there and in `VALIDATION_11G.md`; do not substitute the Python checks for these tests. Record Julia Project/Manifest files, Julia version, backend records, seeds, output artifacts and logs.

## 4. Scientific gates by vignette

- v20: known analytical trajectory, conservation, tolerance refinement, sensitivity and likelihood; native population example execution.
- v31/v32: same forecast origin, declared available forcing, independent trajectories, state-specific errors, mechanistic ablation and known-parameter sensitivity.
- v33: full grid, physical units, hydraulic bounds, reference trajectory, discrete balance and independent profile. Inverse estimation is dry-run only.
- v34: generic UDE is dry-run only; static growth templates are not validated physiological mechanisms.
- v35: convert concentration to areal stocks; assess independent fluxes. Do not infer missing biology from correction magnitude.
- v36: temporal derivative fidelity, candidate domain and dimensional checks, actual dynamic reintegration and independent biological validation; row-wise CV is exploratory.
- v37: preserve errors by state/partition, optimizer failure logs, alignment and seed comparison; seed variation is not statistical uncertainty.
- v38: information rank, spacing, common support, mean aggregation in Richards and feasibility.
- v39: input duration, bounds, objective reconstruction, feasible field intervention. Relative water is not irrigation depth.
- v40: independent tuning and final evaluation, candidate admissibility, mechanistic validation and new trial; model-based control is a conditional scenario.

## 5. Package checks and release decision

After successful rendering and native tests, build and check the source using `R CMD build` and `R CMD check --as-cran` from its parent directory. Resolve errors and document warnings and notes. A source snapshot is not a certified release. All previous open scientific acceptance items remain open. Keep complete logs and do not overwrite historical records. Before 12H, expand all eleven tutorials to the editorial guide and review the references and figures; then repeat rendering.
