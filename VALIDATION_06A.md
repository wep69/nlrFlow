# Validation 06A, Windows 11

Status: native R and Julia NOT RUN in the development environment. Install R, Rtools matching R, and package dependencies listed in DESCRIPTION. Use an isolated local library, not a production installation. Extract the source snapshot into a working directory. From that directory, open PowerShell (adjust executable path if Rscript is not in PATH):

```powershell
Rscript -e "install.packages(c('remotes','testthat'))"
Rscript -e "remotes::install_deps('.', dependencies=TRUE)"
R CMD INSTALL .
Rscript -e "library(nlrFlow); stopifnot(as.character(packageVersion('nlrFlow'))=='0.6.0.9001'); testthat::test_file('tests/testthat/test-bootstrap-contract-06a.R', stop_on_failure=TRUE)"
Rscript -e "library(nlrFlow); testthat::test_dir('tests/testthat', stop_on_failure=TRUE)"
Rscript tools/validate_release.R
```

Read `tools/validate_release.R` for its core/full profiles and command-line options; a clean check and actual test execution are required, not a successful installation alone. Retain the output, failures, skips, sessionInfo, version and SHA-256 of the snapshot. Run the three worked examples in BOOTSTRAP_CONTRACT.md. Inspect acceptance, stored row identities, weight and response hashes, and warnings. Compare deterministic repetitions using the same RNG kind and R version; do not compare child fit IDs or timestamps for equality. Check failed replicates in the rare-predictor fixture; they must stay in the denominator. Test old v2 draw rejection and trusted RDS recovery. Repeat weighted and unweighted tests with optional nlsLM/multistart installed (not certified in this snapshot). Declared designs remain blocked.

Independent reference replay (Python 3 with NumPy and SciPy):

```powershell
python tools/validate_01g.py
python tools/validate_06a.py
python tools/reference_bootstrap_06a.py ../reference_06A
```

Run the exact manifest check before producing files inside the source tree, or write outputs outside it. The reference script is independent and uses bounded SciPy optimization; agreement is not proof of native R execution or statistical coverage. Report all warnings and failures; do not promote the snapshot to a release until the acceptance gates are satisfied.
