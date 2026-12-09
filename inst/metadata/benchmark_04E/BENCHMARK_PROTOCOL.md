# 04E benchmark protocol

## Scope
Six of 27 NIST StRD nonlinear regression cases were transcribed from official ASCII pages, not downloaded as original byte files. Numeric records and certified parameters/SE/RSS/SD are stored separately in inst/benchmarks/04E. Misra1a and Misra1d share the same data; this is six model-data problems, not six independent experiments. For Rat43 the ASCII residual df is 9, while official certified HTML (https://itl.nist.gov/div898/strd/nls/data/LINKS/v-ratkowsky3.shtml) gives 11; both retained, calculations use 11. Direct network download from the container failed; sources retrieved through web lookup. Remaining 21 cases not acquired or executed.

## Independent numerical reference
Run `python tools/benchmark_reference.py inst/benchmarks/04E <fresh output>` (NumPy/SciPy). Both LM and TRF solve the original unweighted objective with analytic Jacobians, two NIST starts per case, x_scale=jac, 5000 function evaluations, ftol/xtol/gtol=1e-13. No bounds. The consistency check computes RSS, residual SD and conventional linearized SE from the analytic Jacobian at certified coefficients via SVD; not a check of statistical coverage. Acceptance: finite full-rank fit, SciPy success, RSS relative error <=1e-7 and coefficient and SE maximum relative errors <=1e-4. All attempts retained, including BoxBOD LM start1 rank deficiency. Time is descriptive only, not a comparative speed claim. The thresholds and methods are choices made for this development phase.

## Native R protocol
`Rscript tools/benchmark_04e.R <new output directory>` uses installed nlrFlow 0.5.0. For six cases compare explicit formulas in stats::nls, minpack.lm::nlsLM and their nlrFlow wrappers from both official starts (48 attempts). For Misra1d (Michaelis-Menten), Rat42 (logistic) and Rat43 (Richards), test canonical registered parameterizations from transformed starts (12 attempts) and six initialization strategies with two engines (36 attempts). Parameter estimates and covariance are transformed back to original NIST scale using the delta-method Jacobian; compare same residual sum of squares. Do not compare the unrestricted monomolecular/gaussian families to restricted NIST models. Use maximum relative error <=1e-4 for coefficients and SE, RSS <=1e-6. Native MATCH additionally requires declared convergence. Unknown convergence is recorded separately. Retain failure, warnings, skipped dependencies and elapsed time; strict near-start gate for direct/wrapped explicit formulas (24 results). Far-start failures, search strategies and comparator results require review, not automatic pass. No Julia requirement for these classical benchmarks.

## Synthetic comparison
Two deterministic synthetic datasets, 60 observations each: relative-yield linear plateau and decreasing LL4 dose response. Reference for plateau is QR profiling across knot intervals (numerical, not proven global); LL4 reference uses SciPy bounded least squares. Test nlrFlow with both engines, nlraa SSlinp, soiltestcorr linear_plateau (CSTV), drc LL.4 and ED50 (7 planned comparisons). Compare original model scale, RSS and corresponding estimand, not reported inference or timing. The drc and soiltestcorr convergence status is explicitly unknown, even if numerical agreement is obtained. See sources below. Synthetic values do not imply real agronomic recommendations. `benchmark_synthetic.py` regenerates observations and references. All R calls unexecuted here.

## Sources
- NIST StRD index: https://itl.nist.gov/div898/strd/nls/nls_main.shtml
- NIST guidance: https://itl.nist.gov/div898/strd/nls/nls_info.shtml
- Per-case ASCII URLs in nist_cases.csv; Rat43 certified page above.
- minpack.lm: https://cran.r-project.org/web/packages/minpack.lm/index.html
- nlraa: https://cran.r-project.org/web/packages/nlraa/vignettes/nlraa.html
- drc: https://cran.r-project.org/web/packages/drc/refman/drc.html
- soiltestcorr: https://cran.r-project.org/web/packages/soiltestcorr/vignettes/linear_plateau_tutorial.html

## Release status
0.5.0 is a development source snapshot. No native benchmark, R CMD check, external package fit or Julia run performed here. Phase 04 code and 90 public exports preserved; 38 tracked findings stay open. Validation of constraints in final optimizers, analytic gradients in the fit engines, constrained linear projection, global identifiability and statistical uncertainty is not closed by these benchmarks.
