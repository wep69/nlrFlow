# 07A GNLS contract

Scope: warning-free recorded nlme::gnls returns, complete named estimation rows, constant nonlinear mean parameters, no declared design. Existing native point fitting remains available outside this inferential scope. Legacy GNLS fits may require refitting. Native optimizer convergence state remains unknown; a returned object is not proof of convergence of variance parameters.

Variance models: constant, varFixed, varPower, varExp, varIdent, varConstPower. The fitted native residual SD is used (not a vector of NLS precision weights). Correlation: independence, corAR1 (integer explicit time), corCAR1 (explicit continuous time), corCompSymm (~1). At most one explicit grouping column; no implicit row order, no duplicated time, near-singular correlations rejected. Internally converted corARMA is outside this adapter. Each correlation block <=2000 rows. Whitening uses Cholesky and preserves the input row indices; time ordered within groups. Covariance is the inverse local whitened information with estimated residual covariance treated as fixed. Native covariance and Gaussian ML log-likelihood are compared; normalized score threshold 0.01, standardized covariance discrepancy 0.005, absolute likelihood discrepancy per row 0.005. These are engineering gates, not calibrated tests. No propagation of covariance-parameter uncertainty. Mean inference: Wald t with n-p df and delta intervals for mean only, pointwise or finite-grid Bonferroni, identity or positive log scale. No HC/CR, profiles, bootstrap, contrasts, future-observation or conditional serial forecasts. Declared designs, factor-specific parameter formulas, combined variance functions, spatial/ARMA correlation are pending. Native normalized residual order not used: reconstruct whitening from explicit groups/time and check likelihood. ACF only for regularly spaced groups. No exact finite-sample inference or scientific certification.

Sources: nlme gnlsObject https://stat.ethz.ch/R-manual/R-devel/library/nlme/html/gnlsObject.html ; gnls source https://rdrr.io/cran/nlme/src/R/gnls.R ; gls residuals https://rdrr.io/cran/nlme/man/residuals.gls.html ; class conventions https://cran.r-project.org/web/packages/nlme/refman/nlme.html . Consulted 2026-12-07.

Independent references: 10 known-shape Gaussian scenarios, 20 full Michaelis-Menten fits each (n=48, 4 groups). Compare whitened nonlinear least squares, dense GLS scalar profile with analytically eliminated amplitude, covariance, profiled log-likelihood and mean prediction variance. Additional 20 direct joint ML optimizations (power and AR1 estimated) separate from known-shape results. The 20-replicate pilot is inadequate for coverage conclusions. Python/SciPy only, no R execution. Script seed 7122026. All files retain attempted results.

## Three contrasting native examples (prepared, NOT RUN)

```r
library(nlrFlow)
set.seed(712)
x <- rep(seq(1,12,length.out=16),6)
d <- data.frame(x=x,time=rep(1:16,6),g=factor(rep(1:6,each=16)),
                y=9*x/(3+x)+rnorm(length(x),sd=.12*sqrt(x)))
f0 <- nl_fit(y~a*x/(b+x),d,start=list(a=8,b=2.5),engine="gnls")
f1 <- nl_fit(y~a*x/(b+x),d,start=list(a=8,b=2.5),engine="gnls",
             weights=nlme::varFixed(~x))
f2 <- nl_fit(y~a*x/(b+x),d,start=list(a=8,b=2.5),engine="gnls",
             weights=nlme::varFixed(~x),
             correlation=nlme::corAR1(.25,form=~time|g,fixed=TRUE))
vcov(f0,details=TRUE)
nl_confint(f1)
nl_diagnose(f2)$acf_by_group
nl_predict(f2,newdata=data.frame(x=c(2,4,8)),interval="confidence",
           method="delta",band="simultaneous")
```
These are example structures, not evidence that a covariance model is scientifically appropriate.
