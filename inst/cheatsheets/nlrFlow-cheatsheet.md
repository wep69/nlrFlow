# nlrFlow 1.1.0 — cheatsheet (102/102 exports)

Assinaturas verbatim do manual (`man/*.Rd`). Três exemplos discrepantes autossuficientes por função exportada no manual.

## `%>%` — Pipe operator

```r
lhs \%>\% rhs
```

## `glance` — Tidy and glance summaries for nlrFlow objects

```r
glance(x, ...)
```

## `nl_abc` — Approximate Bayesian computation for nonlinear simulators

```r
nl_abc( observed, simulator, prior_sampler, summary_fun, n_sim = 10000, tolerance = 0.01, seed = 20260817, scale = NULL, epsilon = NULL, strict = FALSE )
```

## `nl_ad` — Evaluate an RTMB objective and its automatic gradient

```r
nl_ad(objective, parameters, at = NULL, hessian = TRUE, ...)
```

## `nl_audit` — Audit data for nonlinear regression

```r
nl_audit(data, response, predictor, group = NULL, design = NULL)
```

## `nl_bayes` — Fit Bayesian nonlinear models

```r
nl_bayes( formula, data, prior = NULL, family = stats::gaussian(), backend = "rstan", require_prior = TRUE, ..., scale_priors = NULL, algorithm = NULL, pathfinder_init = FALSE )
```

## `nl_bayes_approx` — Fast approximate Bayesian inference

```r
nl_bayes_approx(model, method = c("laplace", "advi"), ..., variational_family = NULL)
```

## `nl_bayes_compare` — Compare Bayesian nonlinear models with PSIS-LOO

```r
nl_bayes_compare(fits, method = c("stacking", "pseudobma"), moment_match = FALSE, reloo = FALSE, ..., independent_rows = FALSE, seed = NULL, kfold = NULL)
```

## `nl_bayes_diagnose` — Diagnose Bayesian nonlinear sampling

```r
nl_bayes_diagnose(object, rhat_threshold = 1.01, ess_threshold = 400, ebfmi_threshold = 0.3, sensitivity = c("none", "priorsense"), sensitivity_args = list())
```

## `nl_bayes_rtmb` — Run inference for a BayesRTMB model

```r
nl_bayes_rtmb( model, method = c("optimize", "sample", "variational", "classic"), ..., backend_args = list() )
```

## `nl_boot` — Bootstrap nonlinear regression

```r
nl_boot( object, R = 999, type = c("case", "residual", "parametric", "cluster", "wild", "stratified", "hierarchical", "wild_cluster", "moving_block", "circular_block", "stationary", "parametric_hierarchical", "reb"), cluster = NULL, seed = 20260817, error_model = c("auto", "inverse_variance"), keep_resamples = FALSE, strata = NULL, hierarchy = NULL, design_confirmed = FALSE, wild_distribution = c("rademacher", "mammen", "webb", "norm", "gamma"), leverage = c("none", "HC2", "HC3"), time = NULL, block_length = NULL, dependence_confirmed = FALSE, reb_type = 0L, reb_scale = c("identity", "log"), warm_start = FALSE, fallback_engine = c("none", "nlsLM", "gslnls", "nlsr"), failure_alert = 0.05, parallel = c("serial", "future"), workers = NULL )
```

## `nl_cache_clear` — Clear all cached results

```r
nl_cache_clear()
```

## `nl_cache_info` — Show cache size

```r
nl_cache_info()
```

## `nl_capabilities` — Inspect backend capabilities

```r
nl_capabilities()
```

## `nl_censored` — Censored nonlinear Gaussian regression

```r
nl_censored( formula, data, start, status, lower = -Inf, upper = Inf, sigma_start = NULL, control = list(maxit = 5000) )
```

## `nl_compare` — Compare fitted nonlinear models

```r
nl_compare(fits, ..., cv=FALSE, k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE)} \arguments{ \item{fits}{An `nlrfit_list`, named list of `nlrfit`, or individual fits.} \item{...}{Additional fits when the first argument is a single fit.} \item{cv}{Logical; compute K-fold cross-validation.} \item{k}{Number of folds.} \item{group}{Optional independent-unit column or row-aligned identifiers.} \item{seed}{Fold allocation seed.} \item{fold_id}{Optional explicit fold assignments shared across candidates.} \item{target}{Validation target passed to `nl_cv()`.} \item{time}{Time column or vector for future validation.} \item{initial}{Initial distinct time count.} \item{gap}{Distinct time points excluded before each future block.} \item{prespecified}{Declaration of outcome-independent specification and preprocessing.} \item{allow_failed}{Explicitly permit a ranking conditional on retained candidates when `nl_fit_many()` recorded failures.}
```

## `nl_confint` — Confidence intervals for nonlinear model parameters

```r
nl_confint( object, method = c("wald", "profile", "bootstrap", "posterior"), level = 0.95, boot = NULL, bootstrap_interval = c("percentile", "bca", "basic", "studentized"), covariance = c("model", "HC0", "HC1", "HC2", "HC3", "CR0", "CR1"), cluster = NULL, profile_grid = NULL )
```

## `nl_conformal` — Split conformal prediction for nonlinear regression

```r
nl_conformal(object, newdata = NULL, alpha = 0.05, calibration_fraction = 0.25, seed = 20260817, indices = NULL, prespecified = FALSE)} \arguments{ \item{object}{Refit-capable `nlrfit` object.} \item{newdata}{Data frame for prediction; defaults to the original data.} \item{alpha}{Miscoverage probability.} \item{calibration_fraction}{Fraction allocated to calibration.} \item{seed}{Random seed controlling the split.} \item{indices}{Optional explicit calibration-row indices chosen independently of outcomes.} \item{prespecified}{Analyst declaration that model choices and preprocessing were fixed independently of held-out outcomes; exchangeability is additionally required.}
```

## `nl_conformal_group` — Cluster-aware and Mondrian conformal prediction

```r
nl_conformal_group(object, cluster, newdata = NULL, strata = NULL, alpha = 0.05, calibration_fraction = 0.25, min_scores = 5L, seed = 20260817, prespecified = FALSE, target = c("joint", "random_row"), calibration_clusters = NULL, scale = NULL, evaluate = FALSE)} \arguments{ \item{object}{Refit-capable `nlrfit`.} \item{cluster}{Cluster/unit identifier column.} \item{newdata}{Prediction data; defaults to original data.} \item{strata}{Optional qualitative column defining Mondrian calibration groups.} \item{alpha}{Miscoverage probability.} \item{calibration_fraction}{Fraction of clusters held out for calibration.} \item{min_scores}{Minimum number of calibration clusters per stratum; otherwise return unbounded intervals, not a pooled fallback.} \item{seed}{Random seed.} \item{prespecified}{Analyst declaration that model choices and preprocessing were fixed independently of held-out outcomes; exchangeable clusters are required.} \item{target}{Joint coverage (default) or one uniformly selected row per new cluster.} \item{calibration_clusters}{Optional distinct known calibration cluster labels, fixed independently of outcomes.} \item{scale}{Optional positive finite scale column, determined without calibration or test responses.} \item{evaluate}{Compute descriptive external coverage and widths on newdata with response and disjoint cluster labels.}
```

## `nl_confregion` — Joint nonlinear parameter confidence region

```r
nl_confregion(object, n = 1000, expansion = 1.5)
```

## `nl_contrast` — Linear contrasts of nonlinear parameters

```r
nl_contrast(object, L = NULL, level = 0.95, covariance = "model", cluster = NULL, null = 0, adjust = "none", joint = FALSE, functional = NULL, gradient = NULL, design_confirmed = FALSE)
```

## `nl_control` — Optimize a bounded dynamic control schedule

```r
nl_control( object, control_covariate, control_times, lower, upper, target_state, input_penalty = 0.01, initial = NULL, maxiters = 300, julia = NULL, output_dir = NULL, dry_run = FALSE )
```

## `nl_curvature` — Bates-Watts-style nonlinear curvature diagnostics

```r
nl_curvature(object, predictor = NULL, level = 0.95, ..., curvature_engine = c("IPEC", "local"), curvature_step = 0.001)
```

## `nl_curve_contrast` — Compare scientific curve quantities in a common nonlinear fit

```r
nl_curve_contrast(object, predictor, targets, reference, quantities = c("response", "AUC"), scale = c("difference", "ratio"), level = .95, covariance = "model", cluster = NULL, adjust = "holm", joint = FALSE, design_confirmed = FALSE)
```

## `nl_curve_features` — Describe rates and finite-support curve characteristics

```r
nl_curve_features(model, parameters, grid, threshold = NULL, x_unit = "X", y_unit = "Y")
```

## `nl_curve_test` — Compare nested curve specifications

```r
nl_curve_test(reduced, full = NULL, nested = FALSE, newdata = NULL, reference = NULL, level = 0.95, covariance = "model", cluster = NULL, adjust = "holm", joint = FALSE, design_confirmed = FALSE)
```

## `nl_cv` — Target-aware predictive cross-validation

```r
nl_cv(object,k=5,seed=20260817,group=NULL,fold_id=NULL, target=c("auto","new_row","new_group","future"),time=NULL, initial=NULL,gap=0L,prespecified=FALSE)} \arguments{ \item{object}{An nlrfit object supported by the recorded NLS refit contract.} \item{k}{Number of nonempty test folds or future blocks.} \item{seed}{Random seed for fold allocation.} \item{group}{Optional independent-unit column or row-aligned identifiers.} \item{fold_id}{Optional explicit fold assignments for non-temporal validation.} \item{target}{Auto preserves legacy splitting. New row, new group and future specify different deployment targets.} \item{time}{Numeric, Date or POSIXct column name or row-aligned vector.} \item{initial}{Number of earliest distinct times before the first future test block; defaults to half.} \item{gap}{Number of distinct times excluded immediately before each future block.} \item{prespecified}{Declaration that choices, preprocessing, starts, available predictors and design do not use held-out outcomes. Not verified automatically.}
```

## `nl_data` — Load a packaged teaching dataset

```r
nl_data(name)
```

## `nl_decision` — Scenario-based agronomic and economic decisions on a finite dose grid

```r
nl_decision(dose, yield, product_price, input_cost, weights=NULL, additional_cost=0, feasible=NULL, objective=c("expected_margin","lower_tail","minimax_regret"), tail_prob=.1, min_yield=NULL, min_margin=NULL, min_probability=.9, tie_tol=0)
```

## `nl_derive` — Derive biological quantities from a fitted curve

```r
nl_derive( object, predictor = NULL, grid = NULL, quantities = c("AGR", "RGR", "inflection", "AGRmax", "t50", "AUC"), boot = NULL, level = 0.95, nsim = 1000, ..., derive_control = list(), uncertainty = c("default", "delta"), covariance = "model", cluster = NULL )
```

## `nl_design` — Locally optimal nonlinear experimental design

```r
nl_design( formula, data_template, parameters, predictor, candidates, n_points, criterion = c("D", "A", "E", "c"), sigma = 1, c_vector = NULL, existing = NULL )
```

## `nl_diagnose` — Diagnose a nonlinear fit

```r
nl_diagnose(object, lag = 5)
```

## `nl_discover` — Knowledge-guided nonlinear equation discovery

```r
nl_discover( data, response, predictor, models = character(), candidate_formulas = list(), candidate_starts = list(), constraints = list(), engine = "nlsLM", k = 5, ... )
```

## `nl_discriminate` — Discriminate among competing nonlinear models

```r
nl_discriminate( fits, predictor, constraints = list(), grid_n = 200, extrapolation = 0.1, k = 5 )
```

## `nl_doctor` — Check the local nlrFlow scientific environment

```r
nl_doctor()
```

## `nl_dynamic` — Fit or solve advanced dynamic nonlinear mixed models

```r
nl_dynamic(model, data, est = "saem", control = list(), ...)
```

## `nl_dynamic_design` — Optimize measurement times for a dynamic SciML model

```r
nl_dynamic_design( object, candidates, n_points = 3, criterion = c("curvature", "discrimination", "uncertainty", "information"), min_distance = 0, dimension = c("time", "depth"), sensitivities = NULL, observation_sd = 1, prior_precision = NULL, state = NULL )
```

## `nl_error_decompose` — Decompose process and observation uncertainty in a state-space fit

```r
nl_error_decompose(object, process_parameters = NULL, observation_parameters = NULL, fixed_parameters = NULL)
```

## `nl_fit` — Fit a nonlinear regression model

```r
nl_fit( formula = NULL, data, start = NULL, engine = c("nlsLM", "nls", "multistart", "gnls", "robust", "quantile"), model = NULL, response = NULL, predictor = NULL, lower = -Inf, upper = Inf, weights = NULL, correlation = NULL, params = NULL, tau = 0.5, ..., design = NULL )
```

## `nl_fit_many` — Fit multiple candidate nonlinear models

```r
nl_fit_many(data, response, predictor, models, engine = "nlsLM", ...)
```

## `nl_global_start` — Global genetic-algorithm search for nonlinear starting values

```r
nl_global_start( formula, data, lower, upper, pop_size = 100, maxiter = 1000, run = 100, seed = 20260817, local_search = TRUE, ... )
```

## `nl_gp_discrepancy` — Diagnose mechanistic-model discrepancy with a Gaussian process

```r
nl_gp_discrepancy( object, predictors, newdata = NULL, covtype = "matern5_2", ... )
```

## `nl_identify` — Assess local parameter identifiability

```r
nl_identify(object, eps = 1e-06, profile_grid = NULL, profile_level = 0.95, tol = 1e-08, sigma = NULL)
```

## `nl_influence` — Leave-one-out influence analysis

```r
nl_influence(object, max_cases = Inf)
```

## `nl_interpret_parameters` — Interpret registered nonlinear model parameters

```r
nl_interpret_parameters(model, parameters, x_unit = "X", y_unit = "Y", support = NULL, lang = c("en", "pt"))
```

## `nl_list_engines` — List registered engines

```r
nl_list_engines()
```

## `nl_lrt` — Likelihood-ratio test for explicitly nested models

```r
nl_lrt(reduced, full, nested=FALSE, test=c("F","LRT"))} \arguments{ \item{reduced}{Reduced `nlrfit`.} \item{full}{Full `nlrfit`.} \item{nested}{Must be explicitly set to `TRUE`; otherwise the test is blocked.} \item{test}{Approximate nonlinear F test or asymptotic Gaussian likelihood-ratio test.}
```

## `nl_mean_variance` — Joint nonlinear mean-variance regression

```r
nl_mean_variance( mean_formula, variance_formula, data, start_mean, start_variance, method = "BFGS", control = list(maxit = 5000) )
```

## `nl_measurement_error` — Nonlinear errors-in-variables regression

```r
nl_measurement_error( formula, data, start, predictor, sd_x, sd_y, lower = -Inf, upper = Inf, control = list(maxit = 5000) )
```

## `nl_migrate_fit` — Migrate a supported legacy nonlinear fit

```r
nl_migrate_fit(object)} \arguments{\item{object}{A trusted nlrfit object, for example from a local RDS file.}} \value{An nlrfit with the current object schema, or an error requiring refit.} \description{Validate a current fit or migrate an eligible 03C/03D built-in NLS fit without refitting. Original execution identity and evidence are preserved.} \details{Requires the original sample mapping, backend record, convergence evidence and matching R/backend versions. Unsupported legacy objects require a refit. RDS files from untrusted sources must not be loaded. No scientific certification is implied.} \references{Peng RD (2011) Reproducible Research in Computational Science. Science 334(6060):1226-1227. doi:10.1126/science.1213847. Wickham H et al. (2019) Welcome to the Tidyverse. Journal of Open Source Software 4(43):1686. doi:10.21105/joss.01686.} \examples{ # Example 1: validate a current fit in memory (no refit) library(nlrFlow) d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15)) f <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls") nl_migrate_fit(f) # Example 2: round-trip through a local RDS file, then migrate library(nlrFlow) d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15)) f <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls") path <- tempfile(fileext=".rds") saveRDS(f, path) restored <- nl_migrate_fit(readRDS(path)); unlink(path) restored # Example 3: fit carrying explicit design metadata library(nlrFlow) d <- data.frame(x=1:15, y=4*(1-exp(-0.3*(1:15))) + 0.01*cos(1:15)) d$id <- seq_len(nrow(d)) g <- nl_fit(y ~ a*(1-exp(-k*x)), d, start=list(a=3, k=0.2), engine="nls", design=list(type="custom", experimental_unit="id", observational_unit="id", resampling_unit="id")) nl_migrate_fit(g)
```

## `nl_missing_physics` — Extract and summarize the missing mechanism learned by a UDE

```r
nl_missing_physics(object, state = NULL, threshold = 0.25)
```

## `nl_mixed` — Fit nonlinear mixed-effects models

```r
nl_mixed( model, data, fixed, random, groups = NULL, start, correlation = NULL, weights = NULL, method = "ML", ... )
```

## `nl_model_average` — Average nonlinear conditional-mean predictions

```r
nl_model_average(fits,newdata=NULL,method=c("AICc","AIC","equal","stacking"),k=5,group=NULL,seed=20260817,fold_id=NULL,target=c("auto","new_row","new_group","future"),time=NULL,initial=NULL,gap=0L,prespecified=FALSE,unit_weighting=c("row","unit"),uncertainty=c("between","delta_mixture"),allow_failed=FALSE)} \arguments{ \item{fits}{A named list of nlrfit objects or an nlrfit_list.} \item{newdata}{Prediction data; defaults to the original sample.} \item{method}{Weighting method: AICc, AIC, equal, or stacking.} \item{k}{Number of validation folds for stacking.} \item{group}{Independent-unit column or vector.} \item{seed}{Fold allocation seed.} \item{fold_id}{Explicit shared non-temporal fold assignments.} \item{target}{Validation target passed to nl_cv.} \item{time}{Time column or vector for future validation.} \item{initial}{Initial distinct time count.} \item{gap}{Distinct time points excluded before each future block.} \item{prespecified}{Declaration of outcome-independent procedure.} \item{unit_weighting}{For stacking, equal rows or equal held-out units.} \item{uncertainty}{Between-model spread only or optional delta-method mixture moments of conditional means.} \item{allow_failed}{Explicitly allow combination conditional on retained candidates.}
```

## `nl_model_info` — Inspect one nonlinear model

```r
nl_model_info(model)
```

## `nl_models` — List registered nonlinear models

```r
nl_models()
```

## `nl_multistart` — Multistart nonlinear least-squares search

```r
nl_multistart( formula, data, start_lower, start_upper, iter = 250, lhstype = c("shotgun", "random", "improved", "maximin", "genetic"), convergence_count = 100, seed = 20260817, ... )
```

## `nl_neural_ode` — Fit a Neural ODE to an agronomic dynamic trajectory

```r
nl_neural_ode( data, time, states, covariates = character(), hidden = c(16, 16), activation = "tanh", maxiters = 500, learning_rate = 0.01, weight_decay = 0, refine = TRUE, seed = 20260817, julia = NULL, output_dir = NULL, dry_run = FALSE, validation_after = NULL, future_covariates_known = FALSE, nonnegative = character() )
```

## `nl_next_measurement` — Select the next informative nonlinear measurement

```r
nl_next_measurement( formula, data_template, parameters, predictor, candidates, existing, criterion = c("D", "A", "E", "c"), sigma = 1, c_vector = NULL )
```

## `nl_ode_fit` — Fit a deterministic dynamic model with known observation errors

```r
nl_ode_fit(state, times, func, start, observations, jac_state = NULL, jac_parm = NULL, step = 1e-04, rtol = 1e-09, atol = 1e-09, control = list(), gradient_tol = 0.001)
```

## `nl_ode_sensitivity` — Local parameter sensitivity of a deterministic ODE

```r
nl_ode_sensitivity(state,times,func,parms,method=c("forward","finite_difference"), jac_state=NULL,jac_parm=NULL,step=1e-4,rtol=1e-9,atol=1e-9)} \arguments{ \item{state}{Named finite initial state vector, independent of parameters.} \item{times}{Finite strictly monotone output times, starting at the initial time.} \item{func}{Deterministic R function returning a list whose first element is the derivative vector in state order.} \item{parms}{Named finite numeric parameter vector on unconstrained coordinates.} \item{method}{Forward sensitivity or finite differences of complete solutions.} \item{jac_state}{Optional function of t, state, parms returning a matrix with state names on both axes.} \item{jac_parm}{Optional function of t, state, parms returning a matrix with state rows and parameter columns.} \item{step}{Positive relative central difference step (scaled by max of one and coordinate magnitude).} \item{rtol}{Positive scalar LSODA relative tolerance.} \item{atol}{Positive scalar LSODA absolute tolerance for states and sensitivities.}
```

## `nl_ode_solve` — Solve a deterministic ODE model

```r
nl_ode_solve(state, times, func, parms, method = "lsoda", ..., audit = NULL)
```

## `nl_pinn` — Fit a physics-informed neural network (PINN)

```r
nl_pinn( data, problem = c("richards_1d", "logistic_growth", "first_order_nutrient"), time, response, depth = NULL, covariates = character(), parameters = numeric(), estimate_parameters = FALSE, hidden = c(24, 24), maxiters = 1500, strategy = c("weighted_interval", "grid"), collocation_points = 500, seed = 20260817, julia = NULL, output_dir = NULL, dry_run = FALSE, audit_points = NULL )
```

## `nl_plot` — Create publication-ready fitted-curve graphics

```r
nl_plot( object, newdata = NULL, interval = "confidence", level = 0.95, x = NULL, y = NULL, xlab = NULL, ylab = NULL, group = NULL, boot = NULL, raw_data = NULL, point_alpha = 0.65, point_size = 1.8, ..., color = NULL )
```

## `nl_plot_diagnostics` — Create a publication-ready diagnostic panel

```r
nl_plot_diagnostics(object, color = NULL)
```

## `nl_ppcheck` — Posterior predictive checks

```r
nl_ppcheck(object, ..., seed = NULL)
```

## `nl_practical_effect` — Assess practical relevance of prespecified scientific effects

```r
nl_practical_effect(effects, lower_margin, upper_margin, method = c("wald", "posterior"), alpha = .05, adjust = c("holm", "bonferroni", "none"), scale = c("difference", "log_ratio"), prespecified = FALSE)
```

## `nl_predict` — Predict from nonlinear models with uncertainty

```r
nl_predict( object, newdata = NULL, interval = c("none", "confidence", "prediction"), level = 0.95, nsim = 1000, boot = NULL, seed = 20260817, ..., band = c("pointwise", "simultaneous"), error_model = c("auto", "inverse_variance"), prediction_weights = NULL, method = c("simulation", "delta"), covariance = "model", cluster = NULL, simultaneous_method = c("auto", "bonferroni", "scheffe", "simulation"), transform = c("identity", "log"), new_variance = NULL, allow_extrapolation = TRUE, design_confirmed = FALSE, mixed_target = NULL, quadrature_order = 11L, mixed_confirmed = FALSE )
```

## `nl_propagate` — Deterministic uncertainty propagation by cubature-like sigma points

```r
nl_propagate(estimate, vcov, fun, level = 0.95, jitter = 1e-10, method = c("cubature", "mc", "qmc"), n = 1024L, batches = 8L, seed = 42L, transform = identity, domain = function(b) TRUE)
```

## `nl_quantile` — Fit nonlinear quantile regression

```r
nl_quantile(formula, data, start, tau = 0.5, ...)
```

## `nl_quantile_mixed` — Nonlinear quantile mixed-effects regression through qrNLMM

```r
nl_quantile_mixed(y, x, groups, initial, exprNL, covar = NA, tau = 0.5, ...)
```

## `nl_quantile_mixed_robust` — Robust penalized nonlinear quantile mixed-effects sensitivity fit

```r
nl_quantile_mixed_robust( formula, data, start, group, random_params = names(start), tau = 0.5, lambda = 1, smooth = 0.05, method = "BFGS", control = list() )
```

## `nl_register_engine` — Register a custom fitting engine

```r
nl_register_engine(name, fit_fn, predict_fn, validate_fn = NULL, version = "unspecified")
```

## `nl_report` — Generate a reproducible Markdown analysis report

```r
nl_report( object, file = "nlrFlow_report.md", title = "nlrFlow nonlinear regression report", include_session = TRUE, context = NULL )
```

## `nl_robust` — Fit robust nonlinear regression

```r
nl_robust(formula, data, start, method = "M", lower = -Inf, upper = Inf, ...)
```

## `nl_rtmb` — Fit nonlinear models by automatic differentiation with RTMB

```r
nl_rtmb( objective, parameters, random = NULL, optimize = TRUE, control = list(), silent = TRUE, ... )
```

## `nl_saemix` — Fit an SAEM nonlinear mixed-effects model

```r
nl_saemix( model_function, data, psi0, id, predictor, response, parameter_names, covariate_model = NULL, transform_par = rep(0, length(parameter_names)), ..., covariates = NULL, model_options = list(), data_options = list() )
```

## `nl_save_plot` — Save publication graphics

```r
nl_save_plot( plot, file, width = 180, height = 120, units = "mm", dpi = 600, alt_file = TRUE )
```

## `nl_sbc` — Simulation-based calibration for posterior algorithms

```r
nl_sbc(prior, simulate, methods, n_sim = 200L, n_draws = 99L, bins = 10L, level = .95, seed = 20260817L, quantity = function(theta, data) theta, thin_ranks = NULL, cache_dir = NULL) \method{plot}{nlr_sbc}(x, method, quantity, type = c("histogram", "ecdf_diff"), ...)
```

## `nl_sciml_available` — Check whether the optional Julia/SciML backend is available

```r
nl_sciml_available(julia = NULL, check_packages = FALSE)
```

## `nl_sciml_diagnose` — Diagnose Neural ODE, UDE, and PINN fits

```r
nl_sciml_diagnose( object, thresholds = c(rmse_ratio = 0.2, physics_loss = 0.05, neural_fraction = 0.5), seed_fits = NULL )
```

## `nl_sciml_info` — Inspect the SciML backend map

```r
nl_sciml_info()
```

## `nl_sciml_interpret` — Interpret sampled SciML trajectories and derivative contributions

```r
nl_sciml_interpret(object, seed_fits = NULL, atol = 1e-8, rtol = 1e-6)
```

## `nl_sciml_setup` — Prepare or install the optional Julia SciML environment

```r
nl_sciml_setup( install = FALSE, julia = NULL, env_dir = .nl_sciml_project() )
```

## `nl_select` — Select the preferred candidate model

```r
nl_select(fits, criterion=c("AICc","AIC","BIC","RMSE","CV_RMSE","CV_unit_RMSE","CV_MAE","CV_unit_MAE"), k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE)} \arguments{ \item{fits}{An `nlrfit_list` or named list of `nlrfit` objects.} \item{criterion}{Ranking criterion.} \item{k}{Folds when `criterion = "CV_RMSE"`.} \item{group}{Optional independent-unit column or row-aligned identifiers.} \item{seed}{Fold allocation seed.} \item{fold_id}{Optional explicit row-aligned fold assignments.} \item{target}{Validation target passed to `nl_cv()`.} \item{time}{Time column or vector for future validation.} \item{initial}{Initial distinct time count.} \item{gap}{Distinct time points excluded before each future block.} \item{prespecified}{Declaration of outcome-independent specification and preprocessing.} \item{allow_failed}{Explicitly permit a ranking conditional on retained candidates when `nl_fit_many()` recorded failures.}
```

## `nl_sensitivity` — Global sensitivity analysis for nonlinear model outputs

```r
nl_sensitivity( model_fun, ranges, method = c("local", "morris", "sobol"), summary_fun = mean, n = 500, delta = 0.05, seed = 20260817, B = 0L )
```

## `nl_sequential_discovery` — Sequential experimental design for model discovery and discrimination

```r
nl_sequential_discovery( fits, data_template, predictor, candidates, model_weights = NULL, existing = NULL, min_distance = 0, n_points = 1, noise_adjust = TRUE )
```

## `nl_simulate` — Simulate nonlinear scientific datasets

```r
nl_simulate( model, x, parameters, sigma = 1, distribution = c("gaussian", "student"), hetero_power = 0, group = NULL, group_effects = NULL, seed = 20260817 )
```

## `nl_start` — Generate starting values

```r
nl_start(data, response, predictor, model, strategy = c("heuristic", "adaptive", "random", "lhs", "grid", "varpro"), control = list(), diagnostics = FALSE)
```

## `nl_state_space` — Fit a continuous-time stochastic state-space model through ctsmTMB

```r
nl_state_space(model, data, method = "ekf", ...)
```

## `nl_structural_identify` — Screen local structural identifiability of a nonlinear mean function

```r
nl_structural_identify( formula, data, parameters, rel_step = sqrt(.Machine$double.eps), tol = 1e-08 )
```

## `nl_surrogate` — Fit a surrogate for an expensive nonlinear simulator

```r
nl_surrogate(parameters, response, method = c("gp", "quadratic"), ...)
```

## `nl_surrogate_validate` — Validate a nonlinear surrogate on independent simulator runs

```r
nl_surrogate_validate(object, parameters, response, level = 0.95)
```

## `nl_symbolic` — Symbolic regression through PySR

```r
nl_symbolic( data, response, predictors, niterations = 200, binary_operators = c("+", "-", "*", "/"), unary_operators = c("exp", "log", "sqrt"), maxsize = 20, model_selection = c("best", "accuracy", "score"), python_env = NULL, seed = 20260817, ..., validation_rows = NULL )
```

## `nl_table` — Create scientific result tables

```r
nl_table( object, type = c("parameters", "fit", "diagnostics", "derived", "native"), render = c("data.frame", "gt", "csv", "xlsx", "html", "pdf", "png", "latex", "rtf", "docx", "tinytable", "flextable"), file = NULL, ..., section = NULL, style = c("plain", "journal"), digits = 3L, caption = NULL )
```

## `nl_teach` — Teach a registered nonlinear model

```r
nl_teach(model)
```

## `nl_truncated` — Truncated nonlinear Gaussian regression

```r
nl_truncated( formula, data, start, lower = -Inf, upper = Inf, sigma_start = 1, control = list(maxit = 5000) )
```

## `nl_tutor` — Launch or return the nonlinear-regression tutor

```r
nl_tutor(interactive = FALSE)
```

## `nl_ude` — Fit a Universal Differential Equation (UDE)

```r
nl_ude( data, time, states, covariates = character(), template = c("generic", "crop_growth_rue", "fruit_growth", "nitrogen_uptake", "soil_carbon"), known_parameters = numeric(), known_rhs = NULL, neural_scale = 1, hidden = c(16, 16), maxiters = 600, learning_rate = 0.01, weight_decay = 1e-06, refine = TRUE, seed = 20260817, julia = NULL, output_dir = NULL, dry_run = FALSE, validation_after = NULL, future_covariates_known = FALSE, nonnegative = character() )
```

## `nl_ude_discover` — Discover symbolic equations from a learned UDE correction

```r
nl_ude_discover( object, predictors, state = NULL, niterations = 200, binary_operators = c("+", "-", "*", "/"), unary_operators = c("exp", "log", "sqrt"), maxsize = 18, seed = 20260817, parallelism = c("serial", "multithreading"), deterministic = TRUE, julia = NULL, output_dir = NULL, dry_run = FALSE, validation_after = NULL )
```

## `nl_validate_candidate` — Validate a candidate nonlinear equation against scientific constraints

```r
nl_validate_candidate( object, predictor, constraints = list(), grid_n = 200, extrapolation = 0.1, k = 5, template = NULL, tolerance = 1e-08 )
```

## `nl_wizard` — Interactive analysis wizard

```r
nl_wizard(data = NULL, response = NULL, predictor = NULL)
```

## `tidy` — Tidy and glance summaries for nlrFlow objects

```r
tidy(x, ...)
```
