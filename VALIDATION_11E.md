# nlrFlow 0.11.0.9005: 11E validation contract

**Status:** source implementation and independent numerical references; native R, Julia, PySR, installation, examples, vignette rendering and R CMD check NOT RUN. Not a release certification.

## Changes

`nl_sciml_interpret()` is an additive postprocessor for executed Neural ODE, UDE and PINN results, including their sampled state/depth keys, temporal partitions, prediction metrics, baseline metrics when supplied, and native diagnostics. For UDE, check exact state/time keys, observed and fitted alignment within tolerances, and derivative closure (known + neural = total). Integrate signed and sampled absolute values by trapezoid within partitions. Report the ratio of neural absolute integral to combined absolute integrals and cancellation as one minus the ratio of total absolute integral to combined absolute integrals. Zero denominator and single-time partitions are undefined (NA). Seed comparisons require identical saved input and configuration except distinct seeds, and aligned sampled outputs. They are descriptive; environment equivalence and actual seed use are not independently verified. The function does not evaluate new covariates, refit models, train networks or parse symbolic expressions.

A derivative contribution along a fitted hybrid trajectory is not a counterfactual effect; cancellation can hide large opposing terms. The time-weighted ratio of integrals differs from the unweighted average of pointwise ratios. No cross-partition interval is integrated; gaps and between-grid sign changes can affect the approximation. No arbitrary importance threshold is imposed. Native diagnostic magnitudes retain their own units. RMSE is a row-based score within each state/partition, not an integrated or independent-trajectory score. No automatic dimensional analysis, feature importance, causal inference, uncertainty estimation, sensitivity through the neural solver, independent-trajectory generalization or stability of symbolic expressions is established.

## Independent references

From unpacked source, with Python 3, NumPy and SciPy installed:

```powershell
python tools/reference_11e.py
```

The script performs 60 checks with exact integral, RMSE and cancellation references. It writes three CSVs in `inst/metadata/validation_11E`. These are not results from R or Julia. For static checks, place the unchanged 11D archive outside the source tree and run:

```powershell
python tools/validate_11e.py C:/nlrFlow/nlrFlow_0.11.0.9004_11D_source_snapshot.tar.gz
```

## Windows 11 native validation

1. Verify SHA-256 in PowerShell with `Get-FileHash -Algorithm SHA256` and compare with the supplied checksum. Extract the tar.gz into a clean directory; the extracted `nlrFlow` directory is the source snapshot, not a binary installer. Do not overwrite previous snapshots.
2. Use R >= 4.2 with matching Rtools if compiled dependencies need building. Install dependencies as documented in `LOCAL_VALIDATION.md` and `VALIDATION_10G.md`. Install `testthat`, `digest`, `magrittr` and `pkgload` if absent.
3. From R in the unpacked package directory:

```r
pkgload::load_all(".")
testthat::test_file("tests/testthat/test-sciml-interpret-11e.R")
testthat::test_dir("tests/testthat")
```

4. Run the three manual examples with `example("nl_sciml_interpret", package="nlrFlow")` after installing the built package. The examples use synthetic output structures, not executed SciML fits. Run the real backend integration checks according to `VALIDATION_10G.md`, including the existing UDE and PINN contracts. For executed UDEs, compare per-state contribution closure, retained metrics and sampled-grid summaries; repeat with distinct seeds but identical input/configuration. Test Neural ODEs and both scalar and Richards PINNs. Record sessionInfo(), Julia environment/manifest, backend versions, optimizer statuses, raw logs and failed attempts. Retain existing 38 historical open items.
5. Run the normal package build and check from the parent of the extracted source directory with the appropriate R installation on PATH:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.11.0.9005.tar.gz
```

If needed, use the full path to R.exe on Windows. The development snapshot contains metadata and reference scripts; `R CMD build` creates the actual package archive. Review errors, warnings, notes, optional backend skips, and all vignette results before scientific acceptance. Do not interpret a skipped test as a pass.

## Methodological sources

- Rackauckas et al. (2020), Universal Differential Equations for Scientific Machine Learning, https://arxiv.org/abs/2001.04385.
- Current state and open problems in universal differential equations for systems biology (2025), https://doi.org/10.1038/s41540-025-00550-w.

The source-level changes do not close the scientific or native runtime gates of earlier phases.
