# nlrFlow 0.12.0.9005 | 12D-R2

## Scope

Supplementary editorial expansion of v01-v07 from 0.12.0.9004, using the existing scientific workflow, model registry, data and the planned figure inventory. All seven sources now satisfy the approximate 4,000–4,800 prose-word guide using the previous lexical counting method (equations and headings may count as words; tables and fenced blocks excluded). English text, original setup chunks and prior examples retained. New laboratory examples that need numerical fitting are explicitly disabled in the ordinary build. Newly added deterministic examples use base R or the packaged teaching data; none was executed in R. All 40 planned illustrations remain unproduced.

The supplementary reading links were checked against the NIST and R documentation and article metadata; `reading_sources.csv` records the seven sources. This is not a comprehensive external audit of the existing package bibliography. No changes to the 28 existing BibTeX records. Existing bibliography and prior vignette inventory are historical records.

## Independent checks

From the package root:

```powershell
python tools/reference_vignettes_12d_r2.py
python tools/audit_vignettes_12d.py inst/metadata/editorial_12D_R2/replay_12D
```

The first script uses NumPy/SciPy to verify mathematical identities and descriptive quantities, with results stored in `inst/metadata/editorial_12D_R2/reference_checks.csv` and `reference_values.csv`. The second replays 42 earlier data, source and analytic checks without overwriting the historical 12D output. It also inventories the R chunks and approximate prose lengths. This does not parse or execute R. The mathematical calculations are not results of nlrFlow estimators; hypothetical values, frozen simulation summaries and source-transcribed okra summaries are labeled separately. New R examples and exercises must still be executed locally.

## Native rendering and validation on Windows 11

1. Extract the supplied snapshot to a fresh path such as `D:\nlrFlow\12D-R2\nlrFlow`. Compare `Get-FileHash -Algorithm SHA256 <archive>` with the separately supplied checksum. Open PowerShell in the extracted package directory.
2. Use a dedicated R library and verify `Rscript --version`. Ensure `magrittr`, `digest`, `minpack.lm`, `knitr`, `rmarkdown`, and other dependencies for selected examples are installed in that library. Optional examples require their documented backends. Ensure Pandoc is installed (`Rscript -e "stopifnot(rmarkdown::pandoc_available())"`).
3. Install the snapshot source and confirm the exact installed version:

```powershell
R CMD INSTALL --no-multiarch .
Rscript -e "stopifnot(as.character(packageVersion('nlrFlow'))=='0.12.0.9005')"
```

Use the full path to the R executable if it is not on PATH. Keep the same R library for the parent and child processes.

4. Render each revised vignette in an isolated child process and retain its log:

```powershell
Rscript --vanilla tools/render_vignettes_12d_r2.R
```

To render an individual file:

```powershell
Rscript --vanilla tools/render_vignettes_12d_r2.R v02-starting-values-convergence.Rmd
```

Inspect `vignette-validation-12D-R2/render_status.csv`, individual logs, HTML files, figures, equations, references, units, and `sessionInfo.txt`. A successful render is necessary but not sufficient for scientific acceptance. Optional disabled chunks must be run separately after preparing their prerequisite objects and dependencies; do not turn all `eval=FALSE` flags on indiscriminately. Preserve failed runs and convergence messages. Compare deterministic example values with the CSV reference, allowing for numerical precision; optional fitted simulations do not have prescribed numeric estimates.

5. Run the previous manual and example validation procedures, adapting any version-specific gate to this release after inspection, and perform the full package build/check when dependencies are available. Build and check from a clean parent directory to avoid packaging generated files. Review all ERROR, WARNING and NOTE messages; no check result is certified by this snapshot.

## Acceptance

Editorial length guide: reached (lexical estimate). No estimators or API signatures changed. Native installation, R examples, HTML/PDF rendering, visual accessibility review and R CMD check: NOT RUN. The prior scientific backlog and incomplete semantic review of examples remain open. The original data provenance limitations, especially unverified okra units and unit hierarchy, are unchanged. Next: 12E (advanced, specialized and Bayesian inference vignettes), development version proposed 0.12.0.9006.
