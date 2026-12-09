# nlrFlow 0.10.0.9001: 10A validation (Windows 11)

Status: development snapshot. Native R NOT RUN; Julia NOT RUN. All 38 historical backlog items remain open.

## Scope and numerical contract

`nl_ode_solve` now validates finite named initial states and finite strictly monotone time grids (including backwards integration). The first time is the initial time. This makes explicit a restriction on formerly unchecked inputs; unnamed states, repeated times and NULL times are not supported by the trajectory wrapper. Existing valid named-state calls retain their default solution. The optional named `audit` list checks specified nonnegative states, linear invariants with columns in state order, and optional LSODA tolerance replay. `audit$atol` and `audit$rtol` are comparison tolerances, distinct from the solver's tolerances passed through `...`. By default the refinement factor is 100, with LSODA's documented default tolerances 1e-6. For deterministic, side-effect-free R functions only; events, roots and compiled forcings are excluded from refinement. State and invariant values may have different units; choose tolerances accordingly, running separate audits where necessary. Nonnegativity and linear invariants refer to the requested grid, not intermediate steps. The solver output is never clipped or replaced. A failed or incomplete audit is not evidence of a successful physical simulation. A passing audit is not an error bound or scientific certificate. `nl_dynamic` (nlmixr2) and Julia integration remain unchanged; their native verification and inference contracts require subsequent work.

Reference documentation: https://search.r-project.org/CRAN/refmans/deSolve/html/ode.html and https://search.r-project.org/CRAN/refmans/deSolve/help/lsoda.html .

## Local validation

Extract the TAR.GZ into a clean directory. Install R >= 4.2 and matching Rtools if needed. From the parent directory in PowerShell:

```powershell
Rscript -e 'install.packages(c("testthat","pkgload","digest","magrittr","deSolve","knitr","rmarkdown","roxygen2"),repos="https://cloud.r-project.org")'
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_file("nlrFlow/tests/testthat/test-ode-audit-10a.R")'
Set-Location nlrFlow
Rscript -e 'pkgload::load_all("."); source("tools/benchmark_ode_10a.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_dir("tests/testthat",stop_on_failure=TRUE)'
Set-Location ..
R CMD build nlrFlow --no-build-vignettes
R CMD check nlrFlow_0.10.0.9001.tar.gz --no-manual --ignore-vignettes
```

Install all optional dependencies in DESCRIPTION for full check; render v20 and v37, compare manually synchronized Rd with regenerated roxygen output in a separate checkout, and run full `R CMD check --as-cran`. Save logs and `sessionInfo()`. This snapshot is not an R CMD build artifact.

## Independent replay

From source root run `python tools/reference_ode_10a.py` using Python, NumPy, SciPy. Executed: 68/68 numerical checks, six analytical scenarios, two solver families (LSODA, Radau), coarse and fine runs (24 integrations), 68 exact state-time reference values. Includes logistic growth, mineralization, closed nutrient pools, stiffness, oscillatory forcing, and backwards integration. Initial positivity assertion on the oscillatory forcing was rejected because its analytical solution legitimately becomes negative; final test checks the expected negative sign there. CSVs record final successful checks and numerical errors. These runs are independent references, not R or Julia execution. The R benchmark driver replays the analytic reference on native deSolve; it remains unexecuted here. Six native test blocks are provided. Verify physical units, conservation hypotheses, time alignment and stiffness on real agronomic data. Discontinuous events, parameter inference, automatic differentiation and mixed-effect dynamic estimation are not validated here.
