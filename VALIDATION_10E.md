# nlrFlow 0.10.0.9005 | 10E symbolic discovery (Windows 11)

Development snapshot. Native R NOT RUN; Julia NOT RUN; PySR NOT RUN. No historical backlog item closed.

## Scope and decisions

`nl_symbolic(..., validation_rows=NULL)` appends a named-only argument after `...`. Unique 1-based integer indices designate the held-out rows; at least three training rows are required. The constructor and `fit` receive training rows only. The native PySR candidate prediction uses a zero-based row position in `equations_`; the returned validation table is aligned to `portable_equations` with a one-based `candidate_id`. Metrics are unweighted held-out RMSE and MAE. A candidate with a failed call, invalid shape, nonfinite prediction or nonfinite metric is retained without a numerical validation score. No automatic candidate selection, dimension checking or uncertainty intervals. Custom backend options and externally preprocessed data remain the user's responsibility. A holdout used to choose an equation is a validation set, not an untouched test set.

`nl_ude_discover(..., validation_after=NULL)` requires one state when the decomposition contains multiple states. Prevent direct use of observed, neural, total, neural_fraction, important and state as predictors. Inherit the source UDE training boundary when present; an explicitly earlier cut is permitted, not a later cut. Earlier cuts do not undo upstream neural training. Julia searches the training prefix and uses `eval_tree_array` to evaluate the fixed candidate set on later times. No evaluation of equation strings in R. Standard log and sqrt now use the native operator domain handling rather than anonymous absolute-value transformations; old results need refitting. The symbolic validation target is fidelity to the learned derivative along the source trajectory, not biological prediction; independent state trajectories and conservation/dimensional tests are still required. No automatic UDE replacement or reintegration, general equation discovery, dimensional constraints or repeated evolutionary-search stability benchmark is certified. Dry-run upstream UDE specs remain descriptive only.

References (API verification): https://pysr.ai/api ; https://julia.pysr.ai/v1.12.0/api . The installed native versions must be checked independently.

## Independent reference

From the extracted source directory with Python, NumPy and SciPy installed:

```powershell
python tools/reference_symbolic_10e.py
```

29 checks: three fixed candidate libraries with three candidates each, holdout invariance and metric comparisons (18), exact recovery and distinction from simpler candidates (6), invalid-domain cases (3), and independent logistic trajectory integration (2). CSVs are in `inst/metadata/validation_10E/`. This is not an evolutionary search or a test of the native R/Julia bridge.

## Local execution (Windows 11)

1. Preserve the 10D archive. Verify the SHA-256 of the new archive using PowerShell `Get-FileHash -Algorithm SHA256 .\nlrFlow_0.10.0.9005_10E_source_snapshot.tar.gz` and compare the accompanying checksum. Extract to a clean folder (`tar -xzf ...`).
2. Install R, matching Rtools, and package dependencies using `install.packages(c("remotes","testthat","roxygen2","reticulate"))`, then from the parent folder `remotes::install_deps("nlrFlow", dependencies=TRUE)`. Follow `OFFLINE_INSTALL.md` and `SCIML_BACKEND.md` for optional Julia environment locking; configure PySR in a dedicated Python environment according to its official instructions. Do not silently change existing Julia manifests. Record `sessionInfo()`, Python/PySR versions and Julia project/manifest hashes.
3. From R in the parent folder, `devtools::load_all("nlrFlow")` (install devtools if needed); `testthat::test_file("nlrFlow/tests/testthat/test-symbolic-10e.R")`; `devtools::test("nlrFlow")`. Run `R CMD build nlrFlow` then `R CMD check --as-cran nlrFlow_0.10.0.9005.tar.gz` from PowerShell with R on PATH. Build and check logs must be retained. Inspect the two changed manuals and render the two changed vignettes.
4. PySR smoke test (requires configured reticulate/PySR):

```r
library(nlrFlow)
d <- data.frame(x=seq(.1, 8, length.out=40))
d$y <- .4*d$x-.03*d$x^2
s <- nl_symbolic(d,"y","x",niterations=20,validation_rows=26:40,
                 unary_operators=character(),seed=42)
stopifnot(identical(s$split$train,1:25),all(s$validation$n_validation==15),
          nrow(s$validation)==nrow(s$portable_equations))
print(s$validation)
```

Compare several native predictions with `s$model$predict(as.matrix(d[26:40,"x",drop=FALSE]), index=0L)` and manually calculated RMSE/MAE. A candidate may fail, and a short evolutionary search is not guaranteed to recover the true expression. Repeat with the same seed and changed held-out responses; verify the training hash, candidate set and predicted values in the locked environment, not necessarily the validation metrics. Repeat across independent seeds; retain all results and failures.

5. Julia smoke test after successful local `nl_sciml_available()` and setup as specified in `SCIML_BACKEND.md`:

```r
d <- nl_data("sciml_fruit_growth")
d <- subset(d, fruit_id == unique(d$fruit_id)[1])
t <- sort(unique(d$day_after_set)); stopifnot(length(t)>3)
u <- nl_ude(d,"day_after_set","fruit_mass_g",c("temperature_C","soil_water_rel"),
            template="fruit_growth",known_parameters=c(r=.2,K=200),
            validation_after=t[length(t)-1],future_covariates_known=TRUE)
s <- nl_ude_discover(u,c("fitted","soil_water_rel"),niterations=20)
stopifnot(s$spec$config$training_n==length(t)-1,
          all(s$candidates$n_validation==1))
print(s$candidates)
```

Check Julia logs and manifest; verify candidate native predictions and score definitions independently, including a deliberately invalid domain. Test multi-state rejection, an earlier cut, and rejection of a later cut. Run longer evolutionary searches across seeds only after these smoke tests. Assess equation dimensions, constraints, independent trajectories and re-integration before claiming discovery.

## Acceptance gates

Native tests and checks not executed here. The 38 historical open items remain open, including AD/adjoints, inverse PINNs, generic PDEs and SciML backend benchmarks. Native failures must be recorded, not omitted. No release certification.
