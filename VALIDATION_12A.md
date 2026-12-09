# Validation 12A: editorial inventory

Version 0.12.0.9001. Baseline: nlrFlow_0.12.0_11G_source_snapshot.tar.gz. Source archive, not R CMD build output. R, Rscript and Julia are unavailable in this environment. No native code or vignette was executed. This documentation-only stage does not close scientific acceptance gates.

## Evidence produced

- `inst/metadata/editorial_12A/EDITORIAL_PLAN.md`: scope, teaching structure and acceptance requirements.
- `vignette_inventory.csv`, `function_inventory.csv`, `reference_inventory.csv`, `dataset_inventory.csv`, `inventory_summary.txt`: reproducible lexical inventory.
- `editorial_roadmap.csv`, `editorial_issues.csv`, `proposed_vignettes.csv`, `infographic_plan.csv`, `cheatsheet_plan.csv`: proposed work, not completed assets.
- `tools/inventory_12a.py`: inventory generator (Python standard library).

Baseline: 43 Rmd, 122 Rd, 100 exported interfaces, 93 scientific exports, 7 infrastructure exports, 74 blocks, 14 datasets, 28 synchronized reference keys. 93 scientific manuals have at least three lexical calls; this is not proof of three distinct examples. 137 `eval = FALSE` textual occurrences and 37 `\\dontrun` markers in public manuals need review. Eight vignettes have fewer than 100 prose words by a lexical heuristic. No built HTML/PDF, committed infographic assets, cheatsheet directory or pkgdown configuration in baseline. No bibliography metadata was reverified externally in this stage. All 14 dataset hashes and row counts match. The input archive checksum was verified before extraction.

## Windows 11: verify this stage

1. Download the snapshot and its SHA256SUMS file. In PowerShell, run `Get-FileHash .\nlrFlow_0.12.0.9001_12A_source_snapshot.tar.gz -Algorithm SHA256` and compare with the supplied digest. Use `tar -xzf .\nlrFlow_0.12.0.9001_12A_source_snapshot.tar.gz` and `Set-Location nlrFlow`.
2. With Python 3.9+ on PATH, run `python tools/inventory_12a.py audit-12A-local` and `python tools/check_roxygen_params.py`. Compare the output CSVs and summary against the frozen inventory. The first script is lexical only. If running `R CMD build`, remove the temporary audit directory first or keep it outside the source tree.
3. With R >= 4.2 and required packages installed, inspect `DESCRIPTION` and `NAMESPACE`. Install the local source with `R CMD INSTALL .` from a terminal with R on PATH. Run `Rscript -e "library(nlrFlow); print(packageVersion('nlrFlow')); print(citation('nlrFlow'))"` to verify the package and citation version. Use an isolated library; do not overwrite a production installation. Native testing remains pending: `Rscript -e "testthat::test_local('.')"` and, with optional dependencies and Pandoc configured, `R CMD build .` followed by `R CMD check --as-cran nlrFlow_0.12.0.9001.tar.gz` from the directory containing the built archive. Capture full logs, R session information and optional backend versions. Do not claim complete acceptance if optional backends or examples were skipped. Prior phase-specific validation instructions remain applicable.
4. For subsequent documentation work, execute examples individually in clean sessions, then render vignettes with knitr/rmarkdown. Review both languages and inspect actual HTML/PDF outputs; no rendered documents are supplied in 12A. Use the per-function and per-vignette CSVs as work queues. Keep original data/seed, expected results and failure logs. Julia/SciML, Stan, PySR and other optional backends require their respective local validation gates.

## Acceptance decision

12A is a static editorial planning stage. 12B is next: audit every public interface and Rd, including S3 methods and dataset help. Proposed counts (48 vignettes, 40 infographics, ten cheatsheets) are editorial decisions, subject to later review. No changes to R or Julia scientific source; no new runtime certification. Historical backlog preserved unchanged.
