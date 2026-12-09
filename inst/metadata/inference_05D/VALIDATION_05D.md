# Windows 11 | 05D validation

1. Verify archive SHA256 via PowerShell Get-FileHash; extract separately. Install compatible R/Rtools and declared dependencies, devtools and testthat.
2. `devtools::load_all("C:/nlrflow/nlrFlow")`; `testthat::test_file("C:/nlrflow/nlrFlow/tests/testthat/test-prediction-contract-05d.R")`; `devtools::test("C:/nlrflow/nlrFlow")`. Record sessionInfo, warnings, errors and skips, no skip counts as pass.
3. Verify mean/prediction variances manually on a regular NLS fit; compare seven covariance options, Bonferroni/Scheffe, log mean, weighted prediction and explicit HC future variance. Exercise invalid weights, clustered prediction, extrapolation, bootstrap and seed preservation. Test smooth ED/AUC propagation and rejected nonregular estimands. Test prior examples and benchmark driver. No coverage certification until 05E and native validation.
4. `python tools/reference_prediction_05d.py C:/nlrflow/reference05d` (NumPy/SciPy/Statsmodels); `python tools/validate_05d.py <05C-TAR.GZ>`; run R CMD build/check and `Rscript tools/validate_release.R` according to existing release protocol. R/Julia not available in authoring environment.
