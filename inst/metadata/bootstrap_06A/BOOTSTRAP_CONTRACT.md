# Bootstrap contract v3 (06A)

## Targets and assumptions

- Case: pairs of observations sampled with replacement, preserving predictors, response and precision weights. Independent exchangeable rows are assumed; this is not a conditional fixed-design residual bootstrap.
- Residual: fixed predictors; centered standardized residuals `z = sqrt(w) * e`, multiplied by `sqrt(n/(n-p))`, then drawn with replacement and divided by `sqrt(w_i)`. The variance of the empirical standardized residual distribution is the centered weighted RSS divided by residual degrees of freedom. No leverage correction yet.
- Parametric: fixed predictors and independent Gaussian errors generated with `sd_i = sqrt(weighted RSS/(n-p))/sqrt(w_i)`. Variance is plug-in; weighted error resampling requires explicit `error_model="inverse_variance"`. Non-Gaussian and correlated models are not supported.
- Cluster and wild: existing sampling policies retained; hierarchical identity, cluster-specific inference, HC2/HC3 residual correction and time-block methods remain future work.

Only recorded, converged, full-input built-in fixed-effect NLS fits with aligned rows, positive weights, scalar tracked external bindings, positive residual degrees of freedom and full-rank scaled native Jacobian are accepted. Declared designs, omitted rows, native plinear and custom engines require dedicated adapters. Error-resampling needs positive finite residual scale. Neither rank nor a backend convergence flag proves global optimality or coverage.

## Attempt ledger

Each attempt has status `generation_failed`, `refit_failed`, `invalid_result`, or `accepted`. `n_rows`, `n_unique_rows`, `rank`, `weighted_rss`, `child_fit_id`, hashes of row indices, effective weights, simulated error and response, and warning text are recorded when available. Errors retain their original message in `failure_reason`. Unavailable diagnostics remain NA. Accepted children must preserve parent identity, source rows, effective weights and coefficient names; invalid children never enter the coefficient matrix. No redraw or substitution of failed attempts. Replicate warnings are captured rather than emitted individually. Inspect `attempts` and `failure_reason` before constructing intervals.

`keep_resamples=TRUE` stores source row indices, root row identifiers, residual/cluster/multiplier draws where applicable and simulated errors; memory is O(R*n) or larger for unequal cluster sizes. Default FALSE stores only hashes and ledger. Hashes detect accidental modification, not malicious editing or authenticity. The RNG kind, R version, seed and initial state hash are recorded. With `seed=NULL` the caller RNG advances and the hash is not sufficient for replay. With an explicit seed the existing seed helper restores `.Random.seed`; exact cross-version and non-default RNG replay is not guaranteed. Native multistart retains the recorded original search policy.

Contract v3 is required by the shared `.nl_boot_draws()` consumer. Legacy v2 objects must be regenerated. Parent object identity, sample hash, payload hash, accepted row flags and failure counts are checked. RDS portability is restricted to trusted, compatible objects; see 03E. Percentile and BCa interfaces remain unchanged; the latter will receive methodological review in 06D. All intervals remain conditional on valid draws. Coverage is NOT established by 06A.

## Examples

```r
library(nlrFlow)
x <- seq(.2,20,length.out=40)
d <- data.frame(x=x,y=10*x/(3+x)+.08*sin(x),w=seq(.5,3,length.out=40))
f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2))
b <- nl_boot(f,R=199,type="case",seed=42,keep_resamples=TRUE)
head(b$attempts); b$n_valid; b$resamples[[1]]
nl_confint(f,method="bootstrap",boot=b)
b2 <- nl_boot(f,R=199,type="residual",seed=42)
fw <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2),weights=d$w)
b3 <- nl_boot(fw,R=199,type="parametric",error_model="inverse_variance",seed=42)
```

Examples prepared, not run in R.
