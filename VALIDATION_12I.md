# nlrFlow 0.12.0.9015: validation of the English integrative tutorial (12I)

## Scope and evidence

This is a source snapshot, not an archive produced by `R CMD build`. It expands the existing English V42; all 47 other Rmd files, scientific code, tests, data and historical evidence are unchanged. The English text contains 14 numbered chapters, 33 R chunks (11 explicitly disabled), 24 registry entries, 100 API index entries, 47 local companion-article destinations and 40 planned figure entries. Approximate explanatory word count: 9,964 excluding code, tables and the selected-reference section (the lexical count includes headings, link labels, inline math and inline code). No generated figures or rendered HTML/PDF are included.

Independent Python reference checks passed 64/64. These calculations concern stipulated teaching scenarios, not native R estimators or trained neural models. Native R/Julia, all optional backends, Pandoc rendering, visual review and R CMD check remain NOT RUN. Local links are matched to Rmd filenames, not rendered HTML destinations. The 38 historical scientific pendencies remain open. No full bibliography or example-semantic certification has been performed.

## 1. Windows 11: verify and unpack

In PowerShell, enter the directory containing the downloaded archive and SHA256SUMS file. Verify each listed file against its recorded digest using `Get-FileHash -Algorithm SHA256 <filename>`; compare the entire digest (case-insensitive). For the source:

```powershell
Get-FileHash -Algorithm SHA256 .\nlrFlow_0.12.0.9015_12I_source_snapshot.tar.gz
mkdir nlrFlow-12I
 tar -xzf .\nlrFlow_0.12.0.9015_12I_source_snapshot.tar.gz -C .\nlrFlow-12I
cd .\nlrFlow-12I\nlrFlow
```

Keep a clean extracted copy for the package build. Run the audits before changing source files. With Python, NumPy and SciPy installed, use `python tools/reference_vignettes_12i.py`; compare the resulting CSV with the frozen reference ledger. To audit the current snapshot against the previous one, execute `python tools/audit_vignettes_12i.py <path-to-12H-R2-source-snapshot>`; it regenerates the current static audit logs, not the historical files. Keep the previous archive as an independent baseline. These scripts do not run R.

## 2. Install and inspect the exact version

Use an R version meeting DESCRIPTION (R >= 4.2.0), a matching Rtools installation if required for compiled packages, and Pandoc (for example via RStudio). From R, verify `R.version.string`, install required Imports and the selected Suggests. Use the DESCRIPTION and backend manuals for the complete dependency list. For this tutorial install knitr and rmarkdown in addition to the required imports. `minpack.lm`, `deSolve`, `quantreg`, `robustbase`, `brms`, a functioning Stan backend and Julia are optional for the disabled labs; they need separate setup. Do not install Julia automatically during rendering. Build and install from a clean extracted source, for example from PowerShell in the parent directory:

```powershell
R CMD INSTALL nlrFlow
```

In R, confirm `as.character(packageVersion("nlrFlow"))` equals `0.12.0.9015`; check library paths and the selected installation. Save `sessionInfo()`. If PATH does not contain R.exe and Rscript.exe, use their full installed paths (with PowerShell's call operator `&`).

## 3. Render the English tutorial and record evidence

From the extracted source root (not an arbitrary working directory), run:

```powershell
Rscript --vanilla tools/render_vignettes_12i.R *> render-12I.log
```

Inspect the exit code, `vignette-validation-12I/render_status.csv`, session info, and the HTML output. The script renders enabled chunks only. A successful render is not a test of disabled examples. Inspect all figures, formulas, tables, accessibility and code wrapping. Local companion links are expected to resolve only once all vignettes have been rendered in the same directory; full site/HTML/PDF validation is scheduled for 12M and 12N. Check that the English and Portuguese editions remain distinct. Report any failure verbatim with its chunk label; do not mark the chunk as successful by adding `error=TRUE` or disabling it silently.

## 4. Disabled labs and acceptance

The 11 disabled chunks have distinct scopes: aggregated okra fits, conditional prediction intervals, resistant/quantile engines, brms posterior inference, group validation, conformal calibration, ODE audit, SciML specifications, common-fit contrast handoff, file export and interactive wizard. For each, copy the relevant code plus its prerequisites into a fresh R session. Record backend versions, seed, warnings, errors, data origin and results. A successful dry run is specification validation only; the Julia training, inverse PINN, generic UDE and external validation gates remain separate. Do not execute the wizard in an unattended job. For the report export, use a writable temporary directory. The package tests and historical 11G/12C validation ledgers remain authoritative for their respective scopes.

For native acceptance, run the existing testthat tests, previous example ledger and R CMD build/check on a clean tree. For a local check without every optional dependency, clearly label the reduced scope; do not confuse it with full acceptance. Inspect the complete log and all NOTEs/WARNINGs/ERRORs. Retain runtime evidence independently from static and Python evidence. Consult `VALIDATION_11G.md`, `VALIDATION_12C.md`, `VALIDATION_12H_R2.md` for prior procedures. The final package release requires the remaining native checks and scientific review.
