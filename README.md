# nlrFlow 1.0.0

1.0.0 promotion: first stable release of the audited development line.

The 1.0.0 source is content-identical to the approved candidate 0.12.0.9045; only the version
metadata changes (DESCRIPTION, CITATION, NEWS, README) and the source manifest is regenerated.
Validated on 1.0.0: identity, clean installation, full test suite, NIST original and supplementary
tracks, native API comparison, documentation (HTML and PDF), pkgdown site, minimal dependency
profile, SciML backend with R/Julia parity, and R CMD build/check --as-cran.

Corrections accumulated in this line (all with regression tests and before/after evidence):
* canonical solver-effort profile for the NLS engines (nlsLM iteration budget, nls minFactor);
* NIST recovery driver controlling rule and per-attempt NIST criterion with proven infeasibility;
* out-of-tree PDF graphics assets for vignette rendering;
* SciML historical driver grid contract (radau on a decreasing time grid);
* check-log classifier anchor, stray top-level `--help/` removed, canonical CRAN URLs, Rd widths;
* R/Julia backend parity driver against the Julia solver tolerance budget.

Known limitations carried into 1.0.0 (documented in VALIDATION_16M2.md and the release report):
three R CMD check NOTEs (first-submission information, the intentionally shipped documentation
trees, and Rd example line widths), and the scientific evidence available locally only.

> Previous snapshot: 0.12.0.9045. Its records below are historical and are not evidence for 1.0.0.

# nlrFlow 0.12.0.9040 (16J/16K/16L development snapshot)

38 historical gates remain open. Integrated local validation prepared. No new native execution or release authorization. See VALIDATION_16JKL.md.

> Current development snapshot: 0.12.0.9037 (16G/16H/16I). Native confirmation pending; release blocked; all 38 historical gates remain open. See VALIDATION_16GHI.md. Previous records below are historical.

> Current development snapshot: 0.12.0.9034 (16D/16E/16F). Native confirmation pending; release blocked; all 38 historical gates remain open. See VALIDATION_16DEF.md. Previous records below are historical.

> Current development snapshot: 0.12.0.9031 (16C, ODE trial failures and Michaelis-Menten starts). Native confirmation pending; release blocked; all 38 historical gates remain open. See VALIDATION_16C.md. Previous records below are historical.

> Current development snapshot: 0.12.0.9030 (16B, DBC whole-block BCa correction). Native validation of 0.12.0.9028 revealed E1/E2; this snapshot has not been validated natively. Release blocked; all 38 historical gates remain open. See `VALIDATION_16B.md`. Older records below are historical.

> Current development snapshot: 0.12.0.9029 (16A, documentation and numeric covariate corrections). Native Windows validation of 0.12.0.9028 revealed release blockers; this new snapshot has not been validated natively. Release blocked; all 38 historical gates remain open. See `VALIDATION_16A.md`. Older records below are historical.

> Current development snapshot: 0.12.0.9028 (15O, provisional API baseline, release blocked). R and Julia validation not run; all 38 historical scientific gates open. See `VALIDATION_15O.md`. Subsequent version records are historical.

> Current development snapshot: 0.12.0.9027 (15M pre-RC). Native validation and all 38 historical scientific gates remain open. See `VALIDATION_15M.md`. All subsequent version records are historical.

> Current development snapshot: 0.12.0.9024 (12M); offline static documentation library, separate from package; see `VALIDATION_12M.md`. Native R rendering and scientific acceptance remain pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9023 (12L.6); consolidated F01–F40 SVG/PNG atlas, 40-page vector PDF, self-contained HTML and 139 placements in 39 vignettes. See `VALIDATION_12L_6.md` and `inst/metadata/editorial_12L_6/`. Native render and independent scientific acceptance pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9022 (12L.5); F01–F40 native SVG illustrations available. See `VALIDATION_12L_5.md` and `inst/metadata/editorial_12L_5/`. Final review and integration pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9021 (12L.4); F01–F30 native SVG illustrations available. See `VALIDATION_12L_4.md` and `inst/metadata/editorial_12L_4/`. F31–F40 and final integration remain pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9020 (12L.3); F01–F20 native SVG illustrations available. See `VALIDATION_12L_3.md` and `inst/metadata/editorial_12L_3/`. F21–F40 and final integration remain pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9019 (12L.2); ten deterministic native vector infographics F01–F10 produced and preliminarily reviewed. See `VALIDATION_12L_2.md` and `inst/metadata/editorial_12L_2/`. F11–F40 and final integration remain pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9018 (12L.1); 40 individual English infographic prompts and four production batches, with scientific guardrails, source mapping and review ledger. No images generated. See `infographics/README.md` and `VALIDATION_12L_1.md`. Earlier records are historical.

> Current development snapshot: 0.12.0.9017 (12K); ten English quick-reference sheets (20 A4 landscape pages) with a combined PDF, individual PDFs, and complete API/model indexes. See `cheatsheet/README.md` and `VALIDATION_12K.md`. Native R/Julia acceptance remains pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9016 (12J); see `VALIDATION_12J.md` and `inst/metadata/editorial_12J/editorial_status.md`. Portuguese V42 adapted from English V42 with unchanged R chunks and mathematical expressions. Native acceptance and rendering remain pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9014 (12H-R2); see `VALIDATION_12H_R2.md` and `inst/metadata/editorial_12H_R2/editorial_status.md`. Seven English interpretation and publication vignettes meet the approximate 4000–4800 word editorial guide; native acceptance remains open. Earlier records are historical.

> Current development snapshot: 0.12.0.9013 (12H); see `VALIDATION_12H.md` and `inst/metadata/editorial_12H/editorial_status.md`. Five new scientific interpretation vignettes and two revised existing vignettes; editorial length and native acceptance remain open. Earlier records are historical.

> Current development snapshot: 0.12.0.9012 (12G-R3); see `VALIDATION_12G_R3.md` and `inst/metadata/editorial_12G_R3/editorial_status.md`. Eleven mechanistic and SciML vignettes meet the approximate editorial length guide; native acceptance remains open. Earlier records are historical.

> Current development snapshot: 0.12.0.9010 (12G); see `VALIDATION_12G.md` and `inst/metadata/editorial_12G/editorial_status.md`. Eleven English mechanistic and SciML vignettes revised; editorial length and native validation remain pending. Earlier records are historical.

> Current development snapshot: 0.12.0.9009 (12F-R2); see `VALIDATION_12F_R2.md` and `inst/metadata/editorial_12F_R2/editorial_status.md`. Six English prediction, design and discovery vignettes meet the approximate editorial length guide. Native scientific acceptance remains open. Earlier records are historical.

> Current development snapshot: 0.12.0.9004 (12D); see `VALIDATION_12D.md` and `inst/metadata/editorial_12D/vignette_revision_inventory.csv`. Seven introductory teaching vignettes revised; length targets and native rendering remain pending. Earlier records below are historical.

> Current development snapshot: 0.12.0.9002 (12B); see `VALIDATION_12B.md` and `inst/metadata/editorial_12B/manual_audit_summary.txt`. Static manual audit complete; native documentation and scientific acceptance remain pending. Earlier records below are historical.

> Current development snapshot: 0.12.0 (11G); see `VALIDATION_11G.md`. Native R/Julia and scientific acceptance remain pending.

# nlrFlow

`nlrFlow` 0.12.0 is an integrated scientific workflow for nonlinear regression and dynamic scientific modelling in R. The package implements a 74-block architecture spanning classical/generalized NLS, resistant and quantile methods, nonlinear mixed effects, Bayesian inference, bootstrap/conformal prediction, measurement error, joint mean-variance models, censoring/truncation, automatic differentiation, stochastic state-space models, sensitivity and optimal design, symbolic equation discovery, Neural ODEs, Universal Differential Equations, physics-informed neural networks, missing-process discovery, and dynamic experimental design/control.

The scientific objective is not to hide methodology behind a single black-box estimator. `nlrFlow` keeps a stable workflow while exposing the estimator, assumptions, uncertainty method, experimental unit, and optional backend used at each step.

## 11G consolidation

Typed `nl_curve_contrast()` results can be passed directly to `nl_practical_effect()`; the stored analysis scale and contrast labels are retained. Mixed additive quantities require per-row margins. The five independent reference scripts were replayed; native execution remains pending. See `VALIDATION_11G.md`.

## 11F development: scientific interpretation reports

`nl_table()` and `nl_report()` now accept the five typed interpretation results from 11A–11E. Named sections retain the original tables; reports separate researcher context, evidence, settings and limitations. See `VALIDATION_11F.md`.

## 11E development: SciML interpretation

`nl_sciml_interpret()` preserves state/depth and temporal partitions, audits UDE decomposition, summarizes derivative magnitudes and cancellation, and compares aligned seeds descriptively. See `VALIDATION_11E.md`.

## 11B development: finite-support curve geometry

`nl_curve_features()` evaluates scalar registered curves on nested grids, reports signed rates, acceleration, signed AUC, threshold widths and analytical growth phases where supported. Numerical derivatives exclude endpoints and transition stencils. It does not replace fit-based inference in `nl_derive()`. See `VALIDATION_11B.md`.

## 06E development: Gaussian uncertainty propagation

`nl_propagate()` retains spherical-radial cubature and supports `method="mc"` or `method="qmc"` with independent batches. User-supplied latent-to-physical maps require covariance on the latent scale; invalid points abort. Simulation quantiles describe the assumed input distribution, not calibrated inference. See `inst/metadata/propagation_06E/PROPAGATION_CONTRACT.md`.

## 06A development: audited bootstrap

`nl_boot()` records each attempted resample, including row, weight, response and error hashes, failure and rank information. Optional `keep_resamples=TRUE` retains the plans. Version 3 bootstrap objects are required for uncertainty consumers; regenerate legacy draws. R runtime NOT RUN.

## 05B development: contrasts

`nl_contrast()` accepts model/HC/CR covariance, explicit nulls, differentiable functionals and joint tests; `nl_curve_test()` accepts paired covariate data frames within one fit. Declared simple designs require explicit confirmation; no automatic ANOVA or continuous band. See `inst/metadata/inference_05B/CONTRAST_CONTRACT.md`.

## 05A development: covariance contract

For verified fixed-effect NLS fits, `vcov(fit, type="HC3", details=TRUE)` exposes the local covariance and evidence record; `nl_confint(fit, covariance="CR1", cluster="group")` provides an approximate cluster-reference Wald interval. Declared designs and other engines require their own adapters. These are local Gauss-Newton approximations, not certified finite-sample inference. See `inst/metadata/inference_05A/COVARIANCE_CONTRACT.md`.

## Current scope

- **74 scientific blocks** documented in `inst/metadata/74_BLOCKS_IMPLEMENTATION.csv`.
- **93 exported scientific functions** with at least three lexical example calls in the package documentation (native execution and contrastive content acceptance pending), plus 7 infrastructure exports (`%>%`, `nl_wizard()`, `nl_cache_clear()`, `nl_cache_info()`, `nl_list_engines()`, `nl_register_engine()`, `nl_migrate_fit()`), 100 in total.
- **24 registered nonlinear model families**, including growth, dose-response, plateau, sorption, soil-water retention and physiological response functions.
- **48 vignettes**: 46 thematic and API documents, including five new Phase 11 interpretation tutorials, plus the English and Portuguese getting-started tutorials.
- **Fourteen frozen teaching datasets**, including six explicitly simulated Phase-E dynamic datasets for crop/fruit growth, soil water, fertility, physiology and irrigation.
- Publication-oriented plotting, tables, reports and audit trails.

## Scientific design principles

1. Preserve replication, cluster and experimental-unit information.
2. Separate nonlinear mean structure from residual distribution, variance and dependence.
3. Use likelihood-ratio tests only for genuinely nested models.
4. Treat starting values, convergence and identifiability as part of inference.
5. Quantify uncertainty for primary parameters, predictions and derived biological quantities.
6. Use established backends where they add validated numerical methodology; use transparent internal implementations where the algorithm can be audited directly.
7. Distinguish structural identifiability from practical/local identifiability.
8. Treat symbolic regression as hypothesis generation, never as automatic mechanistic truth.
9. Make sequential design decisions explicit and reproducible.
10. Record method choices, constraints and failed alternatives in the audit trail.

## Installation

### From GitHub (recommended)

```r
# Install remotes if not already installed
install.packages("remotes")

# Install from GitHub WITHOUT building vignettes (fast)
remotes::install_github("wep69/nlrFlow", build_vignettes = FALSE)

# Install from GitHub WITH vignettes (slower, requires Pandoc)
remotes::install_github("wep69/nlrFlow", build_vignettes = TRUE)
```

### Using pak (faster alternative)

```r
install.packages("pak")

# Without vignettes
pak::pak("wep69/nlrFlow")

# With vignettes (requires Pandoc)
pak::pak("wep69/nlrFlow", dependencies = TRUE)
```

### Verify installation

```r
library(nlrFlow)
packageVersion("nlrFlow")
```

## Quick start

```r
okra <- nl_data("okra_growth_means")
fits <- nl_fit_many(okra, "fruit_length", "day_after_flowering",
                    c("logistic", "gompertz", "richards"), engine = "nls")
nl_compare(fits)
best <- nl_select(fits)
nl_diagnose(best)
nl_derive(best)
nl_plot(best)
```

For formal inference on the okra case, use `okra_growth_raw` whenever the individual observations are relevant to the inferential target. The mean dataset is retained for descriptive and teaching demonstrations, not as a silent replacement for replication.

## Phase D: advanced inference and experimental learning

The 2026 expansion adds three complementary workflows.

### Advanced nonlinear inference

```r
# distribution-free prediction interval
cp <- nl_conformal(fit, newdata = newdata, alpha = 0.05)

# nonlinear errors-in-variables
eiv <- nl_measurement_error(...)

# global sensitivity
gsa <- nl_sensitivity(fun, bounds, method = "sobol")

# local optimal design
des <- nl_design(model_fun, theta, candidate_x, criterion = "D")
```

### Mechanistic uncertainty and dynamics

```r
# automatic differentiation / Laplace-ready model
ad <- nl_ad(objective, parameters)

# stochastic continuous-time model, optional ctsmTMB backend
ss <- nl_state_space(model, data)

# residual GP discrepancy diagnostic
gp <- nl_gp_discrepancy(fit, predictor = "x")
```

### Knowledge-guided equation discovery

```r
# optional PySR search: hypotheses only
sr <- nl_symbolic(data, response = "y", predictors = "x")

# validate known and candidate equations under the same workflow
disc <- nl_discover(data, "y", "x",
                    c("gompertz", "logistic", "richards"),
                    constraints = list(positive = TRUE))

# discriminate surviving models
cmp <- nl_discriminate(disc)

# choose a next measurement that maximizes predictive disagreement
next_x <- nl_sequential_discovery(cmp, candidate_x = seq(1, 25, by = 0.5))
```



## Phase E: Scientific Machine Learning, blocks 68–74

The optional SciML layer is intended for dynamic questions where a conventional nonlinear curve or deterministic ODE is insufficient.

```r
# inspect without installing or executing Julia
nl_sciml_info()
nl_sciml_setup(install = FALSE)

# Neural ODE specification for one fruit trajectory
fruit <- nl_data("sciml_fruit_growth")
fruit1 <- subset(fruit, fruit_id == unique(fruit_id)[1])
nod <- nl_neural_ode(
  fruit1, "day_after_set", "fruit_mass_g",
  c("temperature_C", "soil_water_rel"),
  dry_run = TRUE
)

# UDE: known fruit-growth term + learnable correction
ude <- nl_ude(
  fruit1, "day_after_set", "fruit_mass_g",
  c("temperature_C", "soil_water_rel"),
  template = "fruit_growth",
  known_parameters = c(r = 0.20, K = 200),
  weight_decay = 1e-6,
  dry_run = TRUE
)

# PINN / Richards-equation specification
soil <- nl_data("sciml_soil_water")
pinn <- nl_pinn(
  soil, "richards_1d", "day", "theta_cm3_cm3",
  depth = "depth_cm", covariates = c("rain_mm_d", "ET0_mm_d"),
  parameters = c(theta_r=.06, theta_s=.46, alpha=.035, n=1.55, Ks=8),
  dry_run = TRUE
)
```

After an executed UDE, the scientific-discovery cycle is:

```r
miss <- nl_missing_physics(ude_fit)
candidates <- nl_ude_discover(ude_fit,
                              predictors = c("temperature_C", "soil_water_rel"))
diag <- nl_sciml_diagnose(ude_fit)
next_times <- nl_dynamic_design(ude_fit, candidates = 0:100, n_points = 4)
```

`nl_ude_discover()` does not declare a discovered law. Symbolic expressions remain hypotheses until they pass the existing `nl_validate_candidate()`, `nl_discriminate()` and new-experiment checks.

### Julia/SciML setup

The core package remains usable without Julia. For blocks 68–74, install Julia separately, then from R:

```r
nl_sciml_setup(install = TRUE)
nl_sciml_available(check_packages = TRUE)
```

The dedicated project defaults to `~/.nlrFlow/julia`. A custom project can be selected with `Sys.setenv(NLRFLOW_JULIA_PROJECT = "...")`. Preserve the resulting Julia `Project.toml` and `Manifest.toml` with the local validation log for reproducibility.


## Teaching datasets

The source snapshot includes the original nonlinear-regression teaching datasets plus six frozen Phase-E SciML simulations: crop growth, fruit growth, soil-water profiles, dynamic soil-fertility/N data, plant-physiology dynamics and an irrigation horizon. Simulated datasets are explicitly identified in `inst/metadata/DATA_PROVENANCE.json`; they are teaching data, not empirical agronomic claims.

## Optional backends

Heavy or specialized engines remain in `Suggests`. Important additions are `RTMB`, `BayesRTMB`, `qrNLMM`, `ctsmTMB`, `DiceKriging` and `reticulate`/PySR. Their absence does not prevent base/core NLS workflows from loading. `nl_doctor()` and `nl_capabilities()` report availability.

## Publication output

`nl_plot()` supports both the original fitted-model objects and Phase-D diagnostic/design objects. `nl_save_plot()` exports vector PDF/SVG and high-resolution raster formats. `nl_table()` returns editable objects and can export CSV, XLSX, HTML, PDF, PNG, LaTeX, RTF and DOCX when optional rendering dependencies are installed.

## Validation status (development snapshot 0.12.0)

07B adds explicit mixed prediction targets and native fixed-effect covariance. See `VALIDATION_07B.md` and `inst/metadata/mixed_07B/MIXED_CONTRACT.md`. SAEM new-data prediction and mixed-model resampling remain pending. 07A adds restricted GNLS mean inference; see `VALIDATION_07A.md` and `inst/metadata/gnls_07A/GNLS_CONTRACT.md`. R integration remains NOT RUN.

The 01F.1–01F.7 corrections and 01F.8 integrated static audit are included. R, Julia, PySR, installation, examples, vignette rendering and R CMD build/check: **NOT RUN** for this version. Historical 0.3.0.9000 test/check results do not transfer to this snapshot. The 93 scientific exports and seven infrastructure exports remain available, but some methods deliberately reject unsupported inputs or backends. Availability is not scientific certification. See `REFERENCE_01G.md`, `VALIDATION_01G.md`, `VALIDATION.md` and the limitations in the individual phase reports. The original 43 vignettes still require the planned editorial overhaul; lexical example counts are not proof of three scientifically distinct executable examples.

## Phase 02 research freeze

0.3.2 is a documentation-only successor to 0.3.1. The analytical source, tests, datasets, vignettes and existing package bibliography are unchanged. See `RESEARCH_02H.md` and `inst/metadata/research_02H/`. Candidate references and protocols are not certified implementations.

## Phase 03A: explicit design declarations

`nl_audit(..., design = ...)` and `nl_fit(..., design = ...)` now accept explicit unit keys and treatment assignment. The contract is a declaration about input rows, not proof of randomization or a fitted error model. Declared fits permit point estimation and prediction; automatic inference and refits are conservatively blocked until dedicated adapters are implemented. Existing calls without `design` retain their legacy behavior and do not establish independence. See `inst/metadata/design_03A/DESIGN_CONTRACT.md`. R execution: NOT RUN.

### 03B sample contract

See `inst/metadata/sample_03B/SAMPLE_CONTRACT.md`. R runtime NOT RUN. Subset and unsupported backend mappings remain unknown; omitted rows are mapped only when native evidence agrees. Bayesian comparison is blocked pending phase 08.

### 03C backend execution contract

`nl_capabilities()` distinguishes dependency probes, implementation restrictions and scientific validation; unprobed Julia/Python runtimes and blocked methods are not marked available. `nl_doctor()$backend_registry` describes main backend identities. New selected fitted objects expose `backend_record`. Native convergence, candidate search and verified transport are not scientific validation. See `inst/metadata/backend_03C/BACKEND_CONTRACT.md`. R/Julia runtime NOT RUN.

### 03D cache and environment contract

See `inst/metadata/environment_03D/ENVIRONMENT_CONTRACT.md`. No automatic fit caching. Julia execution requires a local Project.toml and Manifest.toml pair; initial setup resolves dependencies once, not a certified lock. Existing locks are instantiated, not updated. R/Julia/PySR runtime NOT RUN.

## Object migration (03E)

Use `nl_migrate_fit()` after reading a trusted RDS. Only eligible 03C/03D built-in NLS fits can be migrated without refitting. Current fits are validated, not refitted. Older or unsupported legacy objects require an original-data refit. This is an architecture development reference, not a scientific release; R and Julia runtime NOT RUN. See `inst/metadata/migration_03E/MIGRATION_CONTRACT.md`.

### 04A model contracts

`nl_model_info()` includes dimensional parameter units, recommended scientific domains, enforcement status and 23 descriptive algebraic alternative parameterizations. The 04A record is historical. In 04B all registered families have scientific point checks and 11 RHS expressions are evaluated in more stable forms. These checks do not constrain optimizer iterations. See `inst/metadata/models_04B/MODEL_NUMERICS.md`. See `inst/metadata/models_04A/MODEL_CONTRACT.md`. R runtime NOT RUN.

### 04C initialization search

`nl_start()` provides opt-in adaptive, random, LHS, grid and variable-projection proposals. The default is a revised data-informed heuristic. These are not fitted objects, and the existing fit/refit engines are unchanged. See `inst/metadata/optimization_04C/START_SEARCH.md`. R runtime NOT RUN.

### 04D derived estimands

`nl_derive()` now provides explicit ED levels, critical-response roots, exact growth summaries, plateau onset, adaptive AUC and bounded agronomic/economic optimization for supported registered NLS families. Inspect `estimand_details` for multiple roots and maximizing intervals. See `inst/metadata/derived_04D/DERIVED_ESTIMANDS.md`. R runtime NOT RUN.

### Phase 04E numerical benchmark reference

Six official NIST StRD model-data fixtures are stored in `inst/benchmarks/04E`, separate from the teaching datasets. Independent Python references reproduced 23 of 24 attempted fits; the failed BoxBOD first LM start is retained. A native R comparator driver is provided in `tools/benchmark_04e.R`. Native R and external package comparisons NOT RUN. See `VALIDATION_04E.md` and `inst/metadata/benchmark_04E/BENCHMARK_PROTOCOL.md`.

## Phase 05C: conditional likelihood profiles and local curvature

Use `nl_identify(f, profile_grid=list(b=...))` for a one- or two-coefficient finite-grid LR profile and `nl_confint(f, "profile", profile_grid=list(b=...))` for bracketed, interpolated marginal endpoints. `nl_curvature(f, curvature_engine="local")` returns local relative RMS curvature for independent fixed-precision Gaussian NLS. No proof of global optimality, continuous confidence region, or coverage is provided. See `inst/metadata/inference_05C/PROFILE_CONTRACT.md`. R runtime NOT RUN.

## Phase 05E: frequentist reference simulations

Six fixed-design Michaelis-Menten scenarios with 300 replicates each; all independent Python fit and interval outcomes are retained in the documentation dossier. Source includes identical input/target fixtures, summaries and a native R replay driver. Native R tests, calibration and comparison are NOT RUN. Coverage is conditional on the specified data-generating process and numerical procedure; no general validity claim. See `inst/metadata/inference_05E/SIMULATION_PROTOCOL.md` and `VALIDATION_05E.md`.
