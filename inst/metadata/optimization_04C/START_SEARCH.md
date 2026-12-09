# 04C: initialization search and variable projection

## Scientific contract

`nl_start()` retains its original default (a named list with canonical parameters) and offers an opt-in `strategy` and `control`. The heuristic now uses data-related scales in place of several fixed dimensional constants, median responses at predictor extremes, signed Emax response, and valid positive, ordered or coupled starts. It checks the registered scientific point restrictions. There is no guarantee of good starting values for every admissible dataset; nearly constant curves and degenerate designs may still be unidentifiable. The default heuristic can use finite pairs; optimization strategies require explicitly complete finite rows and more observations than parameters. No rows are silently dropped during the search.

Optional strategies:

- `adaptive`: one local search starting from the heuristic.
- `random`: anchor plus uniform starts in transformed coordinates.
- `lhs`: anchor plus randomized Latin hypercube (one stratum per dimension for the additional starts).
- `grid`: Cartesian grid in transformed space plus anchor, with a cap (duplicates removed).
- `varpro`: LHS and weighted linear profiling for the 17 allowlisted separable families. Seven other families are refused.

Control: `iter` (24 total, 1 adaptive, 3 grid levels per coordinate), `seed` (20260817), `radius` (2 transformed scale units), `maxit` (500 local optimizer iterations), `lower`, `upper` (canonical parameter vectors or unnamed scalar), `weights` (positive row-aligned case weights), `grid_limit` (4096 total candidate cap). Search radius defines initial locations, not a bound on optimizer trajectories. Bounds are the intersection of scientific and user bounds. Bounds are open, including physically closed endpoints; exact endpoint solutions are not represented by these transforms. Anchor adjustments are recorded, not silently made to fitted estimates. Coupled restrictions are screened, not reparameterized. No global optimality guarantee. Weights do not change the heuristic; they affect the search objective. The RNG state is restored after generating candidates.

The optimized criterion is mean((w/max(w))*((y-fitted)/response_scale)^2), equivalent in ranking to weighted RSS for the same rows, weights and response scale. Nonfinite, invalid or out-of-domain evaluations receive a penalty; penalty points are never eligible as returned proposals. The method is BFGS with numerical derivatives in one dimension and Nelder-Mead otherwise, in transformed, locally scaled coordinates. Native R optimizer status is distinct from scientific validity. Attempt records include start, feasible initial/final coefficients and objectives, native status, counts, warnings, invalid evaluations and last invalid reason. The best feasible initial or final point is returned even if not converged; its selected stage and status are explicit. If no feasible point exists, an `nlr_start_search_error` contains attempt records (preflight errors have no attempts). The report contains data hash, bounds, scales, seed, RNG kind, R version and model. It does not retain the full data; retain the original data for reproducibility. Neither the legacy `nl_multistart()` nor the native fitting/refitting engines have been replaced.

## Variable projection

For an affine conditional model, y_hat = offset(beta) + D(beta) alpha, the linear coefficients alpha are determined at each nonlinear beta using weighted QR with column scaling. The basis is constructed at zero/unit linear coefficients for the explicitly allowlisted registered equations; these algebraic evaluations are not fitted physical parameters. The weighted linear subproblem must have full column rank. A solution that violates scientific restrictions is rejected rather than solving an inequality-constrained linear subproblem. User bounds on profiled coefficients are unsupported and rejected. This is a restricted variable-projection initialization method, not the full derivative-based Golub-Pereyra algorithm. There is no analytic profiled Jacobian and no inference from the search itself.

## Usage examples

```r
library(nlrFlow)
d <- data.frame(x=seq(0,20,length.out=40))
d$y <- 12*d$x/(3+d$x) + .02*sin(d$x)
# Contrast 1: adaptive transformed search, one local start
s1 <- nl_start(d,"y","x","michaelis_menten","adaptive",diagnostics=TRUE)
# Contrast 2: reproducible multistart
s2 <- nl_start(d,"y","x","michaelis_menten","lhs",list(iter=8,seed=42),TRUE)
# Contrast 3: weighted profile, then an ordinary native fit with matching weights
w <- seq_len(nrow(d))
s3 <- nl_start(d,"y","x","michaelis_menten","varpro",list(iter=8,weights=w),TRUE)
f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",
            start=s3$start,weights=w,engine="nls")
```

The ordinary native fit does not inherit the search bounds or attempt report automatically. Save `s3` separately; pass scientifically appropriate bounds and weights explicitly to the final fitting engine if required. The search is not automatically repeated by `nl_cv()` or `nl_boot()` when a user supplies the selected start; avoid using held-out responses to initialize or select a model in validation workflows. Automatic training-only heuristic initialization remains available through the existing workflow. The 04B analytic Jacobians are not wired to the local optimizers in 04C. Native R, nlsLM, Julia and optional backends are not tested here.

## References

Golub, G. and Pereyra, V. (2003). Separable nonlinear least squares: The variable projection method and its applications. *Inverse Problems*, 19, R1–R26. https://doi.org/10.1088/0266-5611/19/2/201

NIST, Variable Projection for Nonlinear Least Squares Problems: https://www.nist.gov/publications/variable-projection-nonlinear-least-squares-problems

R documentation, `optim`: https://search.r-project.org/R/refmans/stats/html/optim.html
