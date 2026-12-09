# nlrFlow 0.11.0 | 10G SciML consolidation

Development source snapshot, not a certified release. Native R NOT RUN; Julia NOT RUN. The 38 historical backlog entries remain OPEN. The seven blocks 68–74 remain scientifically PENDING; see `inst/metadata/validation_10G/10G_block_acceptance.csv`.

## Source changes

The setup and import probe share the R dependency inventory (18 direct packages); setup defaults to the configured `NLRFLOW_JULIA_PROJECT`. The import probe takes the cooperative environment lock and releases it on normal termination; timeout or ambiguous launch failure retains it. Execution now checks native Julia version/thread/package-version evidence, archives the exact runner, and checks the runner copy and selected launcher SHA-256 before and after execution. Existing manifest/output checks remain in place. These checks do not prove installed package source or binary integrity, API compatibility, solver accuracy or scientific calibration. Juliaup launchers may select a different binary. Mutable path dependencies and external libraries/depot preferences are not independently hashed; avoid path dependencies and archive the actual environment. No certified Manifest is supplied. No new Julia code or AD engine was introduced. Previous compatible runner artifacts retain the same runner hash, but native compatibility must be established.

References: https://pkgdocs.julialang.org/v1/toml-files/ ; https://pkgdocs.julialang.org/v1/managing-packages/ ; https://docs.julialang.org/en/v1/manual/code-loading/ .

## Independent replay

From extracted package root, in a Python environment with NumPy and SciPy:

```powershell
python tools/replay_sciml_10g.py
```

The six independent references were rerun in a separate directory: 68, 56, 27, 43, 29 and 40 checks, respectively; total 263/263. Raw replay CSVs and stdout logs, version information and hashes are in `inst/metadata/validation_10G/`. Original phase evidence is retained. These checks exercise Python reference implementations, not the corresponding R or Julia code.

## Windows 11 native validation

1. Verify the supplied SHA-256 using `Get-FileHash -Algorithm SHA256 .\nlrFlow_0.11.0_10G_source_snapshot.tar.gz`. Extract into a clean directory using `tar -xzf` or 7-Zip. Install R, matching Rtools, Julia and Python independently. See OFFLINE_INSTALL.md and SCIML_BACKEND.md. Install required R packages using `remotes::install_deps("nlrFlow", dependencies=TRUE)` from the parent directory, plus pkgload, testthat, devtools and roxygen2. Preserve logs outside the source tree.
2. Configure the Julia path explicitly, preferably an absolute path to the real executable rather than a launcher. In R, `Sys.setenv(JULIA="C:/path/to/julia.exe", NLRFLOW_JULIA_PROJECT="D:/nlrFlow/julia")` (replace paths). Run `pkgload::load_all("nlrFlow")`, `nl_sciml_setup(FALSE)` and inspect output. Explicitly authorize package installation by calling `nl_sciml_setup(TRUE)`; inspect the installed flag and run `nl_sciml_available(check_packages=TRUE)`. Do not delete `.nlrflow-env-lock` until confirming no process is using the environment. Archive Project.toml, Manifest.toml, LocalPreferences.toml if present, exact Julia version, hardware, BLAS, compiler/runtime information and sessionInfo. A first resolution is not a prevalidated environment.
3. Persist these environment settings in the PowerShell session before invoking Rscript. From the extracted `nlrFlow` root:

```powershell
Rscript tools/validate_sciml_10g.R core 2>&1 | Tee-Object ../10G-core.log
if ($LASTEXITCODE -ne 0) { throw 'Core validation failed' }
Rscript tools/validate_sciml_10g.R julia 2>&1 | Tee-Object ../10G-julia.log
if ($LASTEXITCODE -ne 0) { throw 'Julia validation failed' }
```

The Julia profile includes the core tests again, forward ODE benchmarks, neural/PINN smoke tests, symbolic and fixed control smoke tests. Review skips; absence of an error is not scientific validation. Preserve actual run directories with manifest, runner-evidence.jl, logs and environment files (copy from temporary directories before ending the R session or configure persistent `output_dir` when executing individual examples). For the detailed free-control and PySR checks follow VALIDATION_10F.md and VALIDATION_10E.md; complete the acceptance checks in each of VALIDATION_10A.md through VALIDATION_10F.md. Use a dedicated trusted project; never deserialize foreign model artifacts.
4. From the parent directory run `Rscript nlrFlow/tools/validate_release.R nlrFlow core validation-core-0110` and then the `full` profile with a new output directory. Review all errors, warnings, notes, skips, examples and vignette renders; optionally install from the actual R CMD build output (not the development snapshot). A successful build does not certify science.

## Gates still open

Direct differentiation through Julia solvers and adjoints are present as backend calls, not validated against independent sensitivities. R forward sensitivities remain restricted to smooth deterministic systems. Generic custom UDE and inverse PINN remain disabled. Independent trajectory validation, spatial convergence of Richards, dimensional symbolic search, repeated-seed recovery, global experimental design, stochastic control and aggregate/path constraints remain pending. No historical acceptance item was closed. The next development phase is 11 (scientific interpretation); native acceptance remains a mandatory later gate.
