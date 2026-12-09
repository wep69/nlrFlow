# Registered nonlinear models: contract 1 (04A)

The canonical formulas and parameter orders of all 24 families are preserved verbatim from 0.4.0. `nl_model_info(model)` now returns model-specific meanings and symbolic dimensions in `parameter_table`, and `model_contract` (schema 1) contains recommended support, parameter conditions, enforcement status, limitations and optional algebraic alternatives. `nl_models()` retains its four-column interface. No new exports, dependencies, optimizer constraints, numerical stabilizations, automatic conversions, fitting methods, covariance transformations or inference procedures have been introduced.

## Conventions

X denotes one unit of predictor, Y one unit of response, 1 dimensionless. For van Genuchten the response is a volumetric fraction, not a percentage. Units must be supplied consistently by the analyst; these are dimensional labels, not a units-conversion engine. For power models the multiplicative coefficient depends on the chosen predictor units and exponent. Logarithms of numerical scales refer to a fixed unit convention. Changing response transformation generally changes the statistical error model. Equivalence of mean functions is not equivalence of priors, constraints, likelihoods or estimators.

The recommended conditions describe commonly useful scientific variants, not the maximal real-valued mathematical domain. Eight families retain targeted 01F2 checks; the other sixteen have descriptive conditions only. Even for the eight, enforcement does not cover all optimizer iterates or all backend parameter structures. A recommended domain is not validated support.

## Alternatives

Twenty-three families have explicit forward and reverse mappings and alternate mean functions. Each mapping is defined only on the stated support and where the inverse exists; extreme floating-point values may fail. The `forward` expressions map canonical parameter names to the alternative names; `reverse` expressions map back. Alternative units are listed by name. These strings are package-owned descriptive expressions. They are not a public evaluator. Do not evaluate arbitrary user input. No automatic coefficient or covariance transport is implemented. The parameter order is unchanged.

Example: logistic `r=1/scal`, `t50=xmid`, `A=Asym`. In the Richards form `ti=xmid-scal*log(nu)` is the inflection, and `xmid=ti+log(v)/r`; the location is not automatically the inflection. The dose-response Hill exponent has the opposite sign to the coded log-logistic slope on their common positive support. Mitscherlich and monomolecular share a mean family on common support (`delta=Asym-y0`). The Brain-Cousens nominal EC50 is not the ED50 in general. A unit change modifies the scale coefficient of Freundlich and power curves.

The nonrectangular hyperbola has no advertised algebraically equivalent alternative in this phase because its existing discriminant floor is part of the coded expression. The Weibull predictor is clamped at zero and log-logistic at 1e-12 in the existing code. Both are disclosed, not repaired. Nonrectangular theta=0 is not implemented. The signed-head convention in van Genuchten does not model positive saturated pressure. These limitations remain work for 04B. Boundaries, stable evaluation, constrained optimization and gradients will be handled separately; derived biological quantities and economic optima in 04D.

## Evidence

The CSV/JSON catalog provides all canonical formulas, dimensions, meanings, domain recommendations, mappings, anchor parameters and test grids. Python checks translate the package-owned arithmetic into NumPy: 24 independent analytic anchors, 23 coefficient roundtrips, 23 curve-equivalence checks at five predictor values and four unit-change checks. These finite cases are not proofs of global numerical stability, and are not execution of R. Nine new R test blocks are prepared. The original formulas, checks and model-based fitting behavior are preserved. R/Julia runtime NOT RUN.

## Sources and scope

Canonical definitions: source archive 0.4.0, R/model-registry.R; prior scientific audit and candidate bibliography in inst/metadata/research_02H. External documentation consulted for convention cross-checks: R stats selfStart (https://stat.ethz.ch/R-manual/R-devel/library/stats/help/selfStart.html); drc reference manual (https://cran.rstudio.com/web/packages/drc/refman/drc.html). The mapping expressions are algebraic derivations for the actual registered RHS, not claims that all external packages use identical parameterizations. No new citation has been added to the active vignette bibliography.
