# Design contract 03A (schema 1)

`nl_audit(data, response, predictor, group = NULL, design = NULL)` constructs a design declaration. `nl_fit(..., design = NULL)` accepts the same named list, independently checks it against input data before fitting and records it in `$design` plus its hash in `$provenance`. `design` follows `...` and must be named exactly. The input remains a regular data frame; no data are reordered, excluded or augmented. This contract covers input rows, not the effective estimation sample (03B). No independence, randomization, error stratum, covariance or inferential validity is inferred. `group` alone remains descriptive.

## Fields

| Field | Meaning |
|---|---|
| type | DIC, DBC, DQL, factorial, split_plot, repeated, multisite, custom |
| experimental_unit | One or more columns identifying the lowest declared experimental unit |
| observational_unit | Unique key for each input row; include occasion, subsample or measurement identifiers where needed |
| resampling_unit | Key for a unit intended for independent resampling; must contain complete experimental units; never evidence of independence |
| treatment | Column(s) identifying assigned treatment factors; required in DIC/DBC/DQL/factorial/split_plot |
| block, row, column, site | Structural roles; required respectively in DBC, DQL, DQL, multisite |
| whole_plot, subplot | Full identifying keys required in split_plot; subplot must match experimental-unit partition |
| time | Occasion identifier, required for repeated design; one row per experimental-unit/time cell in this type |
| fixed, random | Column-role declarations, not fitted effects, disjoint at this stage; random slopes, crossed random effects and mixed roles require later adapters |
| assignment | Named list, one entry per treatment column, giving columns identifying its assignment unit; required for split_plot, defaults to experimental_unit otherwise |
| nested, crossed | Lists of two-element lists of column vectors; nested child first, parent second; crossed records observed/possible combinations, not independence |
| independence | `unknown` (default) or `declared_resampling_units` (user assertion, not software certification) |

Use globally meaningful composite keys (e.g. site, block, plot) whenever labels are reused. Integer codes avoid string separator collisions, but codes are local to an input table and must not be compared across reordered data; stable cross-sample identity is reserved for 03B. Missing/blank or nonfinite identifiers and contradictory nesting/assignment are rejected. Missing factorial cells, incomplete DBC/DQL and missing crossed combinations are flagged, not repaired. The DBC/DQL completeness screen assumes one experimental unit per design cell and does not infer randomization. Time order, numeric time scale, confounding, estimability, spatial correlation and crossed dependence are not certified. Full multi-stratum resampling is not implemented. The observational key is a row identifier, not necessarily a biological individual; multiple response columns per row are outside this contract.

## Examples (synthetic; execution pending)

```r
# DIC: one row per experimental unit, three treatments
x <- data.frame(pot=1:12, dose=rep(c(0,20,40),each=4), y=seq_len(12))
spec <- list(type="DIC", experimental_unit="pot", observational_unit="pot",
             resampling_unit="pot", treatment="dose", independence="declared_resampling_units")
nl_audit(x,"y","dose",design=spec)$design
# Split plot: treatment at whole plot and subplot strata
s <- expand.grid(w=1:4, sub=1:3)
s$irrigation <- ifelse(s$w %% 2 == 0,"high","low")
s$dose <- s$sub*20; s$y <- seq_len(nrow(s))
spec <- list(type="split_plot", experimental_unit=c("w","sub"), observational_unit=c("w","sub"),
             resampling_unit="w", whole_plot="w", subplot=c("w","sub"),
             treatment=c("irrigation","dose"), assignment=list(irrigation="w",dose=c("w","sub")))
nl_audit(s,"y","dose",design=spec)$design
# Repeated measurements at two sites; pot labels recur across sites
z <- expand.grid(site=c("A","B"),pot=1:3,day=1:5); z$y <- 2*z$day
spec <- list(type="repeated", experimental_unit=c("site","pot"), observational_unit=c("site","pot","day"),
             resampling_unit="site", site="site", time="day", random=c("site","pot"))
nl_audit(z,"y","day",design=spec)$design
```

## Fit and inference boundaries

A declaration does not change the chosen backend's objective, formula, weights or correlation. Point prediction and coefficients are available but scientific appropriateness is the analyst's responsibility. On declared objects `.nl_refit_preflight()` and `.nl_checked_vcov()` reject automatic resampling, CV, conformal, standard uncertainty and likelihood comparisons that rely on these helpers. S3 `summary`, `vcov`, `confint`, `logLik`, `AIC`, `BIC`, `anova` also reject declared objects. Direct native backend access (`fit$fit`) and some descriptive/advanced functions are not governed by these gates; no comprehensive enforcement is claimed. Declared designs are not yet supported by separate advanced fitting interfaces; `nl_fit_many(..., design=...)` forwards the declaration. Legacy calls with no declaration are not blocked, but independence remains unverified. Explicit design-aware inferential adapters and effective-sample alignment are future work. Do not discard a declaration to bypass a guard. Tampering with stored data or design is detected when the corresponding validator is called; this is integrity, not cryptographic authenticity.

The design contract schema is separate from the existing nlrfit provenance schema 1. No migration of old objects is performed; existing objects are undeclared. The design hash is recorded only on declared objects. Tests in `tests/testthat/test-design-contract-03a.R` are prepared, not executed in this environment.
