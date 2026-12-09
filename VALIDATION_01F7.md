# Local validation of 0.3.0.9007 (01F.7)

Status: lexical and independent arithmetic/byte checks performed; R, Julia and PySR execution not performed. This is a source snapshot, not an R-built release.

## Windows 11

1. Extract the source TAR.GZ into a short writable path (e.g. `C:/nlrflow/01F7`). Install R, matching Rtools, and package dependencies; use the existing LOCAL_VALIDATION.md instructions. Run from the parent of the extracted `nlrFlow` directory:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.3.0.9007.tar.gz
```

2. From an R session with devtools, testthat, jsonlite and digest installed, set the working directory to the source root:

```r
devtools::load_all('.')
testthat::test_file('tests/testthat/test-bridge-contract-01f7.R')
devtools::test()
```

3. Install Julia separately and ensure `Sys.which('julia')` points to the intended executable, or pass its explicit path. In a clean dedicated environment, run `nl_sciml_setup(install=TRUE)` and `nl_sciml_available(check_packages=TRUE)`. Keep Project.toml and Manifest.toml; the setup script does not pin dependency versions. Record Julia and R session versions.

4. First run the three shipped SciML dry-run examples, then run a small single-trajectory Neural ODE and a built-in UDE with `dry_run=FALSE`, and fixed-parameter PINNs for all three templates. Check `spec$output_dir`, `manifest`, `optimizer_status`, observed-value alignment and diagnostic outputs. Repeat with two invocations using the same parent output directory; confirm distinct run directories. Check failure on missing/tampered manifests, output CSVs and source `model.jls`. Confirm a failed solver or malformed outputs never return a successful fit. Use the same Julia environment for control; inspect integrated control and verify against an independent simulator. No control recommendation should be applied to real systems without independent validation.

5. Inverse PINN and generic UDE are deliberately blocked for execution; verify this (dry runs remain available). Neural training may return MaxIters but must be labeled exploratory. Confirm the Richards fixed-parameter `n=1.55` is not internally transformed; independently verify the hydraulic law, boundary fluxes and mass balance. Validate differentiation/AD and solver APIs on the actual installed versions. Current loss scaling is a magnitude-based heuristic, not an estimated observation-error model.

6. Install PySR in an explicitly selected Python environment, restart R and run a small deterministic serial candidate search with `nl_symbolic`. Verify `portable_equations` is plain R data, finite and nonempty, and `provenance` identifies the active Python and PySR versions. Export the candidate table separately (not the Python native object). Validate candidates on independent data; do not evaluate untrusted equation strings. A hash is an integrity check, not a signature or proof of provenance authenticity. Do not deserialize untrusted Julia artifacts.

Record every failure with full log, command and versions. Only successful executed tests may be counted as runtime validation. No runtime, scientific coverage or portability claims follow from the static checks.
