# nlrFlow 0.10.0 — 09E validation on Windows 11

Status: source development; Native R NOT RUN. All 38 historical backlog items remain open. The phase 09 source cycle ends here; release certification is not implied.

## Decision contract

`nl_decision` takes a strictly increasing nonnegative finite dose grid and a matrix of coherent joint yield scenarios. Positive scenario weights are normalized; named vectors must match the column order. Prices and marginal nutrient costs can vary jointly with yield. A common additional cost or aligned cost matrix can be provided. The technical optimum maximizes expected yield within physical feasibility; economic and risk decisions respect joint threshold feasibility. The lower-tail mean uses fractional discrete probability atoms, not the mean of all values below an empirical quantile. Minimax regret uses the scenario oracle restricted to physical feasibility, before chance constraints. All ties are retained; only the selected objective uses optional absolute tolerance. No eligible dose returns an explicit status. The finite grid is not a global continuous optimization; `nl_derive` remains available for the eight supported continuous concave families. Scenario weights and yields do not automatically establish calibrated risk; compare price scenarios, and validate external predictions and scenario models. Risk based on conditional means is not realized-yield risk. No confidence intervals or automatic extrapolation approval are provided.

## Windows 11

Extract the snapshot into a clean folder with its nlrFlow directory. Install R >= 4.2 and matching Rtools when required. In PowerShell from the parent directory:

```powershell
Rscript -e 'install.packages(c("testthat","pkgload","digest","magrittr","minpack.lm","knitr","rmarkdown","roxygen2"), repos="https://cloud.r-project.org")'
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_file("nlrFlow/tests/testthat/test-decision-09e.R")'
Rscript -e 'pkgload::load_all("nlrFlow"); testthat::test_dir("nlrFlow/tests/testthat", stop_on_failure=TRUE)'
R CMD build nlrFlow --no-build-vignettes
R CMD check nlrFlow_0.10.0.tar.gz --no-manual --ignore-vignettes
```

Install optional backends listed in DESCRIPTION before complete validation. Save logs, versions and sessionInfo(). Render v06 and v16 and run full R CMD check --as-cran after resolving all dependencies. Review manually synchronized Rd against roxygen output in a separate checkout. The source snapshot is not an R CMD build artifact.

## Independent replay and acceptance

From the source root with Python 3, NumPy and SciPy, run `python tools/reference_decision_09e.py`. The 56 independent checks were executed and passed: discrete tail vs linear programming, permutations and ties, continuous derivative vs bounded numerical optimization, finite-grid price sensitivity, joint chance constraints and regret. These do not execute R. The CSVs in inst/metadata/validation_09E record results. Run the six native test blocks and compare against those references. Check the boundary, flat and infeasible cases and confirm exact cost/price units. For external scientific validation, use held-out agronomic datasets and jointly simulated predictive trajectories with validated prices and uncertainty; assess decision regret, yield shortfall and margin outcomes. No real farm decision or coverage is certified. Historical phase-specific static scripts describe their original snapshots and are not current-version tests.
