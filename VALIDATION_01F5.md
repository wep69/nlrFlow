# 01F.5: object and engine contracts (0.3.0.9005)

## Local validation (Windows 11)
Extract the source snapshot in a new directory. In R 4.2 or newer, with package dependencies installed, run:

```r
install.packages(c("digest", "magrittr", "testthat", "minpack.lm", "pkgload"))
pkgload::load_all("nlrFlow")
testthat::test_file("nlrFlow/tests/testthat/test-object-contract-01f5.R")
testthat::test_dir("nlrFlow/tests/testthat")
```

From PowerShell in the parent directory, with R on PATH:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.3.0.9005.tar.gz
```

Install all Suggested packages and the optional Julia/Python environments before attempting comprehensive validation. Run all Python gates in `tools/` individually; their pass status is lexical and is not evidence of R execution. Record R version, package versions, warnings, failures and skipped tests. Validate RDS round trips in a fresh R session; closures and foreign handles may not be portable. The sample contract only supports complete, recorded fixed-effect NLS fits. Verify row order on representative datasets and test explicit omissions, custom adapters and named rows. No runtime tests were run during construction.
