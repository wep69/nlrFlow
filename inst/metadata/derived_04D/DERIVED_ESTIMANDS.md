# Derived biological and economic estimands (04D)

Development version 0.4.0.9004. R runtime NOT RUN. This is a registered-model NLS extension; it is not a new estimator or a certified decision tool.

## Definitions and scope

The old default `nl_derive()` quantities retain their grid-based definitions. In particular, `t50` is the unique midpoint crossing of the finite grid response range; it is not a relative effective dose. `AUC` is a trapezoid approximation, and `AGRmax` is a grid-based rate maximum. For the new quantities, the domain is the closed interval from minimum to maximum `grid`; the default uses the verified estimation sample. An explicitly wider grid is permitted and `extrapolated` flags it. The canonical RHS must agree with the fitted formula. All new estimands require a registered built-in NLS fit with verified sample. Prices, response, predictor and time units must be internally consistent; no conversion is automatic.

| Quantity | Definition and implementation |
|---|---|
| ED10, ED25, ED50, ED75, ED90 | Fraction a of the transition from response at zero dose to its limit at infinite dose. For Hill, LL4 and Emax use closed inverses in log-dose space. For Brain-Cousens use the descending nominal transition from top to bottom, not the hormetic peak. The reference location EC50 is not generally ED50 for Brain-Cousens. |
| critical | Absolute target response, specified by `derive_control$target`; partition the supported curve into monotone branches at a known peak, suction zero or plateau onset. Return all isolated roots and structural flat intervals in `estimand_details$critical`; scalar NA for multiple roots or intervals. No finite root at an unattained asymptote. Numerical near-tangencies, extreme scales and floating-point saturation can remain unresolved. |
| growth_exact | Analytic stationary maximum of the first derivative for logistic, Gompertz, Richards, Chapman-Richards, Weibull and von Bertalanffy, compared with interval endpoints. Inflection is only reported in the strict interior. Infinite/undefined derivative at an endpoint yields no finite maximum. |
| plateau | Onset and height for the linear and quadratic plateau; onset outside the support returns NA, even if all observed points are on the plateau. |
| peak | Existing Gaussian, quadratic plateau and substrate-inhibition geometry retained. Brain-Cousens adds a unique peak from the sign change in its derivative numerator (or zero when f=0), if within support. |
| AUC_integral | Adaptive numerical quadrature of the response on the finite interval; split at a known plateau kink, report numerical error and failure status. Not an uncertainty interval or a normalized AUC. |
| agronomic | Maximize the fitted response on the finite admissible dose interval; report AONR (earliest maximizing dose) and response. A monotone saturating curve without finite plateau reaches its bounded optimum at the upper limit. |
| economic | Maximize P_y times fitted response minus C_x times dose on the same interval. Report EONR, response and partial margin (other costs excluded). Requires positive P_y and nonnegative C_x. Compare marginal response to C_x/P_y; handle linear plateau slope ties, zero-cost plateaus and boundary maxima. No discrete dose, risk, price uncertainty, model averaging or environmental cost model is implemented. |

Economic and agronomic support: linear_plateau, quadratic_plateau, mitscherlich, monomolecular, michaelis_menten, positive Emax, langmuir, rectangular_hyperbola. These are increasing concave response families under the registered constraints; their use as economic response curves requires scientific justification. For both optima, `estimand_details` gives the interval of maximizers and reports earliest dose as the deterministic decision convention. Equality of linear slope and price ratio is tested in the represented floating-point arithmetic, not with an arbitrary economic indifference threshold.

## Examples (R runtime pending)

```r
x <- seq(0, 20, length.out = 80)
d <- data.frame(x=x, y=2+8*x^2/(4^2+x^2)+0.01*sin(x))
f <- nl_fit(data=d,model="hill",response="y",predictor="x",engine="nls",
            start=list(bottom=2,top=10,EC50=4,h=2))
nl_derive(f, quantities=c("ED10","ED25","ED50","ED75","ED90"))

x <- seq(-8,8,length.out=80)
d <- data.frame(x=x,y=2+8*exp(-.5*(x/2)^2)+.01*sin(x))
f <- nl_fit(data=d,model="gaussian_peak",response="y",predictor="x",engine="nls",
            start=list(baseline=2,amplitude=8,mu=0,sigma=2))
z <- nl_derive(f, quantities=c("critical","peak","AUC_integral"),
               derive_control=list(target=6))
z$estimand_details$critical # two roots, scalar NA

x <- seq(0,100,length.out=80)
d <- data.frame(x=x,y=8-5*exp(-.04*x)+.01*sin(x))
f <- nl_fit(data=d,model="mitscherlich",response="y",predictor="x",engine="nls",
            start=list(Asym=8,delta=5,k=.04))
z <- nl_derive(f, quantities=c("agronomic","economic"),
               derive_control=list(product_price=1000,input_cost=4))
z$summary
z$estimand_details$economic
# Price scenarios are separate deterministic decisions, not uncertainty draws.
scenarios <- lapply(c(2,4,8),function(cost)
  nl_derive(f,quantities="economic",derive_control=list(product_price=1000,input_cost=cost))$summary)
```

## Uncertainty and validation

The existing `boot=` contract provides conditional percentile intervals on defined scalar estimands, with `n_defined`, `n_draws` (accepted fits) and `n_attempted` (all replicates). An invalid parameter vector or calculation error may invalidate the entire draw. No intervals for root sets or maximizing intervals, no simultaneous uncertainty, no model/price uncertainty. New quantities are not enabled for brms or mixed models. Keep point summaries distinct from confidence intervals; decisions with ties use earliest maximizing dose even across bootstrap draws. Existing Bayesian grid summaries retain their previous implementation. Native runtime and calibration of intervals are pending, and the 04D references are independent Python arithmetic only.

## Sources

Ritz C, Baty F, Streibig JC, Gerhard D (2015). Dose-Response Analysis Using R. PLOS ONE. https://doi.org/10.1371/journal.pone.0146021. Relative vs absolute response levels; this implementation explicitly uses the zero-to-infinite transition convention, not every drc ED convention.

Palmero et al. (2026), Bayesian Model Averaging to Estimate Economic Optimum Nitrogen Rates in Agricultural Crops. https://www.sciencedirect.com/science/article/pii/S0378429026000730. Motivation for separating response-model choice from economic decisions; model averaging is deferred.

Matavel et al. (2025), Bayesian-optimized experimental designs for estimating the economic optimum nitrogen rate: a model-averaging approach. https://doi.org/10.1002/agj2.70087. Motivation for future experimental design and uncertainty; not implemented here.
