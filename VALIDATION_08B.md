# nlrFlow 0.8.0.9002 / 08B validation (Windows 11)

**Scope:** development snapshot, not a certified release. Native R NOT RUN. Python/SciPy executed 28 independent checks: 20 E-BFMI ratio/invariance checks across five energy scenarios and eight rank-normalized folded split R-hat invariance checks across four scenarios. Three extra qualitative R-hat assertions (IID below 1.01, location and scale shifts above 1.01) are included in the Python script but not counted in the 28-row ledger. No native ESS, MCSE, PPC or NUTS backend validation is claimed. No historical backlog closure.

## 1. Verify and install

PowerShell in the download directory:

```powershell
Get-FileHash .\nlrFlow_0.8.0.9002_08B_source_snapshot.tar.gz -Algorithm SHA256
tar -xzf .\nlrFlow_0.8.0.9002_08B_source_snapshot.tar.gz
cd nlrFlow
```

Compare the checksum with the companion SHA256SUMS. Use R >= 4.2 and matching Rtools, a fresh library, dependencies from DESCRIPTION, including posterior (new explicit Suggests), brms, testthat, ggplot2 and Stan backend. Configure CmdStan or RStan separately and verify the toolchain. Python reference needs numpy/scipy.

```powershell
python tools/reference_bayes_08b.py
python tools/check_roxygen_params.py
python tools/check_generated_rd_examples.py
R CMD INSTALL .
Rscript -e 'library(nlrFlow); testthat::test_file("tests/testthat/test-bayes-diagnostic-contract-08b.R")'
Rscript tools/benchmark_bayes_08b.R C:/nlrFlow-validation/08B-nuts cmdstanr
```

The R fixture test checks the rank-normalized split/folded R-hat references (even draws), qualitative ESS and MCSE, per-chain energy, ordering, missing/duplicate sampler rows, screen states and RNG restoration. A skip is not a pass. The benchmark fits a simulated nonlinear saturating curve, saves diagnostic tables and native PPC graphics. Inspect actual results, warnings, trace/density plots, convergence, scientific plausibility and MCSE relative to units; do not expect an unconditional pass. Repeat with rstan where supported. The brms control adapter must expose the actual tree-depth limit; otherwise status is incomplete. Verify chain and iteration keys against native sampler output, including thinned fits. Prefer unthinned sampling; E-BFMI is calculated on consecutive retained energy values, so thinning weakens interpretation. Verify sampler divergence totals and E-BFMI versus Stan diagnostics, including missing energy, constant quantities and bad chains.

## 2. Scientific interpretation

Defaults: R-hat > 1.01, bulk or tail ESS < 400 total, any divergence or E-BFMI < 0.3 are failure flags. Fewer than four chains and tree-depth hits are efficiency/evidence warnings; a single chain or missing diagnostic fields is incomplete (unless a known failure already exists). Unknown diagnostics are not silently removed in headline extrema; fail takes precedence over incomplete, then warning, then pass. `parameters` and `chains` preserve detailed evidence. Legacy relative ESS is descriptive only. `nl_bayes_diagnose` requires an identified sampling algorithm; old fits without identity should be refitted. ADVI/Laplace/ABC are reserved for 08D. MCSE is per parameter, not aggregated across units. All flags are screening conventions and do not certify the posterior. Constant generated quantities may cause incomplete results; inspect them, do not discard silently.

`nl_ppcheck` retains the native plotting interface, with optional seed restoration. Choose multiple discrepancies, grouped checks and appropriate response types. With `prefix="ppd"` the native plot shows the predictive distribution without observed data, not a PPC. No numerical row-wise calibration or automatic PPC pass is claimed. For three applications use the complete fit examples in `?nl_bayes`, then the diagnostic and PPC examples in the updated manuals. `nl_table` adds sampling_screen and ppc_status columns while retaining numeric values. Older diagnostics are labeled legacy/not assessed. Reports no longer claim no sampler warning when evidence is incomplete. No fit object's status is mutated by diagnosing it.

## 3. Full release gate

Regenerate documentation using roxygen2 and compare manually synchronized Rd; rerun all historical tests, optional backend checks and vignette rendering. Execute `Rscript tools/validate_release.R . full C:/nlrFlow-validation/08B-full`, followed by R CMD build/check. All runtime gates remain open. Sources: https://mc-stan.org/learn-stan/diagnostics-warnings.html ; https://mc-stan.org/posterior/reference/diagnostics.html ; https://paulbuerkner.com/brms/reference/control_params.html ; https://paulbuerkner.com/brms/reference/diagnostic-quantities.html ; https://paulbuerkner.com/brms/reference/pp_check.brmsfit.html .
