# nlrFlow 0.12.0.9004 | Phase 12D

## Scope and status

Seven existing English vignettes (v01-v07) were expanded, preserving the other 36. This is an editorial source revision, not an executed vignette build. No R or Julia estimator code, help files, examples from 12C, datasets or scientific backlog entries changed. The source texts remain below the proposed 4,000-4,800 prose-word target; 12D extension remains open. No new bibliographic records or infographics were created. Existing references are retained; external metadata verification remains open. An inherited `--help` directory of audit CSVs is preserved but excluded from a future R build, together with the new render output directory.

## Main corrections and decisions

- v01: model catalogue of 24 registered families; estimator versus model; local Jacobian and covariance, synthetic saturation example.
- v02: initialization versus fitted inference; heuristic/variable-projection proposals, multiple starts and recorded errors; optional search seeds.
- v03: source-transcribed okra data; 530 rows, ten days, 53 records per day; no verified plant ID or measurement unit; distinguish raw observations and means. Explicitly identify prespecified fallback if selection is blocked, not a winner.
- v04: simulated cultivar-by-block trajectories and treatment structure; parameter coding, conditional/marginal predictions and validation targets; explicit fallback if ranking is blocked.
- v05: infiltration rate versus accumulation, retention fraction and pressure convention, sorption units and independent-unit hierarchy.
- v06: simulated P2O5 yield experiment, baseline restrictions, finite-support economic optimum and risk interpretation; explicit fallback if ranking is blocked.
- v07: simulated plant-level gas exchange; compensation and gross/net asymptotes; correct reuse of `p` (dataset) by renaming curve-geometry object. Explain limitations of prior specification in optional model examples.

The educational fallback catches selection errors, reports the reason, and uses only a converged prespecified fit already retained in the candidate list; it stops if that fit is absent. No partial ranking is claimed. The new and inherited R chunks have not been executed in this environment. Disabled backend examples are instructional; dependencies and validity must be checked before use. The review is not a certification of legacy example semantics.

## Independent source checks

Run from the extracted root:

```powershell
python tools/audit_vignettes_12d.py
```

This standard-library Python script checks source fences and labels, teaching-data structure, stored okra means, mathematical identities for hypothetical fertilizer and photosynthetic examples, and all 14 data hashes. The checks are lexical or independent mathematical references, not an R parser, fit validation or HTML rendering. CSV evidence is in `inst/metadata/editorial_12D/`. Existing phase 12A inventories are historical baselines, not overwritten.

## Native validation (Windows 11)

1. Extract the snapshot into a fresh path, e.g. `D:\nlrFlow\12D\nlrFlow`. Verify the supplied SHA-256 with `Get-FileHash -Algorithm SHA256 <archive>`.
2. Open PowerShell in the extracted root. Use a separate R library as described in `VALIDATION_12C.md`. Check `Rscript --version`. Install the required packages (`digest`, `magrittr`, `knitr`, `rmarkdown`, `minpack.lm`, `ggplot2` and any dependencies needed by the chosen chunks). Install and configure Pandoc (RStudio's included Pandoc or a standalone version); verify `rmarkdown::pandoc_available()`.
3. Install this exact source and verify its version. Use the same library for all child processes, for example by configuring `R_LIBS_USER` before the commands below.

```powershell
R CMD INSTALL .
Rscript --vanilla -e "stopifnot(as.character(packageVersion('nlrFlow')) == '0.12.0.9004'); stopifnot(rmarkdown::pandoc_available())"
Rscript --vanilla tools/render_vignettes_12d.R
```

The runner renders each selected vignette in a separate Rscript process and retains individual logs, HTML where successful, a status CSV, and session information in `vignette-validation-12D`. To render one article, append the exact filename (e.g. `v02-starting-values-convergence.Rmd`). A nonzero exit code is a failure, not a skip or successful render. Inspect all logs and visually review HTML, including equations, headings, units, plots, code wrapping and accessibility. `eval=FALSE` blocks are not run by the renderer. Run optional nlme, Stan/brms, bootstrap, multistart and GA examples separately after their dependencies are configured; record failure, runtime and seeds. Check prior choices and design before applying to real data.

4. Reexecute `tools/run_examples_12c.R` according to the earlier validation instructions. Run native testthat and package build/check as in `LOCAL_VALIDATION.md`. Retain logs; do not classify unsupported routes as passed. Resolve the inherited scientific acceptance ledger separately.

## Acceptance gate

Source edits and independent checks are complete for this revision; length expansion, native execution, rendering and visual QA are **PENDING**. Before phase 12O, deepen the seven substantive teaching articles toward the 12A editorial guide, integrate the planned figures from the existing F01-F14 assignments, verify reference metadata and run all required chunks. No inference from the teaching simulations should be presented as empirical agronomic evidence. The next editorial family is 12E, but a 12D supplemental expansion is recommended before advancing if the length target is to be met sequentially.
