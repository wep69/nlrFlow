# 07B local validation (Windows 11)

R native parser, R tests, NLME, SAEM and Julia: NOT RUN in authoring environment. Extract the 0.7.0.9002 TAR.GZ to a new folder. R >=4.2 and compatible package versions required. Do not reuse legacy mixed objects. Open R in package root:

```r
install.packages(c("nlme","saemix","testthat","digest","magrittr"))
for (f in list.files("R",full.names=TRUE,pattern="[.]R$")) parse(f)
install.packages(".",repos=NULL,type="source")
library(nlrFlow)
testthat::test_file("tests/testthat/test-mixed-contract-07b.R")
Sys.setenv(NLRFLOW_RUN_SAEMIX="true")
testthat::test_file("tests/testthat/test-mixed-contract-07b.R")
testthat::test_local(".")
sessionInfo()
```

Use the existing tools/validate_release.R core/full invocation; capture every warning and failure. The optional native SAEM test is skipped unless NLRFLOW_RUN_SAEMIX=true and saemix installed. Check source ordering, fixed/random covariance names, native conditional predictions, marginal mean refinement, unknown group refusal and deliberate row/covariance tampering. Examine SAEM stored ppred/ypred/ipred/icpred, verify their availability and native data sequence; do not relax the contract merely to pass tests. Benchmark native NLME against the balanced/unbalanced reference fixtures (random additive amplitude, both Vmax/Km fitted). Compare ML likelihood and parameter estimates, report approximation differences rather than requiring identical general nonlinear likelihood. Use multiple SAEM seeds and trajectory diagnostics before accepting stochastic stability. No native backend results are provided here.

Reproduce independent references using Python with numpy, pandas, scipy:

```
python -B tools/reference_mixed_07b.py separate_output_directory
```

Do not overwrite source manifest entries. 218 independent numerical checks and 40 pilot datasets are not native R test results. Before publication, expand to multiple random effects, fixed-factor effects, multilevel designs, variable residual structure, coverage, convergence failures and validated new-group predictions.

For a four-attempt native replay (two data sets × direct nlme / nlrFlow), run from the extracted package root:

```
Rscript tools/benchmark_mixed_07b.R C:/nlrFlow-validation/07B-replay
```

The replay stores both successes and failures and exits nonzero on failures or warnings. A successful native return is not a convergence flag. Differences from the exact Gaussian likelihood are reported, not silently accepted as scientific validation.
