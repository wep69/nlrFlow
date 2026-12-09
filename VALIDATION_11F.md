# nlrFlow 0.11.0.9006 | Phase 11F

## Scope and acceptance status

Source update of the Phase 11 interpretation-to-report workflow. Base: 0.11.0.9005 (11E). This phase is not a statistical estimator or a new numerical benchmark. It adds five explicit list classes and reporting adapters. The underlying estimators and their fields are preserved. Native R, optional export dependencies, Julia and R CMD check were NOT RUN in the authoring environment. The 38 inherited acceptance gates remain open.

| Producer | Default native table | Other selectable tables |
|---|---|---|
| nl_interpret_parameters | canonical | alternative, locations |
| nl_curve_features | audit | landmarks, curve, refined_curve, refined_at_grid, difference |
| nl_curve_contrast | contrasts | wald (analysis scale) |
| nl_practical_effect | summary | none |
| nl_sciml_interpret | metrics | contributions, seed_comparisons, sampled |

Use `nl_table(result, section="...")` or `type="native"`. The section argument must be named (after `...`). Unknown or unavailable sections error; no absent values are replaced with zero. Existing fit and advanced-object reporting paths remain in place. Previously saved unclassed interpretation lists must be recomputed from their original inputs to obtain the explicit classes; do not relabel unknown lists. The new classes inherit from list. Custom code testing exact `class()` or `identical()` on complete old objects should be reviewed.

`nl_report()` for typed interpretation results separates user-provided context, stored evidence tables, settings/diagnostics and limitations. Context is a named character vector, not verified evidence. Large sampled grids are omitted and can be exported separately. Reports are summaries; retain the original R object for covariance, full numerical precision and fitting provenance. Session information refers to the reporting session. No automatic clinical, biological, causal, equivalence, calibration or scientific acceptance claims are inferred beyond stored results. Existing exports through gt/writexl retain their dependency requirements.

## Windows 11 native validation

1. Install R and matching Rtools from CRAN, if needed. Open PowerShell in the directory containing the snapshot and hash file.

```powershell
Get-FileHash .\nlrFlow_0.11.0.9006_11F_source_snapshot.tar.gz -Algorithm SHA256
# Compare against the distributed SHA256SUMS file before extraction.
tar -xzf .\nlrFlow_0.11.0.9006_11F_source_snapshot.tar.gz
cd nlrFlow
```

2. In an R session with the working directory at the extracted package root, install missing dependencies and load the source package for testing. Do not silently skip failed prerequisites. Check the previous validation guides for optional backends.

```r
install.packages(c("pkgload", "testthat")) # if missing
# Install declared Imports and required Suggests for the chosen tests.
pkgload::load_all(".")
testthat::test_file("tests/testthat/test-interpret-report-11f.R", reporter="summary")
for (f in list.files("tests/testthat", pattern="11[a-e]\\.R$", full.names=TRUE)) {
  testthat::test_file(f, reporter="summary")
}
```

3. Inspect a real output and its CSV export; check numeric columns, scales and limitations against the original object.

```r
z <- nl_curve_features("logistic", c(Asym=20,xmid=12,scal=3),
                       seq(0,30,length.out=101), 10, "day", "g")
stopifnot(identical(nl_table(z), z$audit))
stopifnot(identical(nl_table(z, section="refined_curve"), z$refined_curve))
nl_report(z, "curve-report.md", context=c(domain="Agronomy", response="Dry mass"))
nl_table(z, section="refined_curve", render="csv", file="curve.csv")
readLines("curve-report.md")
```

4. Run the complete test suite and package checks. Use R CMD build and R CMD check in the parent folder. To avoid including example report outputs, delete curve-report.md and curve.csv (if generated) before building. Optional backends and vignette dependencies must be installed for full acceptance. If any required test skips or fails, record it rather than declaring validation complete.

```powershell
# From the parent directory; R and Rscript must be on PATH.
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_dir("nlrFlow/tests/testthat", reporter="summary")'
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.11.0.9006.tar.gz
```

5. Record R version, package versions, platform, logs, skips, warnings and errors. Validate selected gt/CSV/XLSX exports with the matching dependencies; check the generated documentation and vignettes. Full native validation remains pending. Use the earlier 10G guide for Julia and the earlier 11A–11E guides for mathematical references. Do not infer that passing static checks validates these runtime results.

## Authoring evidence

Static checks are recorded in `inst/metadata/validation_11F/11F_static_audit.txt`; the five test blocks are prepared, not executed. The two updated Rd usage signatures were synchronized manually because roxygen2 was unavailable. Source example and generated-Rd coverage scripts and the roxygen argument audit were run. No numerical verification was added or claimed because the reporting layer does not modify estimators. 
