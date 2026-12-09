# nlrFlow 0.12.0.9017: validation of 12K on Windows 11

## Status
Ten English cheatsheets, two landscape A4 pages each. Combined PDF and ten individual PDFs were generated in Python and rendered for visual review. Independent arithmetic and static PDF checks are documented under `inst/metadata/editorial_12K`. Native R/Julia examples remain NOT RUN. The 38 historical scientific pendencies are not closed by this documentation work.

## Verify the archive
In PowerShell in the download folder:

```powershell
Get-FileHash .\nlrFlow_0.12.0.9017_12K_source_snapshot.tar.gz -Algorithm SHA256
# Compare the hash against the supplied SHA256SUMS file.
tar -xzf .\nlrFlow_0.12.0.9017_12K_source_snapshot.tar.gz
Set-Location nlrFlow
```

## Review the PDF
Open `cheatsheet/nlrFlow_cheatsheets_EN.pdf`. Confirm 20 pages, 10 bookmarks, A4 landscape, legible formula symbols and code. Individual sheets are under `cheatsheet/pdf/`. Compare the PDF content with the source and the two CSV indexes. For regeneration, install Python 3, reportlab, PyMuPDF and fonttools in a local virtual environment. Use locally installed DejaVu Sans fonts, specifying the folder with `NLRFLOW_FONT_DIR` if necessary. Run both Python scripts in `tools/` (see `cheatsheet/README.md`), then synchronize the combined PDF and indexes in `inst/cheatsheets/`. The existing PDF can be used without regeneration.

## Native acceptance
Use the R version, Rtools and optional dependency instructions in `VALIDATION_11G.md`, `VALIDATION_12C.md`, `VALIDATION_12I.md` and `VALIDATION_12J.md`. From the parent of the extracted `nlrFlow` directory, with Rscript and R on PATH:

```powershell
R CMD build nlrFlow
R CMD INSTALL nlrFlow_0.12.0.9017.tar.gz
R CMD check --no-manual nlrFlow_0.12.0.9017.tar.gz
Rscript -e 'stopifnot(file.exists(system.file("cheatsheets", "nlrFlow_cheatsheets_EN.pdf", package="nlrFlow")))'
```

Run the full check including the manual once the required TeX and other dependencies are configured. Check that the installed PDF is present, inspect it, and run all 21 R snippets in context: CS01 defines `d` and `f`, CS09 defines `g`, and CS05 requires a separately fitted Bayesian object. Optional backend routes and file-writing snippets require deliberate setup and explicit paths. Use the native 12C runner for the complete manual-example inventory; do not equate reading the cheatsheet or checking a PDF with validating model estimators. Record package version, sessionInfo, failures, backend versions and any skipped checks. Render the 48 vignettes under the 12I/12J protocols, then resolve remaining HTML links. Do not replace unsupported methods silently.
