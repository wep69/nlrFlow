> Current development snapshot: 0.12.0.9004 (12D); see `VALIDATION_12D.md` and `inst/metadata/editorial_12D/vignette_revision_inventory.csv`. Seven introductory teaching vignettes revised; length targets and native rendering remain pending. Earlier records below are historical.

> Current development snapshot: 0.12.0.9001 (12A); see `VALIDATION_12A.md` and `inst/metadata/editorial_12A/EDITORIAL_PLAN.md`. Editorial inventory complete; native execution and scientific acceptance remain pending. Earlier version notices and records below are historical.

> Current development snapshot 0.12.0 (11G): see `VALIDATION_11G.md`. Native runtime NOT RUN. Inventory: 100 exports, 93 scientific, 7 infrastructure, 74 blocks. Earlier records are historical.

> Current development snapshot 0.11.0.9006 (11F): see `VALIDATION_11F.md`. Native runtime NOT RUN. Current inventory: 100 exports, 93 scientific, 7 infrastructure, 74 blocks. Earlier records below are historical.

> Current development snapshot 0.11.0.9004 (11D): see `VALIDATION_11D.md`. Native runtime NOT RUN. Current inventory: 99 exports, 92 scientific, 7 infrastructure, 74 blocks. Earlier records below are historical.

> Current development snapshot 0.11.0.9002 (11B): see `VALIDATION_11B.md`. Native runtime NOT RUN. Historical records below are retained.

> Current 0.7.0.9002 snapshot: see `VALIDATION_07B.md`. Runtime NOT RUN.

> Current 0.7.0 snapshot: see `VALIDATION_06E.md`. Runtime NOT RUN.
> Current 0.6.0 snapshot: see `VALIDATION_05E.md`. Runtime NOT RUN.

> Historical 0.5.0.9004 snapshot: see `VALIDATION_05D.md`. Runtime NOT RUN.

> Historical 0.5.0.9003 snapshot: see `VALIDATION_05C.md`. Runtime NOT RUN.

> Current 0.5.0.9001 snapshot: see `VALIDATION_05A.md`. Runtime NOT RUN. Historical records retained.

> Current 0.5.0 snapshot: see `VALIDATION_04E.md`. Runtime NOT RUN. Historical records retained.

> Current 0.4.0.9004 snapshot: see `VALIDATION_04D.md`. Runtime NOT RUN. Historical records retained.

> Current 0.4.0.9001 snapshot: see `VALIDATION_04A.md`. Runtime NOT RUN. Historical records retained.

> Historical records below are retained for traceability. For the current 0.4.0 snapshot, see `VALIDATION_03E.md` and `inst/metadata/migration_03E/MIGRATION_CONTRACT.md`. Runtime NOT RUN.

# Current reference: 0.3.1 (01G)

Use `REFERENCE_01G.md` and `VALIDATION_01G.md` first. The following reports are retained as historical evidence only.

# Current development snapshot: 0.3.0.9008 (01F.8)

Integrated static audit only. R, Julia, PySR, installation, examples, rendered vignettes and R CMD build/check are NOT RUN. See VALIDATION_01F8.md. All sections below are historical reports for the stated versions, not results for 0.3.0.9008.

# Development validation status: 0.3.0.9006 (01F.6)

R and Julia execution pending. See VALIDATION_01F6.md for new checks and limitations.

# Development validation status: 0.3.0.9005 (01F.5)

Ten Python source verification scripts passed, including 19 new lexical gates. Nine new R scenarios are prepared but not run. R and Julia runtime and R CMD build/check remain pending. See VALIDATION_01F5.md.

# Development validation status: 0.3.0.9004 (01F.4)

Nine Python scripts passed, including 19 new source gates and 14 independent numerical reference checks. Twelve new R testthat scenarios are prepared, not run. See VALIDATION_01F4.md. R and Julia runtime, R CMD build/check and empirical calibration remain pending. Earlier reports below are historical.

# Development validation status: 0.3.0.9003 (01F.3)

See VALIDATION_01F3.md. R and Julia runtime tests remain pending.

# Development validation status: 0.3.0.9002 (01F.2)

Seven Python verification scripts passed, including nine new source checks and eighteen independent mathematical reference checks. These checks do not execute R. Ten new testthat scenarios are prepared but NOT RUN. R, Rscript and Julia are unavailable. R CMD build and R CMD check remain pending. See VALIDATION_01F2.md for scope and local commands. Previous reports below are historical.

# Development validation status: 0.3.0.9001 (01F.1)

The five source gates are rerun for this snapshot. R, Rscript and Julia are unavailable in the construction environment; no R or Julia runtime tests, build or check have been performed. See `tools/validate_01f1.py` and `tests/testthat/test-fit-specification-01f1.R`. The prior release validation report follows as historical context only.

# nlrFlow Validation Status

Version: **0.3.0.9000**  
Date: **2026-08-17**

## Validated in the construction environment

Source-level gates verify:

1. every `NAMESPACE` export has a source definition;
2. every public formal argument is documented by roxygen;
3. every exported function has at least three documented/example calls;
4. every public function appears in the vignette-call coverage matrix;
5. conservative Rd topics can be materialized from the source;
6. block mapping is continuous through block 74;
7. teaching-data rows and SHA-256 hashes are inventoried;
8. BibTeX/RIS/CSV reference ledgers are synchronized;
9. Phase-E Julia setup/runner files are present and their public specifications can be inspected without execution;
10. the Phase-E cross-file integrity gate checks 74 blocks, 83 scientific exports (plus 6 infrastructure exports), 43 vignettes, 14 datasets, 28 synchronized references and required Julia safeguards.

Current source gate target: **83/83 exported scientific functions**. `tools/validate_phase_e_integrity.py`, `tools/static_validate.py`, `tools/check_example_coverage.py` and `tools/check_generated_rd_examples.py` all report **PASS**. The infrastructure exports (`%>%`, `nl_wizard()`, `nl_cache_clear()`, `nl_cache_info()`, `nl_list_engines()`, `nl_register_engine()`) are listed in `tools/infrastructure_exports.py` and excluded from the scientific-function counts.

## New Phase-E static/integration checks

`tests/testthat/test-phase-e-sciml.R` covers the source contract for:

- blocks 68–74 in `nl_sciml_info()`;
- non-invasive Julia setup;
- six finite teaching datasets;
- Neural ODE, UDE and PINN dry-run specifications;
- UDE input validation;
- Richards hydraulic-parameter validation;
- missing-physics contribution calculations;
- UDE symbolic-discovery specification;
- SciML diagnostic flags;
- dynamic-design spacing, irregular candidate calendars, ensemble-uncertainty requirements and long-form Richards predictions;
- bounded dynamic-control specifications, full-horizon checks and time-integrated input accounting;
- reproducibility-focused symbolic specifications (seed, serial mode and deterministic bookkeeping).

These tests are present but **have not been executed in R in this environment**.

## Not validated here

Neither R/Rscript nor Julia is installed in the construction environment. Therefore no claim is made of:

- successful R installation or `R CMD check`;
- execution of Julia/SciML packages;
- numerical convergence of Neural ODE/UDE/PINN examples;
- agreement with independent ODE/Richards solutions;
- successful differentiation/adjoint gradients on the local toolchain;
- successful SymbolicRegression.jl searches;
- numerical optimal-control solutions;
- rendering of all 43 vignettes;
- CRAN-ready status.

## Release-blocking SciML validation

Before Phase E is described as numerically certified, a clean local machine must verify:

1. Julia project creation and import of the exact packages listed by `nl_sciml_setup()`;
2. preservation of `Project.toml`, `Manifest.toml`, Julia version and R `sessionInfo()`;
3. Neural ODE recovery on known synthetic dynamics and stability across seeds;
4. UDE ablation: mechanistic only vs UDE vs fully neural derivative;
5. known missing-term recovery before symbolic compression;
6. Richards PINN comparison with an independent numerical Richards solver;
7. parameter recovery and physics residuals under noise/sparsity scenarios;
8. symbolic candidate recovery under a frozen operator/search space;
9. dynamic-design improvement after actually collecting/simulating the suggested point and refitting;
10. control schedule feasibility and comparison with no-control/fixed-control baselines;
11. publication figure/table generation for every Phase-E class;
12. all 43 vignettes, all examples, testthat, `R CMD build` and `R CMD check --as-cran`.

See `LOCAL_VALIDATION.md` and `SCIML_BACKEND.md`.
