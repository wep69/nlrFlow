# nlrFlow 0.10.0.9004 | 10D PINN (Windows 11)

Development snapshot. Native R NOT RUN; Julia NOT RUN. No historical backlog item closed.

## Scope and decisions

`nl_pinn()` preserves the three fixed-parameter templates and appends `audit_points=NULL` (or integer 11–100001). Nonuniform three-point derivative uses adjacent slopes weighted by opposite interval lengths; it is exact for quadratic trajectories. Optional dense audit uses the NNODE interpolant, a uniform grid augmented with forcing knots, conventional Tsit5 integration, and two finite-difference steps at interval midpoints. Near-coincident uniform points are removed. A failed reference integration aborts the optional audit; Tsit5 is not certified for stiff Richards cases. `physics_loss` is the legacy sampled-grid residual MSE, not the training objective. Other metrics describe data MSE, initial error, dense residual, derivative-step difference, reference discrepancy, and for Richards cumulative water balance and bounds violations. All are descriptive; thresholds depend on state and time units and must be chosen before fitting. No independent predictive validation is implied.

Richards uses the existing discrete layer-width convention (first spacing followed by successive spacings), depth positive downward, prescribed infiltration and ET (mm/day converted to cm/day), bottom free drainage, van Genuchten-Mualem constitutive relations. Corrected the sink denominator to match the storage widths, including sub-centimetre layers. Only one combined rain/irrigation column and one ET column are supported, with identical values across depths; omitted forcing is zero. Scalar models reject unused covariates. Fixed parameters must match the requested values; redundant or unknown parameters and fractional iteration/width controls are rejected. These stricter input rules can reject previously accepted ambiguous calls. Hydraulic clipping is used in constitutive evaluation only; no hard bounds or guarantees between grid points. Layer thicknesses are inferred from spacing, not verified physical control volumes. No general PDE, adaptive loss weights, inverse estimation, arbitrary boundary conditions, runoff or independent spatial discretization validation. `estimate_parameters=TRUE` remains dry-run only. The 10B adjoint/AD-through-solver gate remains open.

References: https://docs.sciml.ai/NeuralPDE/stable/manual/ode/ ; https://docs.sciml.ai/NeuralPDE/dev/tutorials/ode/ ; https://docs.sciml.ai/NeuralPDE/v5.17/manual/training_strategies/ .

## Independent reference (executed)

Run `python tools/reference_pinn_10d.py` with NumPy/SciPy. 43/43 checks: quadratic derivative identities (9), analytic scalar trajectories and perturbation detection (10), three semidiscrete Richards geometries (24). Data and results in `inst/metadata/validation_10D`. Independent conventional solvers and analytic solutions only; no network training or Julia execution. The Richards checks verify discrete balance, not continuum PDE accuracy.

## Native validation (not executed)

Extract the source, install R >= 4.2, Rtools matching R, and Julia matching the locked Manifest.toml. Follow `SCIML_BACKEND.md` for backend setup; do not alter the environment during a run. In PowerShell at package root:

```powershell
Rscript -e 'install.packages(c("testthat","pkgload","digest","magrittr","jsonlite","knitr","rmarkdown","roxygen2"),repos="https://cloud.r-project.org")'
Rscript -e 'pkgload::load_all("."); testthat::test_file("tests/testthat/test-pinn-audit-10d.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_file("tests/testthat/test-phase-e-sciml.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_file("tests/testthat/test-bridge-contract-01f7.R")'
Rscript -e 'pkgload::load_all("."); print(nl_sciml_available(check_packages=TRUE))'
Rscript -e 'pkgload::load_all("."); source("tools/benchmark_pinn_10d.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_dir("tests/testthat",stop_on_failure=TRUE)'
```

Benchmark driver is a smoke/diagnostic run, not a test of numerical acceptance. Compare scalar predictions to analytic formulas at multiple seeds, verify initial conditions, inspect residuals and reference errors under grid refinement (e.g. 101, 201, 401). For Richards test thin layers and prescribed forcing; repeat with a stiff conventional solver and independently specified physical control volumes, compare boundary flux integrals and mesh refinement to an independent PDE reference. Record training retcodes, wall time, diagnostics, all output hashes, R sessionInfo, Julia version and Manifest.toml. Prespecify scientific tolerance and reject scientifically inadequate trajectories even if solver reports success. Render v33/v34, regenerate Rd in a separate checkout, install optional dependencies and run `R CMD build` and `R CMD check --as-cran`. Snapshot is not a built package or release certification.
