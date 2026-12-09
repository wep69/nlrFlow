# 07A local validation, Windows 11

Status: R native parser, R tests, nlme fits and Julia NOT RUN in the authoring environment. Use R >= 4.2 and current compatible nlme, testthat, digest, magrittr. Extract the source TAR.GZ to a new folder. Do not reuse GNLS objects from a previous version; refit from explicit complete data. Open R in the package root:

```r
install.packages(c("nlme", "testthat", "digest", "magrittr"))
install.packages(".", repos=NULL, type="source")
library(nlrFlow)
for (f in list.files("R", full.names=TRUE, pattern="[.]R$")) parse(f)
testthat::test_file("tests/testthat/test-gnls-contract-07a.R")
testthat::test_local(".")
sessionInfo()
```

Run tools/validate_release.R following its existing core/full invocation instructions. Archive console output, warnings, R and nlme versions; any failure blocks release. Reproduce Python with `python -B tools/reference_gnls_07a.py <separate_output_directory>` (NumPy, SciPy, pandas). Do not overwrite release manifest files. Compare numeric fixtures, not elapsed time. The Python benchmark does not validate the R adapter. Confirm estimated and fixed variance/correlation, residual order on interleaved groups, pointwise vs simultaneous CI, and rejection of unsupported operations. Add simulations of coverage with estimated nuisance parameters and varied group counts before scientific release.
