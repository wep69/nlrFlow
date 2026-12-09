# nlrFlow 0.10.0.9002 — 10B dynamic inference (Windows 11)

Development snapshot. Native R NOT RUN; Julia NOT RUN. All 38 historical backlog items remain open.

## Scope

`nl_ode_sensitivity()` integrates the augmented forward equations with fixed initial states, optionally using user-supplied named RHS Jacobians. Otherwise uses central differences of the RHS; an alternative differences complete trajectories. `nl_ode_fit()` uses BFGS and the independent Gaussian negative log likelihood with known positive observation SD, direct observations of states, exact time/state alignment, and unconstrained coordinates. The user may transform coordinates inside the RHS. No parameter-dependent initial conditions, events, discontinuities, process noise, indirect observation operators, correlated errors, or estimated SD. Repeated measurements must be conditionally independent. All invalid or warning-generating solver calls stop; no penalty is substituted. A local covariance is withheld unless optimizer convergence code is zero, the scaled gradient is at most `gradient_tol` (default 1e-3), the observed sensitivity check passes and weighted sensitivity rank is full. The finite-difference audit tolerance is 1e-5 + 1e-3 times the larger absolute sensitivity. Rank is assessed after column norm scaling, with tolerance max(dim) * sqrt(machine epsilon) * largest singular value. These are numerical heuristics, not inferential tests. The covariance is inverse Gauss-Newton information on supplied coordinates, conditional on fixed initial states and known SD; it is not the observed Hessian or a prediction interval. No automatic differentiation through deSolve, native adjoints, RTMB integration or SciMLSensitivity backend validation is claimed. Existing `nl_ad`, `nl_rtmb`, `nl_dynamic` and Julia files are unchanged.

Method reference: https://docs.sciml.ai/SciMLSensitivity/stable/sensitivity_math/ and https://docs.sciml.ai/SciMLSensitivity/stable/manual/direct_forward_sensitivity/ .

## Independent reference

Run `python tools/reference_ode_10b.py` at package root with NumPy and SciPy. Executed 56/56 numerical checks on five systems, 72 analytical state-sensitivity references, and four pairs of numerical/analytical least-squares fits. CSV files are in `inst/metadata/validation_10B`. These validate independent mathematical references, not R code. Includes deliberately confounded parameters. The derivative step and tolerances are configurable; test scaling and stiffness on applications.

## Native replay (not executed here)

Extract the source snapshot in a clean directory. Install R >= 4.2, matching Rtools if required, and dependencies. In PowerShell from the directory containing nlrFlow:

```powershell
Rscript -e 'install.packages(c("testthat","pkgload","digest","magrittr","deSolve","knitr","rmarkdown","roxygen2"),repos="https://cloud.r-project.org")'
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_file("nlrFlow/tests/testthat/test-ode-inference-10b.R")'
Set-Location nlrFlow
Rscript -e 'pkgload::load_all("."); source("tools/benchmark_ode_10b.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_dir("tests/testthat",stop_on_failure=TRUE)'
Set-Location ..
R CMD build nlrFlow --no-build-vignettes
R CMD check nlrFlow_0.10.0.9002.tar.gz --no-manual --ignore-vignettes
```

Install all optional dependencies for full validation; render v20 and v21, regenerate Rd using roxygen2 in a separate checkout and compare, run full `R CMD check --as-cran`. Save logs and `sessionInfo()`. A source snapshot is not an R CMD build artifact. The five native test blocks and benchmark require execution, including gradient checks, parameter recovery and covariance withholding. Verify the previous stages as well.
