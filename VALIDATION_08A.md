# nlrFlow 0.8.0.9001 / 08A validation (Windows 11)

**Scope:** source development, not a certified release. Native R NOT RUN. In this environment no R or Rscript is available. The Python script was run and its 53 checks passed (27 pointwise density identities including nine identity-map controls, 14 finite-difference Jacobians, six normalization/moment integrals and six conjugate posterior moment checks). These are independent mathematical references, not execution of the R implementation. No historical issue is closed.

## 1. Extract and verify

The supplied TAR.GZ is a source snapshot, not an R binary. In PowerShell:

```powershell
Get-FileHash .\nlrFlow_0.8.0.9001_08A_source_snapshot.tar.gz -Algorithm SHA256
tar -xzf .\nlrFlow_0.8.0.9001_08A_source_snapshot.tar.gz
cd nlrFlow
```

Compare the hash with the companion SHA256SUMS file. Use R >= 4.2 with compatible Rtools. Install dependencies (including `testthat`, `brms`, `posterior`, `roxygen2`, `rmarkdown`, `knitr`), and configure CmdStan/RStan according to their own documentation. Use a fresh library and record versions. Run `cmdstanr::check_cmdstan_toolchain()` and `cmdstanr::cmdstan_version()` if choosing CmdStan; setup is external to nlrFlow. Do not infer runtime compatibility from static checks.

## 2. Native tests and independent reference

From the extracted root, with Rscript available in PATH:

```powershell
python tools/reference_bayes_08a.py
R CMD INSTALL .
Rscript -e 'testthat::test_file("tests/testthat/test-bayes-prior-contract-08a.R")'
Rscript tools/benchmark_bayes_08a.R C:/nlrFlow-validation/08A-conjugate cmdstanr
```

Python requires NumPy/SciPy. The native test includes a brms prior resolver check that needs no Stan compilation. Do not interpret skipped tests as passed. The optional replay uses three normal-normal scenarios with known residual sigma and four chains; examine every saved error, prior table and sampler diagnostic. Compare Monte Carlo error and chain mixing before claiming agreement in posterior mean/variance. This benchmark is an anchor, not a nonlinear MCMC certification. For nonlinear examples, run the three complete examples in `?nl_bayes` individually, after examining prior predictive distributions using the native `brms::brm(..., sample_prior="only")` route. Record plausible physical ranges and sensitivity to alternative priors.

## 3. Contract and release gates

- `nl_bayes` now accepts omitted/NULL prior only with `require_prior=FALSE`; a nonempty explicit declaration is not proof of full coverage, propriety or identifiability. Audit retains native tables and flags explicit flat labels and blank rows separately; blanks may be placeholders. Inspect preflight/fitted table differences.
- Only fresh, nonempty posterior-intended native fits are wrapped. Prior-only fits and cached/reused fits are rejected. Named forwarded arguments are required. Advanced native custom code and formula-embedded priors can need additional review; no general proper-prior proof. Older saved fits do not acquire the new audit retrospectively; refit to obtain it.
- Scalar reference covers identity, exp and finite scaled logistic maps; saturation/overflow is rejected. No Jacobian is inserted into brms or RTMB. Joint, ordered, simplex and coupled transformations require dedicated treatment.
- Prior predictive checks are user-run; posterior diagnostics and PPC are 08B, PSIS-LOO identity 08C, approximation 08D and SBC 08E.
- Regenerate Rd with `roxygen2::roxygenise()` and compare namespace and examples. Run `Rscript tools/validate_release.R . full C:/nlrFlow-validation/08A-full` and all historical gates. Rendering, backend replay, full tests and `R CMD check` remain pending.

Sources consulted: https://paulbuerkner.com/brms/reference/validate_prior.html ; https://paulbuerkner.com/brms/reference/prior_summary.brmsfit.html ; https://mc-stan.org/docs/stan-users-guide/reparameterization.html .
