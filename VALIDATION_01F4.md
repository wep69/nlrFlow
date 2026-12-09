# 01F.4 predictive validation and comparable models (0.3.0.9004)

## Scope

The snapshot introduces group-aware K-fold validation (`group`, `fold_id`), shared folds in `nl_compare()` and `nl_select()`, out-of-fold predictions, global observation-weighted RMSE/MAE (each observation receives equal scoring weight), and explicit incomplete-fold status. Automatic starts from the registered NLS/nlsLM model catalogue are recomputed on training rows for newly fitted objects. Other starts, bounds, formula environments, preprocessing and model choices may contain information from held-out outcomes; they are not automatically audited. Group K-fold is not forward temporal validation; nested selection and forward validation are later tasks.

Split conformal uses the order statistic at rank ceiling((m+1)*(1-alpha)), returning infinity if rank exceeds m. Cluster conformal uses a maximum absolute residual per independent calibration cluster and targets simultaneous coverage within one new exchangeable cluster under the same observation protocol. Mondrian strata must be constant within each cluster, each stratum must be splittable, and insufficient stratum calibration gives unbounded intervals, not pooled substitution. Unknown prediction strata are rejected. `prespecified=TRUE` is an analyst declaration, not software proof of exchangeability or absence of leakage. Full-data fit eligibility itself can condition the procedure; unconditional nominal coverage has not been established for this wrapper. Predictions on original rows do not constitute independent coverage evaluation.

Information criteria require aligned ordered data, confirmed convergence and a common Gaussian fixed-effect NLS likelihood with identical positive weights. Other likelihood families are not supported by this comparison adapter. AICc uses likelihood degrees of freedom including residual scale. No partial selection across the supplied retained candidates. Failed initial fits omitted by `nl_fit_many()` remain outside the retained set, so review its `failures` field. `nl_lrt(...,test="F")` and `test="LRT"` are approximate nonlinear F and asymptotic likelihood-ratio tests, respectively. Nesting/regularity must be established by the analyst; the function checks necessary conditions only. Finite explicit bounds, unequal weights, self-comparison and reversed fit dimensions are blocked. Multi-model `anova.nlrfit()` directs users to `nl_lrt()`.

## Local validation

From the extracted package directory, run all Python gates under `tools/` (static_validate, check_example_coverage, check_generated_rd_examples, check_roxygen_params, validate_phase_e_integrity, validate_01f1 through validate_01f4). In R with suggested dependencies installed:

```r
install.packages(c("testthat", "digest", "magrittr", "minpack.lm"))
# Run from the parent directory containing nlrFlow:
install.packages("nlrFlow", repos = NULL, type = "source")
library(nlrFlow)
testthat::test_file("nlrFlow/tests/testthat/test-validation-01f4.R")
testthat::test_dir("nlrFlow/tests/testthat")
sessionInfo()
```

Then `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.3.0.9004.tar.gz`. Install the remaining suggested dependencies before comprehensive tests/check. Confirm calibration by repeated simulation on fresh independent observations and clusters (including varying cluster sizes); report failure rates, empirical coverage and interval width, including infinite intervals. Freeze scenarios before claiming coverage. Execute prior regression suites, examples and vignette builds. No R or Julia execution has been performed here.
