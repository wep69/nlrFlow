# nlrFlow 0.12.0.9003 — 12C example audit

Status: source/documentation snapshot. Native R, Stan, Julia and scientific acceptance NOT RUN.

## Evidence and scope

The 12B archive SHA-256 was checked before extraction. The revised audit excludes comments and quoted strings; it extracts the complete Rd example body and counts explicit lexical calls, not successful evaluations. All 93 scientific topics have at least three calls; 289 calls are inventoried. The 279-call minimum is a coverage gate only. The 289 comprise 228 application candidates, 30 catalog/environment inspections, 15 dry-run contracts, 15 adapter/diagnostic fixtures and one explicit negative control. The examples are not all distinct full fits, and the complete scientific contrast, dependencies, numerical outcomes, warnings and convergence must be reviewed locally. In particular the 15 dry-run calls do not execute Julia training or search. Repeated calls may share setup or preceding results. The seven infrastructure exports are excluded according to the existing project policy.

The repairs address commented-out BayesRTMB examples, undefined brms and nlmixr2 objects, self-comparison in curve tests, external surrogate validation, simulated actual truncation, independent-unit conformal examples, seed control, differentiated ODE examples, temporary plot paths and explicit labeling of dry-runs and fixtures. The 93 Rd example bodies are synchronized with roxygen source after whitespace and Rd percent-escape normalization. No estimator or Julia executable source changed. Native behavior of new backend-dependent examples is unverified, including native model DSL syntax and installed-version compatibility. Any future failure must be logged and repaired, not silently ignored. Existing references and historical scientific backlog remain unchanged.

External API references used for drafting native backend examples (not execution evidence):

- BayesRTMB Analysis Reference: https://norimune.github.io/BayesRTMB/articles/analysis_reference.html
- nlmixr2 running models: https://nlmixr2.org/articles/running_nlmixr.html

## Windows 11 — native validation

1. Verify the downloaded TAR.GZ in PowerShell: `Get-FileHash .\nlrFlow_0.12.0.9003_12C_source_snapshot.tar.gz -Algorithm SHA256`. Compare with the supplied SHA256SUMS.
2. Install R (>=4.2.0), Rtools matching your R version if compilation is needed, and dependencies from DESCRIPTION. Open a new PowerShell with `Rscript` and `R` in PATH. Extract the archive: `tar -xzf nlrFlow_0.12.0.9003_12C_source_snapshot.tar.gz`. Install the exact version: `R CMD INSTALL nlrFlow`. Then `cd nlrFlow`.
3. If Python 3 is available: `python tools/audit_examples_12c.py`. This reproduces the lexical inventory; it is not native testing. `python tools/audit_manuals_12b.py` verifies signatures/aliases statically.
4. Run the default native examples: `Rscript --vanilla tools/run_examples_12c.R`. This launches one fresh R process per manual and skips guarded topics. Read `example-validation-12C/ledger-all-all.csv` and the individual logs; COMPLETED_REVIEW_REQUIRED is execution completion only, never scientific acceptance. Warnings, failed fits or incomplete inference still require review.
5. Run one topic: `Rscript --vanilla tools/run_examples_12c.R --function=nl_curve_test`. For a single selected call in an independent R process: `Rscript --vanilla tools/run_examples_12c.R --function=nl_curve_test --scenario=2`. Shared setup is replayed from the beginning of the topic, including earlier target calls when present. This is process isolation, not a claim that every snippet is independently executable without its prefix.
6. Explicitly opt into guarded native backends only after installing and validating them: `Rscript --vanilla tools/run_examples_12c.R --all --function=nl_bayes_rtmb`. For the new brms examples, install rstan and validate the Stan toolchain; earlier brms examples use the default CmdStan backend. For nlmixr2, ctsmTMB, RTMB, BayesRTMB, PySR and Julia follow the existing backend guides and install matching versions. Full guarded suite: `Rscript --vanilla tools/run_examples_12c.R --all`. Missing dependencies are failures or skipped guarded cases, not passes. Runtime may be substantial; each child has a 7200-second timeout. No installation is initiated by the runner. Inspect output files, warnings, convergence and backend diagnostic fields separately.
7. Run native package tests: `Rscript --vanilla -e "testthat::test_local('.')"`. Run Rd parser checks and `R CMD build` / `R CMD check` from the parent directory, using the procedure in VALIDATION_12B.md. Regenerate documentation on a separate copy with roxygen2, compare changes, and check that all examples and S3 topics are retained. Review scientific evidence before accepting release.

## Acceptance ledger

- Lexical minimum: 93/93 (289 explicit calls, no comments or quoted text).
- Rd/source example synchronization: 93/93 under stated normalization.
- Scientific contrast and execution: pending individual review. The complete 93-topic/289-call inventory and source excerpts are in `inst/metadata/editorial_12C/`.
- Previous 12B manual audit: 10/10 static checks reproduced. Native R parse/roxygen/check: pending.
- No new independent numerical benchmark was claimed in this editorial subphase.
- Next subphase 12D: foundations and classical nonlinear regression vignettes, while carrying forward the example-validation backlog.
