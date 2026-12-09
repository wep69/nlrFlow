# nlrFlow 0.9.0.9003 | 09C | predictive comparison and combination

**Native R NOT RUN.** R and Rscript unavailable; no native tests, vignette rendering or R CMD check executed.

## Scope and decisions

`nl_compare()` and `nl_select()` share target-aware row, group and future splits. Row and equal-unit CV RMSE/MAE are available; retained candidates must share ordered observations, responses, and split membership. Existing AIC/AICc/BIC criteria require common Gaussian NLS likelihoods and identical weights. AICc is undefined when n <= likelihood degrees of freedom + 1. Independence and variance assumptions must be checked by the analyst. IC rankings do not establish predictive accuracy. Failed original fits in `nl_fit_many()` are reported in `candidate_failures`; weights and selection are blocked by default unless `allow_failed=TRUE` explicitly changes the candidate set. Direct invalid fit objects still fail closed. CV failures remain in the per-model fold ledger; CV selection and stacking cannot use incomplete scores. Retained-only rankings are conditional on the supplied retained set. The analyst must not silently discard a failed candidate by converting the retained fits to a bare list.

New `nl_model_average()` combines conditional-mean predictions, not parameters, using equal weights, AIC/AICc weights or convex squared-error stacking. It uses shared held-out predictions, nonnegative weights summing to one, and optional equal-unit loss. The projected gradient solver uses a normalized objective and Frank-Wolfe duality gap of 1e-9 (maximum 20,000 iterations); failure blocks combination. Duplicate predictors may yield nonunique weights. Scores on the held-out rows used to learn weights are training scores for the combination, not honest independent evaluation. Use an outer resampling loop or independent test data for comparison. No Bayesian probability interpretation of Akaike or stacking weights. No density stacking for classical fits; Bayesian PSIS-LOO comparison remains separate. No cross-fitting of model selection or ensemble weights inside an outer loop is provided here.

Between-model variance describes dispersion of component predictions at fixed estimated weights. Optional `delta_mixture` adds weighted within-model delta mean variances using native `nl_predict()`. These are moments of a plug-in mixture, not the sampling variance of the weighted estimator. No observation noise, covariance of fitted estimators, weight uncertainty, interval calibration, or unconditional repeated-sampling coverage is implied. No confidence or prediction intervals are returned. Bootstrap with full reselection/weight recalculation and external evaluation remain future work. No parameter averaging across curve families.

## Independent references

Executed `python tools/reference_combination_09c.py` (NumPy/SciPy): 58/58 independent checks. Five algebraic stacking cases plus one nonlinear future-validation case, using SLSQP rather than the R projected-gradient solver; 8 independent nonlinear fits (2 full, 6 fold-specific); AIC/AICc/BIC and weight checks; three finite mixture moment references. In the unbalanced example, weights are (0.75,0.25) for row MSE and (0.5,0.5) for unit MSE. The nonlinear reference uses y = 10*x/(4+x)+0.1*sin(x), x=1,...,30, comparing a two-parameter curve with a three-parameter shifted curve. AICc weights (0.62167224,0.37832776), temporal stacking weights (0,1), stacking training RMSE 0.07374158. No claim of general performance superiority. CSV evidence in `inst/metadata/validation_09C`.

## Windows 11 validation

1. Verify `Get-FileHash -Algorithm SHA256 <snapshot>` against SHA256SUMS. Extract in a writable directory. Install R >= 4.2, appropriate Rtools and required dependencies. From parent run `R CMD INSTALL nlrFlow`.
2. Run `Rscript -e "testthat::test_local('nlrFlow', filter='model-combination-09c|validation-target-09a|validation-01f4|numerical-golden|sample-contract-03b')"`. Six new test blocks are authored, not executed. Verify boundary solution, group weighting, mixture components, CV target, candidate ledger, legacy compatibility.
3. From extracted package directory run `Rscript tools/benchmark_combination_09c.R`. Compare IC and weights to independent CSVs at tolerances in script; preserve sessionInfo and logs. Verify native solver gap; investigate failures rather than relaxing tolerances. Run tests with duplicate and near-collinear predictions, changed candidate order, small sample AICc, incompatible weights, nonconvergent fits, unbalanced groups, irregular time and gap. Validate uncertainty and independent outer validation before scientific claims.
4. Run all tests, execute examples and render v16 and v13. Run `R CMD build nlrFlow` and `R CMD check --as-cran nlrFlow_0.9.0.9003.tar.gz`; retain errors, warnings, notes and skips. Keep 38 historical gates open. Older phase-specific static scripts apply to their original frozen snapshots only.

## Methodological references

Breiman, L. (1996). Stacked Regressions. Machine Learning, 24, 49–64. https://doi.org/10.1023/A:1018046112532. The present implementation additionally imposes sum-to-one and supports equal-unit loss. Burnham and Anderson (2004), Multimodel Inference: Understanding AIC and BIC in Model Selection, Sociological Methods & Research, 33, 261–304. https://doi.org/10.1177/0049124104268644. Mixture moments here have a deliberately restricted interpretation.

Next: 09D, identifiability and sensitivity (0.9.0.9004).
