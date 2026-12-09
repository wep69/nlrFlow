# nlrFlow 0.12.0.9006 | 12E validation on Windows 11

Status: intermediate editorial revision, not release acceptance. Nine English advanced vignettes revised; 4,000–4,800 words per teaching vignette remains an open target. No estimators or API changes. R, Rscript and Julia unavailable in the authoring environment. All R code, native rendering, optional engines and package checks are NOT RUN. The independent Python checks are only mathematical references.

## Windows preparation

1. Install a supported R version and matching Rtools from CRAN; install Pandoc or use an RStudio installation with Pandoc available. Install Python with NumPy and SciPy for independent teaching checks.
2. Keep a clean working directory, e.g. `C:\nlrFlow-validation\12E`. Verify the downloaded SHA-256 against the accompanying text file using PowerShell `Get-FileHash -Algorithm SHA256 .\nlrFlow_0.12.0.9006_12E_source_snapshot.tar.gz`. Extract `tar -xzf nlrFlow_0.12.0.9006_12E_source_snapshot.tar.gz`. This is a source snapshot, not an R CMD build artifact.
3. From the parent directory, install dependencies in a separate library using `remotes::install_deps("nlrFlow", dependencies=NA)`, then install `knitr`, `rmarkdown` and `testthat` if absent. Optional routes need compatible `robustbase`, `quantreg`, `nlme`, `brms`, `rstan` (and/or cmdstanr with installed CmdStan), `posterior`, `loo`, `RTMB`, `BayesRTMB`, `qrNLMM`, `ctsmTMB` and GP dependencies according to DESCRIPTION and backend diagnostics. Do not assume all versions work; record the actual versions and toolchain. Do not install unnecessary backends merely to run base teaching examples.
4. From the parent directory run `R CMD INSTALL nlrFlow` (PowerShell may require the full path to R.exe), confirm `packageVersion("nlrFlow")` is exactly `0.12.0.9006`. Run `nlrFlow::nl_doctor()` and `nlrFlow::nl_capabilities()` and retain output.

## Reproduce the independent checks

From the extracted `nlrFlow` root, run `python tools/reference_vignettes_12e.py`. Expect 37/37 checks on the mathematical reference under the stated tolerances; inspect `inst/metadata/editorial_12E/teaching_reference_checks.csv`. Do not interpret this as native validation.

## Render the nine sources

From the extracted root, run `Rscript --vanilla tools/render_vignettes_12e.R`. The script checks the installed version, creates `vignette-validation-12E`, runs each Rmd in an isolated R process and stores logs and a status CSV. For a single article use, for example, `Rscript --vanilla tools/render_vignettes_12e.R v08-bootstrap-inference.Rmd`. Inspect HTML, warnings and equation formatting. Rendering does not execute `eval=FALSE` chunks.

## Native optional demonstrations

Open each vignette in order and run its disabled chunks deliberately, keeping the setup and prerequisite chunks in the same session. Some are expensive or require compilation. Record name, backend/version, seed, elapsed time, errors and outputs. Never turn every disabled chunk on without checking the dependency and scientific target. For v08 inspect bootstrap refit ledgers and sampling-unit assumptions; for v09 inspect native convergence and quantile scores; v10 and v11 check design and covariance assumptions; v12 run prior predictive, MCMC diagnostics, PPC, LOO and SBC separately; v21 check AD against numerical gradients and distinguish the two Laplace routes; v24 inspect observation-mechanism likelihoods; v25 check observation identity and missing-time handling; v26 keep surrogate validation points distinct and log ABC failure/acceptance. The synthetic data are not field evidence. Mark unsupported or failed routes explicitly, retain errors, and do not substitute Python for a native result.

Run `Rscript --vanilla -e 'testthat::test_local()'` from the source root (or equivalent R console call), then from the parent `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.12.0.9006.tar.gz` on the built archive. Build failures, optional missing dependencies, examples and vignette failures must be documented. The historical 38-item backlog and prior phase acceptance gates remain open. No HTML or PDF rendering is claimed in this snapshot.
