# Gaussian-coordinate uncertainty propagation (06E)

`nl_propagate(estimate, vcov, fun, ..., method, n, batches, seed, transform, domain)` works with an assumed multivariate Gaussian in the supplied coordinate system. It does not infer a sampling distribution, transform a covariance automatically, or validate a fitted model. The caller must supply a justified joint distribution, including correlations, and deterministic `transform`, `domain` and `fun` functions. The map must return a finite named vector. Domain rejection, nonfinite outputs or inconsistent result dimensions/names stop the computation; no draws are silently discarded or replaced. Finite evaluations do not prove global admissibility or finite moments. The domain predicate is user-defined. A log map can preserve strict positivity; logistic maps can preserve open bounds mathematically but floating-point saturation must be checked. Do not use an unconstrained Gaussian on a physical scale merely because an estimated covariance exists.

## Methods

- `cubature`: original spherical-radial rule, 2p equally weighted points, Gaussian polynomials through degree three integrated exactly in exact arithmetic; covariance of nonlinear outputs is not generally exact. Center is the functional at the supplied estimate, mean is the weighted functional mean, and interval is a normal approximation about that mean. Rank-deficient PSD input remains permitted. No diagonal ridge is added.
- `mc`: n independent normal draws in each of `batches` groups, using the covariance root. `qmc`: radical-inverse Halton points (starting at index 1, first 32 prime bases) with an independent uniform shift modulo 1 per batch, then Gaussian quantile transformation. This is randomized shifting, not Owen scrambling. Gaussian endpoint errors abort. The pool of outputs estimates moments using divisor N and marginal type-7 quantiles; these are not simultaneous bands or calibrated confidence/credible intervals. `mean_mcse` is the between-batch standard deviation of means divided by sqrt(batches), not the parameter or outcome standard error. It does not quantify quantile error. Four batches are a minimum, not a guarantee of stable error estimation. MC/QMC return all latent points and functional values, and preserve the caller RNG for deterministic maps/functionals. Output and input memory guards apply. The seed alone does not imply cross-platform reproducibility.
- Delta remains in `nl_derive`/`nl_predict` from 05D; bootstrap remains in `nl_boot` and 06D consumers. They are compared here independently, not added as methods to the generic `nl_propagate` interface.

## Reproducible examples

```r
mu <- c(logV=log(10), logK=log(3))
V <- matrix(c(.0144,.012,.012,.0625),2)
map <- function(z) c(Vmax=exp(unname(z[1])),Km=exp(unname(z[2])))
f <- function(b) {
  A <- unname(b['Vmax']); K <- unname(b['Km']); L <- 10
  c(response=A*L/(K+L), AUC=A*(L-K*log1p(L/K)),
    economic=max(0,min(L,sqrt(A*K/.15)-K)), Km=K)
}
valid <- function(b) all(b>0)
cub <- nl_propagate(mu,V,f,transform=map,domain=valid)
mc <- nl_propagate(mu,V,f,method='mc',n=2048,batches=8,transform=map,domain=valid)
qmc <- nl_propagate(mu,V,f,method='qmc',n=2048,batches=8,transform=map,domain=valid)
qmc$mean_mcse
```

Economic objective here is response minus 0.15 times dose, on [0,10], a purely hypothetical normalized price ratio; no field recommendation. The output can have a point mass at the constraint. Neither a Gaussian mean +/- standard deviation interval nor a quantile interval from an assumed Gaussian input is automatically a frequentist interval for the economic optimum. No automatic support for set-valued or discontinuously defined roots; represent a fixed-length, well-defined functional explicitly or use the 06D ledger.

## Independent numerical evaluation

`tools/reference_propagation_06e.py` (NumPy/SciPy) compares 2-dimensional Gaussian-coordinate Michaelis-Menten functionals under two uncertainty scales, with tensor Gauss-Hermite quadrature of order 160 per axis as an approximate reference (order 100 sensitivity retained). Six affine identities, two Halton identities and five lognormal identities tested. Four outputs: mean response at dose 10, AUC on [0,10], bounded economic optimum, Km. Delta uses centered numerical derivatives; cubature uses four points; MC and shifted Halton use 8 independent batches of 128, 512 or 2048 points, 16 repeated estimates per size. Timings are Python vectorized wall times, not R performance. Output records include errors of means and SDs; the economic functional is nonsmooth, so quadrature comparison is approximate. A separate exercise compares 30 full NLS fits in log coordinates and 199 residual bootstrap refits per fit with local Gaussian propagation and a *scrambled* Halton reference (not the R shifted sequence). Bootstrap is not truth; this comparison is not coverage. The 06A-D studies and all limitations remain applicable.

Sources for methodology: Arasaratnam and Haykin, Cubature Kalman Filters (2009), https://haranarasaratnam.pythonanywhere.com/estimation/ckf ; SciPy QMC documentation, https://docs.scipy.org/doc/scipy/reference/stats.qmc.html ; Halton implementation documentation, https://docs.scipy.org/doc/scipy/reference/generated/scipy.stats.qmc.Halton.html . These sources describe the integration principles, not validation of nlrFlow.

Native R runtime NOT RUN. No closure of scientific backlog. No new mandatory dependency or export.
