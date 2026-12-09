# Local validation of nlrFlow 0.4.0.9004 (04D)

R and Julia runtime NOT RUN. Use a fresh extraction on Windows 11 and separate library from earlier versions. Install R (>=4.2) and matching Rtools if dependencies require compilation. In PowerShell with Python (NumPy, SciPy) and R on PATH:

```powershell
cd C:\nlrflow\nlrFlow
python -B tools/validate_01g.py
python -B tools/validate_04d.py C:\nlrflow\04D-reference
Rscript -e "install.packages(c('digest','magrittr','testthat','minpack.lm'))"
R.exe CMD INSTALL .
Rscript -e "library(nlrFlow); testthat::test_file('tests/testthat/test-derived-estimands-04d.R',stop_on_failure=TRUE,stop_on_warning=TRUE)"
Rscript -e "library(nlrFlow); testthat::test_dir('tests/testthat',stop_on_failure=TRUE,stop_on_warning=TRUE)"
Rscript tools/validate_release.R
```

Install the full optional dependency profile if evaluating all methods. The snapshot is not an R CMD build artifact. Record sessionInfo(), package versions, command outputs, failed and skipped tests, errors and warnings; see validate_release.R for the core/full gate. Inspect all `estimand_details` statuses and support, verify price unit compatibility, compare roots and intervals to the mathematical examples, and check bootstrap denominators. Do not treat a successful import or Python reference as R validation. Future phase 04E will address NIST and independent R package comparisons. No claims of scientific certification until native tests and calibration are executed.
