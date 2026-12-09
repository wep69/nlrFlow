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

Current snapshot: 100 exports (93 scientific and 7 infrastructure), 74 blocks. The earlier inventory and validation results below are historical, not current certification.

> **Historical baseline (0.3.0.9000).** Not an acceptance report for 0.3.1. See REFERENCE_01G.md and VALIDATION_01G.md for current status.

# nlrFlow 0.3.0.9000 Implementation Summary

Implementation date: **2026-08-17**.

## Integrated scope

- **74 scientific blocks**: original 1–44, Phase D1 45–63, Phase D2 64–67 and Phase E 68–74.
- **83 exported scientific functions**, plus 6 infrastructure exports (`%>%`, `nl_wizard()`, `nl_cache_clear()`, `nl_cache_info()`, `nl_list_engines()`, `nl_register_engine()`), 89 in total.
- **24 registered nonlinear model families** plus dynamic/custom-likelihood/SciML adapters.
- **43 vignettes**: 41 numbered scientific documents, including 11 Phase-E practical-cycle documents, plus the English and Portuguese getting-started tutorials.
- **14 frozen teaching datasets**: eight prior datasets plus six Phase-E simulations.
- **28 synchronized bibliographic records** after the Phase-E literature update.

## Phase E, blocks 68–74

### Block 68 — Neural ODE

`nl_neural_ode()` creates continuous-time neural derivative models for one or multiple states with linearly interpolated time-varying covariates. The optional Julia backend uses Lux, OrdinaryDiffEq, SciMLSensitivity and Optimization. The object retains predictions, training history and a serialized model for downstream design/control.

### Block 69 — Universal Differential Equation

`nl_ude()` combines an explicit known derivative with a regularized neural correction. Built-in agronomic templates cover radiation-use-efficiency crop growth, fruit growth, nitrogen uptake and soil-carbon turnover. Custom Julia RHS expressions are also supported. `weight_decay` protects against an unnecessarily dominant neural correction.

### Block 70 — PINN

`nl_pinn()` provides simple ODE PINNs and a dedicated 1-D Richards soil-water adapter using NeuralPDE. The Richards workflow carries `theta_r`, `theta_s`, `alpha`, `n` and `Ks`, constructs depth states, consumes rainfall/irrigation and ET-like forcing when present, and returns a depth × time field and physical-residual diagnostic.

### Block 71 — missing process representation

`nl_missing_physics()` summarizes known, neural and total UDE derivative contributions. The decomposition is evaluated along the **fitted dynamic trajectory**, and high neural fractions are flags for model revision or experimental investigation, not automatic biological labels.

### Block 72 — UDE symbolic discovery

`nl_ude_discover()` passes the learned correction and selected predictors to SymbolicRegression.jl, returning complexity/loss/equation candidates. The default search is serial and deterministic, and the Julia RNG is seeded from the R-side `seed`; users can explicitly request faster stochastic multithreading. Existing validation/discrimination tools remain mandatory before scientific interpretation.

### Block 73 — SciML diagnostics

`nl_sciml_diagnose()` summarizes fit error, physics loss where available, neural contribution and optional seed-to-seed stability. Phase-E vignettes show repeated-seed and ablation workflows.

### Block 74 — dynamic design and control

`nl_dynamic_design()` selects informative observation times or Richards-profile depths by spacing-aware curvature, ensemble uncertainty or competing-model disagreement. `nl_control()` builds a bounded piecewise control problem from an executed Neural ODE/UDE, integrates the input penalty over time, validates the fitted control horizon and is demonstrated for irrigation/fertigation-like experimental schedules.

## Agronomic examples added

The new frozen simulations and vignettes cover:

- crop biomass under genotype × water regime;
- individual fruit growth;
- depth-resolved soil water and Richards-equation PINNs;
- soil mineral N, plant N and biomass dynamics;
- photosynthesis/stomatal dynamics under water treatments;
- irrigation/control horizons;
- soil-carbon UDEs as an emerging/preprint use case;
- UDE → missing physics → symbolic candidate → next experiment.

## Publication output integration

`nl_plot()` and `nl_table()` now route Phase-E classes to dedicated outputs: observed/predicted dynamic trajectories, soil-water depth × time maps, known/neural UDE decomposition, symbolic error–complexity fronts, SciML diagnostics, dynamic-design scores and control schedules. `nl_report()` creates a compact Markdown interpretation scaffold.

## Reproducibility policy

- Julia is optional and isolated in a dedicated project (`~/.nlrFlow/julia` by default).
- The runner is launched with that project explicitly.
- A custom environment is selected with `NLRFLOW_JULIA_PROJECT`.
- Six Phase-E datasets are frozen simulations with seed `20260817` and are labelled non-empirical.
- `dry_run=TRUE` exposes complete backend specifications without requiring Julia.

## Runtime limitation

R/Rscript and Julia are unavailable in the construction environment. Consequently, this source snapshot is **not represented as having passed numerical SciML backend certification, vignette execution, or `R CMD check --as-cran`**. Static gates and manual API checks are reported separately in `VALIDATION.md`; executable acceptance tests are in `LOCAL_VALIDATION.md`.
