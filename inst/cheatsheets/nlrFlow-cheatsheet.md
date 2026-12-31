# nlrFlow 1.1.0 — Cheatsheet (Palette D Contraste editorial)

102 exports • 27 registered models • MIT • R >= 4.2.0 • `remotes::install_github("wep69/nlrFlow")`

Workflow: Audit → Starts → Fit → Diagnose → Infer → Report. Optional engines are Suggests; absence is a clear error, never a silent fallback.


## 1. Overview: auditable nonlinear workflow

- `%>%` — Pipe operator (magrittr re-export)
  `lhs %>% rhs`
- `tidy` — Tidy summaries for nlrFlow objects
  `tidy(x, ...)`
- `glance` — Glance summaries for nlrFlow objects
  `glance(x, ...)`

## 2. Data, model library and starting values

- `nl_data` — Load a packaged teaching dataset
  `nl_data(name)`
- `nl_models` — List registered nonlinear models
  `nl_models()`
- `nl_model_info` — Inspect one nonlinear model
  `nl_model_info(model)`
- `nl_start` — Generate starting values
  `nl_start(data, response, predictor, model, strategy = c("heuristic", "adaptive", "random", "lhs", "grid", "varpro"), control = list(), diagnostics = FALSE)`
- `nl_global_start` — Global genetic-algorithm search for nonlinear starting values
  `nl_global_start( formula, data, lower, upper, pop_size = 100, maxiter = 1000, run = 100, seed = 20260817, local_search = TRUE, ... )`
- `nl_multistart` — Multistart nonlinear least-squares search
  `nl_multistart( formula, data, start_lower, start_upper, iter = 250, lhstype = c("shotgun", "random", "improved", "maximin", "genetic"), convergence_count = 100, seed = 20260817, ... )`

## 3. Audit, capabilities and engines

- `nl_audit` — Audit data for nonlinear regression
  `nl_audit(data, response, predictor, group = NULL, design = NULL)`
- `nl_capabilities` — Inspect backend capabilities
  `nl_capabilities()`
- `nl_list_engines` — List registered engines
  `nl_list_engines()`
- `nl_register_engine` — Register a custom fitting engine
  `nl_register_engine(name, fit_fn, predict_fn, validate_fn = NULL, version = "unspecified")`
- `nl_doctor` — Check the local nlrFlow scientific environment
  `nl_doctor()`
- `nl_cache_info` — Show cache size
  `nl_cache_info()`
- `nl_cache_clear` — Clear all cached results
  `nl_cache_clear()`

## 4. Core fitting and candidate sets

- `nl_fit` — Fit a nonlinear regression model
  `nl_fit( formula = NULL, data, start = NULL, engine = c("nlsLM", "nls", "multistart", "gnls", "robust", "quantile"), model = NULL, response = NULL, predictor = NULL, lower = -Inf, upper = Inf, weights = NULL, correlation = NULL, params = NULL, tau = 0.5, ..., design = NULL )`
- `nl_fit_many` — Fit multiple candidate nonlinear models
  `nl_fit_many(data, response, predictor, models, engine = "nlsLM", ...)`
- `nl_migrate_fit` — Migrate a supported legacy nonlinear fit
  `nl_migrate_fit(object)`
- `nl_simulate` — Simulate nonlinear scientific datasets
  `nl_simulate( model, x, parameters, sigma = 1, distribution = c("gaussian", "student"), hetero_power = 0, group = NULL, group_effects = NULL, seed = 20260817 )`
- `nl_teach` — Teach a registered nonlinear model
  `nl_teach(model)`

## 5. Robust and quantile regression

- `nl_robust` — Fit robust nonlinear regression
  `nl_robust(formula, data, start, method = "M", lower = -Inf, upper = Inf, ...)`
- `nl_quantile` — Fit nonlinear quantile regression
  `nl_quantile(formula, data, start, tau = 0.5, ...)`
- `nl_quantile_mixed` — Nonlinear quantile mixed-effects regression through qrNLMM
  `nl_quantile_mixed(y, x, groups, initial, exprNL, covar = NA, tau = 0.5, ...)`
- `nl_quantile_mixed_robust` — Robust penalized nonlinear quantile mixed-effects sensitivity fit
  `nl_quantile_mixed_robust( formula, data, start, group, random_params = names(start), tau = 0.5, lambda = 1, smooth = 0.05, method = "BFGS", control = list() )`

## 6. Nonlinear mixed effects

- `nl_mixed` — Fit nonlinear mixed-effects models
  `nl_mixed( model, data, fixed, random, groups = NULL, start, correlation = NULL, weights = NULL, method = "ML", ... )`
- `nl_saemix` — Fit an SAEM nonlinear mixed-effects model
  `nl_saemix( model_function, data, psi0, id, predictor, response, parameter_names, covariate_model = NULL, transform_par = rep(0, length(parameter_names)), ..., covariates = NULL, model_options = list(), data_options = list() )`
- `nl_dynamic` — Fit or solve advanced dynamic nonlinear mixed models
  `nl_dynamic(model, data, est = "saem", control = list(), ...)`

## 7. Intervals, regions and contrasts

- `nl_confint` — Confidence intervals for nonlinear model parameters
  `nl_confint( object, method = c("wald", "profile", "bootstrap", "posterior"), level = 0.95, boot = NULL, bootstrap_interval = c("percentile", "bca", "basic", "studentized"), covariance = c("model", "HC0", "HC1", "HC2", "HC3", "CR0", "CR1"), cluster = NULL, profile_grid = NULL )`
- `nl_confregion` — Joint nonlinear parameter confidence region
  `nl_confregion(object, n = 1000, expansion = 1.5)`
- `nl_contrast` — Linear contrasts of nonlinear parameters
  `nl_contrast(object, L = NULL, level = 0.95, covariance = "model", cluster = NULL, null = 0, adjust = "none", joint = FALSE, functional = NULL, gradient = NULL, design_confirmed = FALSE)`
- `nl_curve_contrast` — Compare scientific curve quantities in a common nonlinear fit
  `nl_curve_contrast(object, predictor, targets, reference, quantities = c("response", "AUC"), scale = c("difference", "ratio"), level = .95, covariance = "model", cluster = NULL, adjust = "holm", joint = FALSE, design_confirmed = FALSE)`
- `nl_curve_test` — Compare nested curve specifications
  `nl_curve_test(reduced, full = NULL, nested = FALSE, newdata = NULL, reference = NULL, level = 0.95, covariance = "model", cluster = NULL, adjust = "holm", joint = FALSE, design_confirmed = FALSE)`
- `nl_lrt` — Likelihood-ratio test for explicitly nested models
  `nl_lrt(reduced, full, nested=FALSE, test=c("F","LRT"))`
- `nl_practical_effect` — Assess practical relevance of prespecified scientific effects
  `nl_practical_effect(effects, lower_margin, upper_margin, method = c("wald", "posterior"), alpha = .05, adjust = c("holm", "bonferroni", "none"), scale = c("difference", "log_ratio"), prespecified = FALSE)`

## 8. Bootstrap inference

- `nl_boot` — Bootstrap nonlinear regression
  `nl_boot( object, R = 999, type = c("case", "residual", "parametric", "cluster", "wild", "stratified", "hierarchical", "wild_cluster", "moving_block", "circular_block", "stationary", "parametric_hierarchical", "reb"), cluster = NULL, seed = 20260817, error_model = c("auto", "inverse_variance"), keep_resamples = FALSE, strata = NULL, hierarchy = NULL, design_confirmed = FALSE, wild_distribution = c("rademacher", "mammen", "webb", "norm", "gamma"), leverage = c("none", "HC2", "HC3"), time = NULL, block_length = NULL, dependence_confirmed = FALSE, reb_type = 0L, reb_scale = c("identity", "log"), warm_start = FALSE, fallback_engine = c("none", "nlsLM", "gslnls", "nlsr"), failure_alert = 0.05, parallel = c("serial", "future"), workers = NULL )`

## 9. Derived quantities and interpretation

- `nl_derive` — Derive biological quantities from a fitted curve
  `nl_derive( object, predictor = NULL, grid = NULL, quantities = c("AGR", "RGR", "inflection", "AGRmax", "t50", "AUC"), boot = NULL, level = 0.95, nsim = 1000, ..., derive_control = list(), uncertainty = c("default", "delta"), covariance = "model", cluster = NULL )`
- `nl_curve_features` — Describe rates and finite-support curve characteristics
  `nl_curve_features(model, parameters, grid, threshold = NULL, x_unit = "X", y_unit = "Y")`
- `nl_interpret_parameters` — Interpret registered nonlinear model parameters
  `nl_interpret_parameters(model, parameters, x_unit = "X", y_unit = "Y", support = NULL, lang = c("en", "pt"))`
- `nl_decision` — Scenario-based agronomic and economic decisions on a finite dose grid
  `nl_decision(dose, yield, product_price, input_cost, weights=NULL, additional_cost=0, feasible=NULL, objective=c("expected_margin","lower_tail","minimax_regret"), tail_prob=.1, min_yield=NULL, min_margin=NULL, min_probability=.9, tie_tol=0)`

## 10. Diagnostics and identifiability

- `nl_diagnose` — Diagnose a nonlinear fit
  `nl_diagnose(object, lag = 5)`
- `nl_curvature` — Bates-Watts-style nonlinear curvature diagnostics
  `nl_curvature(object, predictor = NULL, level = 0.95, ..., curvature_engine = c("IPEC", "local"), curvature_step = 0.001)`
- `nl_influence` — Leave-one-out influence analysis
  `nl_influence(object, max_cases = Inf)`
- `nl_identify` — Assess local parameter identifiability
  `nl_identify(object, eps = 1e-06, profile_grid = NULL, profile_level = 0.95, tol = 1e-08, sigma = NULL)`
- `nl_structural_identify` — Screen local structural identifiability of a nonlinear mean function
  `nl_structural_identify( formula, data, parameters, rel_step = sqrt(.Machine$double.eps), tol = 1e-08 )`
- `nl_gp_discrepancy` — Diagnose mechanistic-model discrepancy with a Gaussian process
  `nl_gp_discrepancy( object, predictors, newdata = NULL, covtype = "matern5_2", ... )`

## 11. Comparison, selection and averaging

- `nl_compare` — Compare fitted nonlinear models
  `nl_compare(fits, ..., cv=FALSE, k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE)`
- `nl_select` — Select the preferred candidate model
  `nl_select(fits, criterion=c("AICc","AIC","BIC","RMSE","CV_RMSE","CV_unit_RMSE","CV_MAE","CV_unit_MAE"), k=5, group=NULL, seed=20260817, fold_id=NULL, target=c("auto","new_row","new_group","future"), time=NULL, initial=NULL, gap=0L, prespecified=FALSE, allow_failed=FALSE)`
- `nl_discriminate` — Discriminate among competing nonlinear models
  `nl_discriminate( fits, predictor, constraints = list(), grid_n = 200, extrapolation = 0.1, k = 5 )`
- `nl_model_average` — Average nonlinear conditional-mean predictions
  `nl_model_average(fits,newdata=NULL,method=c("AICc","AIC","equal","stacking"),k=5,group=NULL,seed=20260817,fold_id=NULL,target=c("auto","new_row","new_group","future"),time=NULL,initial=NULL,gap=0L,prespecified=FALSE,unit_weighting=c("row","unit"),uncertainty=c("between","delta_mixture"),allow_failed=FALSE)`
- `nl_cv` — Target-aware predictive cross-validation
  `nl_cv(object,k=5,seed=20260817,group=NULL,fold_id=NULL, target=c("auto","new_row","new_group","future"),time=NULL, initial=NULL,gap=0L,prespecified=FALSE)`

## 12. Prediction, conformal and propagation

- `nl_predict` — Predict from nonlinear models with uncertainty
  `nl_predict( object, newdata = NULL, interval = c("none", "confidence", "prediction"), level = 0.95, nsim = 1000, boot = NULL, seed = 20260817, ..., band = c("pointwise", "simultaneous"), error_model = c("auto", "inverse_variance"), prediction_weights = NULL, method = c("simulation", "delta"), covariance = "model", cluster = NULL, simultaneous_method = c("auto", "bonferroni", "scheffe", "simulation"), transform = c("identity", "log"), new_variance = NULL, allow_extrapolation = TRUE, design_confirmed = FALSE, mixed_target = NULL, quadrature_order = 11L, mixed_confirmed = FALSE )`
- `nl_conformal` — Split conformal prediction for nonlinear regression
  `nl_conformal(object, newdata = NULL, alpha = 0.05, calibration_fraction = 0.25, seed = 20260817, indices = NULL, prespecified = FALSE)`
- `nl_conformal_group` — Cluster-aware and Mondrian conformal prediction
  `nl_conformal_group(object, cluster, newdata = NULL, strata = NULL, alpha = 0.05, calibration_fraction = 0.25, min_scores = 5L, seed = 20260817, prespecified = FALSE, target = c("joint", "random_row"), calibration_clusters = NULL, scale = NULL, evaluate = FALSE)`
- `nl_propagate` — Deterministic uncertainty propagation by cubature-like sigma points
  `nl_propagate(estimate, vcov, fun, level = 0.95, jitter = 1e-10, method = c("cubature", "mc", "qmc"), n = 1024L, batches = 8L, seed = 42L, transform = identity, domain = function(b) TRUE)`

## 13. Bayesian nonlinear models

- `nl_bayes` — Fit Bayesian nonlinear models
  `nl_bayes( formula, data, prior = NULL, family = stats::gaussian(), backend = "rstan", require_prior = TRUE, ..., scale_priors = NULL, algorithm = NULL, pathfinder_init = FALSE )`
- `nl_bayes_approx` — Fast approximate Bayesian inference
  `nl_bayes_approx(model, method = c("laplace", "advi"), ..., variational_family = NULL)`
- `nl_bayes_compare` — Compare Bayesian nonlinear models with PSIS-LOO
  `nl_bayes_compare(fits, method = c("stacking", "pseudobma"), moment_match = FALSE, reloo = FALSE, ..., independent_rows = FALSE, seed = NULL, kfold = NULL)`
- `nl_bayes_diagnose` — Diagnose Bayesian nonlinear sampling
  `nl_bayes_diagnose(object, rhat_threshold = 1.01, ess_threshold = 400, ebfmi_threshold = 0.3, sensitivity = c("none", "priorsense"), sensitivity_args = list())`
- `nl_ppcheck` — Posterior predictive checks
  `nl_ppcheck(object, ..., seed = NULL)`
- `nl_abc` — Approximate Bayesian computation for nonlinear simulators
  `nl_abc( observed, simulator, prior_sampler, summary_fun, n_sim = 10000, tolerance = 0.01, seed = 20260817, scale = NULL, epsilon = NULL, strict = FALSE )`
- `nl_sbc` — Simulation-based calibration for posterior algorithms
  `nl_sbc(prior, simulate, methods, n_sim = 200L, n_draws = 99L, bins = 10L, level = .95, seed = 20260817L, quantity = function(theta, data) theta, thin_ranks = NULL, cache_dir = NULL) \method{plot}{nlr_sbc}(x, method, quantity, type = c("histogram", "ecdf_diff"), ...)`

## 14. Automatic differentiation and RTMB

- `nl_ad` — Evaluate an RTMB objective and its automatic gradient
  `nl_ad(objective, parameters, at = NULL, hessian = TRUE, ...)`
- `nl_rtmb` — Fit nonlinear models by automatic differentiation with RTMB
  `nl_rtmb( objective, parameters, random = NULL, optimize = TRUE, control = list(), silent = TRUE, ... )`
- `nl_bayes_rtmb` — Run inference for a BayesRTMB model
  `nl_bayes_rtmb( model, method = c("optimize", "sample", "variational", "classic"), ..., backend_args = list() )`

## 15. Censoring, truncation and measurement error

- `nl_censored` — Censored nonlinear Gaussian regression
  `nl_censored( formula, data, start, status, lower = -Inf, upper = Inf, sigma_start = NULL, control = list(maxit = 5000) )`
- `nl_truncated` — Truncated nonlinear Gaussian regression
  `nl_truncated( formula, data, start, lower = -Inf, upper = Inf, sigma_start = 1, control = list(maxit = 5000) )`
- `nl_measurement_error` — Nonlinear errors-in-variables regression
  `nl_measurement_error( formula, data, start, predictor, sd_x, sd_y, lower = -Inf, upper = Inf, control = list(maxit = 5000) )`
- `nl_mean_variance` — Joint nonlinear mean-variance regression
  `nl_mean_variance( mean_formula, variance_formula, data, start_mean, start_variance, method = "BFGS", control = list(maxit = 5000) )`

## 16. Optimal design and sequential discovery

- `nl_design` — Locally optimal nonlinear experimental design
  `nl_design( formula, data_template, parameters, predictor, candidates, n_points, criterion = c("D", "A", "E", "c"), sigma = 1, c_vector = NULL, existing = NULL )`
- `nl_next_measurement` — Select the next informative nonlinear measurement
  `nl_next_measurement( formula, data_template, parameters, predictor, candidates, existing, criterion = c("D", "A", "E", "c"), sigma = 1, c_vector = NULL )`
- `nl_sequential_discovery` — Sequential experimental design for model discovery and discrimination
  `nl_sequential_discovery( fits, data_template, predictor, candidates, model_weights = NULL, existing = NULL, min_distance = 0, n_points = 1, noise_adjust = TRUE )`
- `nl_dynamic_design` — Optimize measurement times for a dynamic SciML model
  `nl_dynamic_design( object, candidates, n_points = 3, criterion = c("curvature", "discrimination", "uncertainty", "information"), min_distance = 0, dimension = c("time", "depth"), sensitivities = NULL, observation_sd = 1, prior_precision = NULL, state = NULL )`
- `nl_control` — Optimize a bounded dynamic control schedule
  `nl_control( object, control_covariate, control_times, lower, upper, target_state, input_penalty = 0.01, initial = NULL, maxiters = 300, julia = NULL, output_dir = NULL, dry_run = FALSE )`

## 17. ODEs and state-space models

- `nl_ode_solve` — Solve a deterministic ODE model
  `nl_ode_solve(state, times, func, parms, method = "lsoda", ..., audit = NULL)`
- `nl_ode_fit` — Fit a deterministic dynamic model with known observation errors
  `nl_ode_fit(state, times, func, start, observations, jac_state = NULL, jac_parm = NULL, step = 1e-04, rtol = 1e-09, atol = 1e-09, control = list(), gradient_tol = 0.001)`
- `nl_ode_sensitivity` — Local parameter sensitivity of a deterministic ODE
  `nl_ode_sensitivity(state,times,func,parms,method=c("forward","finite_difference"), jac_state=NULL,jac_parm=NULL,step=1e-4,rtol=1e-9,atol=1e-9)`
- `nl_state_space` — Fit a continuous-time stochastic state-space model through ctsmTMB
  `nl_state_space(model, data, method = "ekf", ...)`
- `nl_error_decompose` — Decompose process and observation uncertainty in a state-space fit
  `nl_error_decompose(object, process_parameters = NULL, observation_parameters = NULL, fixed_parameters = NULL)`

## 18. SciML: Neural ODE, UDE and PINN

- `nl_sciml_available` — Check whether the optional Julia/SciML backend is available
  `nl_sciml_available(julia = NULL, check_packages = FALSE)`
- `nl_sciml_setup` — Prepare or install the optional Julia SciML environment
  `nl_sciml_setup( install = FALSE, julia = NULL, env_dir = .nl_sciml_project() )`
- `nl_sciml_info` — Inspect the SciML backend map
  `nl_sciml_info()`
- `nl_neural_ode` — Fit a Neural ODE to an agronomic dynamic trajectory
  `nl_neural_ode( data, time, states, covariates = character(), hidden = c(16, 16), activation = "tanh", maxiters = 500, learning_rate = 0.01, weight_decay = 0, refine = TRUE, seed = 20260817, julia = NULL, output_dir = NULL, dry_run = FALSE, validation_after = NULL, future_covariates_known = FALSE, nonnegative = character() )`
- `nl_ude` — Fit a Universal Differential Equation (UDE)
  `nl_ude( data, time, states, covariates = character(), template = c("generic", "crop_growth_rue", "fruit_growth", "nitrogen_uptake", "soil_carbon"), known_parameters = numeric(), known_rhs = NULL, neural_scale = 1, hidden = c(16, 16), maxiters = 600, learning_rate = 0.01, weight_decay = 1e-06, refine = TRUE, seed = 20260817, julia = NULL, output_dir = NULL, dry_run = FALSE, validation_after = NULL, future_covariates_known = FALSE, nonnegative = character() )`
- `nl_pinn` — Fit a physics-informed neural network (PINN)
  `nl_pinn( data, problem = c("richards_1d", "logistic_growth", "first_order_nutrient"), time, response, depth = NULL, covariates = character(), parameters = numeric(), estimate_parameters = FALSE, hidden = c(24, 24), maxiters = 1500, strategy = c("weighted_interval", "grid"), collocation_points = 500, seed = 20260817, julia = NULL, output_dir = NULL, dry_run = FALSE, audit_points = NULL )`
- `nl_sciml_diagnose` — Diagnose Neural ODE, UDE, and PINN fits
  `nl_sciml_diagnose( object, thresholds = c(rmse_ratio = 0.2, physics_loss = 0.05, neural_fraction = 0.5), seed_fits = NULL )`
- `nl_sciml_interpret` — Interpret sampled SciML trajectories and derivative contributions
  `nl_sciml_interpret(object, seed_fits = NULL, atol = 1e-8, rtol = 1e-6)`

## 19. Symbolic discovery, sensitivity and surrogates

- `nl_discover` — Knowledge-guided nonlinear equation discovery
  `nl_discover( data, response, predictor, models = character(), candidate_formulas = list(), candidate_starts = list(), constraints = list(), engine = "nlsLM", k = 5, ... )`
- `nl_symbolic` — Symbolic regression through PySR
  `nl_symbolic( data, response, predictors, niterations = 200, binary_operators = c("+", "-", "*", "/"), unary_operators = c("exp", "log", "sqrt"), maxsize = 20, model_selection = c("best", "accuracy", "score"), python_env = NULL, seed = 20260817, ..., validation_rows = NULL )`
- `nl_validate_candidate` — Validate a candidate nonlinear equation against scientific constraints
  `nl_validate_candidate( object, predictor, constraints = list(), grid_n = 200, extrapolation = 0.1, k = 5, template = NULL, tolerance = 1e-08 )`
- `nl_missing_physics` — Extract and summarize the missing mechanism learned by a UDE
  `nl_missing_physics(object, state = NULL, threshold = 0.25)`
- `nl_ude_discover` — Discover symbolic equations from a learned UDE correction
  `nl_ude_discover( object, predictors, state = NULL, niterations = 200, binary_operators = c("+", "-", "*", "/"), unary_operators = c("exp", "log", "sqrt"), maxsize = 18, seed = 20260817, parallelism = c("serial", "multithreading"), deterministic = TRUE, julia = NULL, output_dir = NULL, dry_run = FALSE, validation_after = NULL )`
- `nl_sensitivity` — Global sensitivity analysis for nonlinear model outputs
  `nl_sensitivity( model_fun, ranges, method = c("local", "morris", "sobol"), summary_fun = mean, n = 500, delta = 0.05, seed = 20260817, B = 0L )`
- `nl_surrogate` — Fit a surrogate for an expensive nonlinear simulator
  `nl_surrogate(parameters, response, method = c("gp", "quadratic"), ...)`
- `nl_surrogate_validate` — Validate a nonlinear surrogate on independent simulator runs
  `nl_surrogate_validate(object, parameters, response, level = 0.95)`

## 20. Presentation, reporting and teaching

- `nl_plot` — Create publication-ready fitted-curve graphics
  `nl_plot( object, newdata = NULL, interval = "confidence", level = 0.95, x = NULL, y = NULL, xlab = NULL, ylab = NULL, group = NULL, boot = NULL, raw_data = NULL, point_alpha = 0.65, point_size = 1.8, ..., color = NULL )`
- `nl_plot_diagnostics` — Create a publication-ready diagnostic panel
  `nl_plot_diagnostics(object, color = NULL)`
- `nl_save_plot` — Save publication graphics
  `nl_save_plot( plot, file, width = 180, height = 120, units = "mm", dpi = 600, alt_file = TRUE )`
- `nl_table` — Create scientific result tables
  `nl_table( object, type = c("parameters", "fit", "diagnostics", "derived", "native"), render = c("data.frame", "gt", "csv", "xlsx", "html", "pdf", "png", "latex", "rtf", "docx", "tinytable", "flextable"), file = NULL, ..., section = NULL, style = c("plain", "journal"), digits = 3L, caption = NULL )`
- `nl_report` — Generate a reproducible Markdown analysis report
  `nl_report( object, file = "nlrFlow_report.md", title = "nlrFlow nonlinear regression report", include_session = TRUE, context = NULL )`
- `nl_tutor` — Launch or return the nonlinear-regression tutor
  `nl_tutor(interactive = FALSE)`
- `nl_wizard` — Interactive analysis wizard
  `nl_wizard(data = NULL, response = NULL, predictor = NULL)`
