# 12M | Static documentation consolidation (0.12.0.9024)

## Scope and limitations

The offline documentation library contains editorial conversions of the 48 Rmd files to HTML and PDF, faithful static source views of the 124 Rd files, original Rmd/Rd, existing bibliographic registry, model and interface indices, and canonical infographic and cheatsheet assets. R, Rscript and Julia were unavailable in the authoring environment. The conversion does not execute code, generate fitted-model output, regenerate Rd with roxygen2, verify optional backends, or close scientific acceptance gates. Pre-existing computed or hypothetical examples are retained with their original qualifications. HTML uses embedded figures and MathML; PDF uses XeLaTeX vector equations and the existing PNG teaching illustrations. Cross-vignette links refer to the HTML library and require the corresponding files. The original package documentation and estimators are unchanged. For presentation only, V03 loose commented code is displayed as code rather than headings, and V15 bare DOI URLs are formatted as links to prevent overflow. The integrative PDF table layout uses breakable code identifiers and adjusted column widths. The original Rmd files remain byte-identical. Browser inspection was blocked in the current environment; PDF inspection is sampled, not page-by-page scientific certification.

The source snapshot and the canonical infographic PDF inside it matched the 12L.6 manifest. The previously distributed standalone infographic PDF had a different SHA-256. Its cause is not established; use the canonical file inside this library or the verified source snapshot. No changes to that canonical PDF were made.

## Read offline (Windows 11)

1. Extract the documentation ZIP to a short local path (e.g. `C:\nlrFlow\docs`). Do not open files directly inside the ZIP. Open `index.html` in Edge, Firefox or a current browser with MathML support. Use the HTML library for navigation and PDF for printing. Native outputs are not included.
2. The `source` folder contains exact Rmd/Rd; `references` contains the existing BibTeX/RIS/CSV records. `render_inventory.csv` records actual conversion results; `audit` records structural and PDF preflight results. View original Rmd in RStudio. The Rd pages deliberately display the full source rather than emulate R's help formatter.
3. Inspect equations, tables, code, figure captions, navigation, and compare with the originals. Report any discrepancies with filename, page, heading and source line. The supplied library is an external companion, not embedded in the source package to avoid duplicating hundreds of large files.

## Rebuild static editorial library

From the extracted source root, install Python 3 with PyYAML, Pandoc 3.x, and XeLaTeX (TeX Live or MiKTeX, including fvextra and DejaVu fonts). The build script uses the documented Pandoc extension `tex_math_single_backslash` for display math written with backslash delimiters. Do not change source equations merely to make a conversion pass. In PowerShell:

```powershell
py -m pip install pyyaml
py tools/build_static_docs_12m.py --out C:/nlrFlow/docs --work C:/nlrFlow/static-work --workers 2
py tools/catalog_static_docs_12m.py --out C:/nlrFlow/docs
```

`--select` accepts vignette basenames without `.Rmd` for targeted troubleshooting. The full build is required for the full catalogue. Check stderr logs in the work directory. The PDF build may need packages available through the installed TeX distribution. The static library is not a substitute for `rmarkdown::render()` or `R CMD check`.

## Native verification (not performed here)

Use R and Rtools matching the installed R release, plus Pandoc and the appropriate optional dependencies, as specified in `DESCRIPTION`, `OFFLINE_INSTALL.md`, `LOCAL_VALIDATION.md`, `SCIML_BACKEND.md` and the earlier phase guides. Ensure nlrFlow 0.12.0.9024 is installed, then run from the extracted source root:

```powershell
Rscript tools/render_native_docs_12m.R html
Rscript tools/render_native_docs_12m.R pdf
R CMD build .
R CMD check --as-cran nlrFlow_0.12.0.9024.tar.gz
```

Use `Rscript tools/render_native_docs_12m.R html v01-foundations.Rmd` for an initial single-document test. The native driver renders each selected document with original chunk options, logs errors, and does not enable previously disabled chunks. PDF format may require extra TeX dependencies. Do not treat missing optional backends, disabled examples, or failed builds as successful native validation. Review the per-document results and the 38 historical scientific gates. Check installed help topics using `help()` and `tools::checkRd()` as appropriate. Preserve logs, sessionInfo and source hashes. Recheck all code including the 12C example scripts, and complete backend-specific validation before release.
