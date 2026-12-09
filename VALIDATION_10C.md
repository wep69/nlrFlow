# nlrFlow 0.10.0.9003 | 10C Neural ODE and UDE (Windows 11)

Development snapshot. Native R NOT RUN; Julia NOT RUN. All historical backlog items remain open.

## Scope and limitations

Existing `nl_neural_ode()` and `nl_ude()` append three optional arguments: `validation_after`, `future_covariates_known`, `nonnegative`. A finite cutoff creates a sorted training prefix of at least three points and a nonempty future holdout. Loss normalization and covariate interpolation use the prefix exclusively during optimization. The forecast starts at the fitted terminal state, not the withheld observation. Future exogenous paths must be declared available at the forecast origin. Without cutoff, fit is in-sample only. Neither declaration nor this implementation detects preprocessing leakage or prior tuning on holdout. Do not reuse the held-out horizon for hyperparameter choice and claim independent validation. The initial observed state is fixed. State-specific RMSE, MAE, bias and membership are returned in `temporal_validation`; nonnegative counts are sampled-grid diagnostics, not hard constraints. UDE holdout includes the mechanistic-only trajectory with identical initial state and exogenous path; a failed baseline solve blocks execution. Weight decay penalizes parameters, not physical residuals. No hard positivity, conservation, uncertainty intervals, cross-trajectory generalization, adaptive model selection or new adjoint certification. A UDE correction is not proof of missing causal physics. In nitrogen uptake, the opposing terms imply conservation only in commensurate state units; the teaching columns in g/m² and mg/kg require conversion and an explicit soil-mass factor before physical mass balance can be asserted. Generic custom mechanisms remain dry-run only. The bridge checks decomposition identity by state/time and matching observed and fitted values. Existing serialized model format retained; downstream discovery/control on held-out fits has not been validated (do not interpret its full-grid decomposition as training data).

References: Rackauckas et al., Universal Differential Equations for Scientific Machine Learning, arXiv:2001.04385, https://arxiv.org/abs/2001.04385 ; https://docs.sciml.ai/DiffEqFlux/stable/ ; https://docs.sciml.ai/SciMLSensitivity/dev/getting_started/ .

## Independent reference (executed)

From package root run `python tools/reference_neural_10c.py` with NumPy and SciPy. The reduced scalar tanh rate correction uses least squares with a fixed feature and a linear mechanistic term; three scenarios, 27/27 checks. It is not a benchmark of Lux neural network training, AD or Julia. Perturb withheld responses and covariates separately; verify fitted weights, scale, forecasts, baseline, and regularization. CSV results in `inst/metadata/validation_10C`.

## Native validation (not executed)

Extract the source archive. Install R >= 4.2 and dependencies. Install Julia matching the project's Manifest.toml and follow SCIML_BACKEND.md to set up a locked environment. From the package root in PowerShell:

```powershell
Rscript -e 'install.packages(c("testthat","pkgload","digest","magrittr","jsonlite","knitr","rmarkdown","roxygen2"),repos="https://cloud.r-project.org")'
Rscript -e 'pkgload::load_all("."); testthat::test_file("tests/testthat/test-neural-validation-10c.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_file("tests/testthat/test-phase-e-sciml.R")'
Rscript -e 'pkgload::load_all("."); print(nl_sciml_available(check_packages=TRUE))'
Rscript -e 'pkgload::load_all("."); source("tools/benchmark_neural_10c.R")'
Rscript -e 'pkgload::load_all("."); testthat::test_dir("tests/testthat",stop_on_failure=TRUE)'
```

Check availability and setup with the documented functions in SCIML_BACKEND.md; do not change the locked environment during validation. The native benchmark compares zero-correction UDE and mechanistic baseline and includes a trainable Neural ODE smoke test. Repeat with nonzero neural correction, perturb only held-out responses and covariates, compare fitted parameters and prefix trajectories with same seed, verify decomposition identity and finite metrics; compare multiple seeds and independent trajectories before scientific acceptance. Save logs, sessionInfo(), Julia version, manifest and output hashes. Render v31/v32 and run `R CMD build` and `R CMD check --as-cran` after installing all optional dependencies. Regenerate Rd in a separate checkout and compare. This snapshot is not a built R package or release certification. The 10B AD-through-solver and adjoint acceptance gates remain open.
