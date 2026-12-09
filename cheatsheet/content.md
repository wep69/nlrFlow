# CS01 | Core workflow and model registry | V01, V02, V42
## 1 | From research question to fitted curve
### Define the contract
Specify the response and predictor units, experimental unit, treatment allocation, support and intended estimand. Repeated measurements on 12 plots are not 120 independent plots. Inspect missingness, impossible values and measurement limits before selecting a mean or error model. Aggregated means do not recover within-plot replication.
### Estimate a nonlinear mean
FORMULA: S(θ) = Σᵢ [yᵢ − m(xᵢ; θ)]²
Independent constant-variance Gaussian errors justify ordinary least squares. Nonlinear means can have multiple minima; a small objective does not establish the biological mechanism. Starting values are numerical guesses, not prior distributions.
### A reproducible first fit
CODE:
library(nlrFlow)
set.seed(42)
d <- data.frame(x=seq(0,30,length.out=50))
d$y <- 12*d$x/(4+d$x)+rnorm(50,sd=.15)
nl_audit(d,"y","x")
f <- nl_fit(data=d,model="michaelis_menten",
  response="y",predictor="x",engine="nls",
  start=list(Vmax=11,Km=3))
summary(f)
ENDCODE
Synthetic teaching data; no field inference.
### Read the fit before trusting it
Compare observed and fitted responses. Check residuals against dose, fitted value, experimental unit and order. Inspect parameter signs, physical limits, convergence and support. Record failures. A smooth curve, low residual error and finite coefficients do not establish identifiability. Use independent validation for prediction.
## 2 | Registry, initialization and selection
### Inspect and initialize
CODE:
nl_models()
nl_model_info("logistic")
nl_start(d,"y","x","michaelis_menten")
ENDCODE
Use a model's actual registry names and parameter conventions. Try informed starts and sensible parameter bounds; compare multistart results rather than taking the first success. Global search is not a certificate of a global optimum.
### Local optimization
FORMULA: m(θ + δ) ≈ m(θ) + Jδ
FORMULA: (JᵀJ + λI)δ = Jᵀr
For residual r = y − m, a damped Gauss-Newton step illustrates Levenberg-Marquardt geometry. Near-dependent Jacobian columns imply weakly identified directions. Parameter scaling and damping can help iteration but cannot create experimental information.
### Compare candidates on a common basis
CODE:
fits <- nl_fit_many(d,"y","x",
  c("michaelis_menten","mitscherlich"),
  engine="nls")
nl_compare(fits)
nl_select(fits,criterion="AICc")
ENDCODE
Continue from page 1. Record every failed candidate; rankings may be blocked until failures are addressed. Compare likelihoods only for compatible data and observation models.
### Decision gate
Audit → admissible mean → initialization → fit → diagnostics → uncertainty → validation → report. If a parameter is implausible, inspect support or reparameterize. If residual structure persists, reconsider the mean and dependence. If candidate predictions diverge outside support, report extrapolation rather than extending a confident narrative.
# CS02 | Agronomic and soil model families | V03, V05, V06, V07, V43
## 1 | Growth, saturation and dose response
### Sigmoidal growth
FORMULA: m(t) = A / [1 + exp(−(t−t₀)/s)]
Logistic: A = upper response, t₀ = half-response and inflection, s = predictor scale. Gompertz: xmid is the inflection, not the half-response. Richards: landmarks depend on shape nu. Chapman-Richards: exponent m changes curvature. Weibull growth: scale marks 1−exp(−1) of the increment.
### Saturation and decline
FORMULA: m(x) = Vx/(K+x)
Michaelis-Menten: Km is the half-saturation predictor; Vmax is the limit. Mitscherlich and monomolecular: inspect the zero-dose response and remaining increment. Hill and Emax: EC50 is a half-increment location. Exponential decay: half excess above the plateau. Power: coefficient depends on predictor units. Von Bertalanffy: b is a displacement factor.
### Fertilizer response and plateaus
Linear plateau: breakpoint. Quadratic plateau: the vertex −b1/(2b2) when b2 is negative. Neither is automatically an economic optimum. For a smooth yield function Y, an interior optimum satisfies product price × marginal yield = input price, subject to feasible doses and boundary checks. Use CS06 for scenario decisions.
### Compact point example
CODE:
p <- c(Asym=20,xmid=12,scal=3)
nl_interpret_parameters("logistic",p,
  x_unit="day",y_unit="g",support=c(0,30))
ENDCODE
At day 12 the response is 10 g; the peak derivative is 20/(4×3) ≈ 1.67 g/day. These are stipulated point values, not a confidence interval or fitted field result.
## 2 | Soil, physiology and nonmonotone responses
### Soil retention and sorption
Van Genuchten: 1/alpha is a characteristic suction magnitude, not a measured air-entry threshold. Use consistent signed head or suction and water-content units. Langmuir: half saturation at 1/K. Freundlich: exponent 1/n, no finite plateau. Convert water fraction to storage by multiplying by layer thickness in compatible length units.
### Photosynthesis and light
FORMULA: A = Amax·αI/(Amax + αI) − Rd
Rectangular hyperbola: Amax is gross saturation; net limit subtracts Rd. Nonrectangular hyperbola: curvature affects transition to saturation. With Amax = 20, α = 0.05 and Rd = 2, compensation is about 44.44 light units. Keep photon flux and CO₂ flux units separate.
### Peaks and dose inhibition
Gaussian peak: mu is location, sigma is width, not residual SD. Substrate inhibition: peak at sqrt(Km·Ki); Vmax is not the attained maximum. Four-parameter log-logistic: positive slope decreases response in the registered convention. Brain-Cousens: nominal EC50 is not necessarily the effective ED50. Check admissible branches and roots.
### Finite-support curve summary
CODE:
nl_curve_features("rectangular_hyperbola",
  c(Amax=20,alpha=.05,Rd=2),
  seq(0,800,length.out=101),threshold=0,
  x_unit="light",y_unit="CO2 flux")
ENDCODE
Thresholds are searched on a finite grid. Inspect refinement, range and crossing direction; do not call an endpoint a global optimum. See V43 for all 24 registry definitions.
# CS03 | Inference and resampling | V08, V13, V44
## 1 | Local uncertainty and nonlinear geometry
### Parameter covariance
FORMULA: V ≈ σ̂²(JᵀJ)⁻¹
The ordinary independent-error approximation needs a locally informative Jacobian and suitable residual model. A near-singular information matrix can make nominal standard errors misleading. Inspect profile shape and parameter correlation. A joint region is not the Cartesian product of marginal intervals.
### Derived quantities
FORMULA: Var[g(θ̂)] ≈ ∇gᵀV∇g
Keep covariance terms. For logistic peak growth A/(4s), the gradient is (1/(4s), −A/(4s²)). A positive covariance of A and s decreases the variance of this particular quantity. A point interpretation object is not an uncertainty estimate.
### Choose an interval deliberately
CODE:
# f: fitted nlrfit from CS01
nl_confint(f,method="wald",level=.95)
nl_confint(f,method="profile",level=.95)
nl_predict(f,newdata=data.frame(x=1:10),
  interval="confidence",level=.95)
ENDCODE
Methods depend on the fitted backend and its recorded covariance/refit contract. Profile intervals may be irregular or unbounded. Mean confidence intervals differ from future-observation prediction intervals.
### Diagnose before reporting
Use local identification and curvature diagnostics to flag weak directions, not to prove global identifiability. An influential high-dose observation may be essential to identify saturation. Inspect data provenance rather than removing it automatically. Report interval type, level, target and range.
## 2 | Bootstrap and dependence
### Match the resampling unit
Case: independent observations. Residual: appropriate error model. Parametric: simulate from the stated observation model. Cluster: independent units. Hierarchical: documented levels. Wild: heteroscedastic errors. Block: ordered dependent observations. Do not randomly split measurements from the same treatment unit across training and testing.
### Bootstrap protocol
CODE:
# Independent simulated observations (CS01)
b <- nl_boot(f,R=999,type="case",seed=42)
nl_confint(f,method="bootstrap",boot=b,
  bootstrap_interval="percentile")
ENDCODE
Check whether refitting is supported and count failed replicates. Percentile, basic, BCa and studentized intervals are distinct; availability depends on the stored result and method. A larger R reduces Monte Carlo noise, not bias from the wrong sampling model.
### Cluster and time restrictions
For repeated plots, preserve all observations of each sampled plot and its treatment structure. Cluster, hierarchical and block modes have design/dependence declarations and requirements. Choose block length from dependence and sensitivity analysis, not the best-looking interval. Few independent clusters limit precision.
### Interpret uncertainty in context
Use prespecified contrasts and retain joint uncertainty in the estimates. Compare pointwise versus simultaneous inference only for supported methods and the same target. Distinguish prediction error from parameter uncertainty. Save resampling seeds, design assumptions, replicate counts and failure reasons. Never treat an interval containing zero as evidence of equivalence.
# CS04 | Specialized and hierarchical models | V09, V10, V11, V24, V25
## 1 | Change the observation model, not the question
### Generalized nonlinear least squares
FORMULA: −2ℓ = log|Σ| + rᵀΣ⁻¹r + constant
GNLS can represent heteroscedasticity and correlation using nlme structures. Model the residual covariance jointly with the mean; a fan shape may indicate either variance or mean misspecification. Compare likelihood criteria only on comparable observations and likelihood scales.
### Resistant and quantile regression
FORMULA: ρτ(u) = u[τ − 1(u < 0)]
Quantile regression estimates conditional quantiles, not the conditional mean. Resistant loss limits sensitivity to extreme residuals; it does not automatically repair a wrong experimental unit or identify outliers as errors. Separate quantile fits can cross. Check calibration on independent units.
### Independent simulated example
CODE:
# d from CS01; independent teaching data
nl_fit(data=d,model="michaelis_menten",
  response="y",predictor="x",engine="quantile",
  start=list(Vmax=11,Km=3),tau=.5)
ENDCODE
Optional quantile backend required. Inspect the manual for installation and covariance support. Median response and mean response need not agree under asymmetric errors.
### Observation mechanism
Left censoring records an event Y ≤ L, not a true value L. Truncation removes observations outside the sampling domain and requires conditional likelihood normalization. Measurement error in x can bias nonlinear estimates; its scale must be justified by calibration or external information. Missingness is not automatically either censoring or truncation.
## 2 | Hierarchies, state-space and estimands
### Nonlinear mixed effects
FORMULA: yᵢⱼ = m(xᵢⱼ; β,bᵢ) + εᵢⱼ
Random effects represent between-unit variation; within-unit residual correlation is a separate structure. The curve at b = 0 generally differs from the marginal mean integrated over random effects. Distinguish predictions for existing units from new units. Use `nl_mixed` and the supported prediction contract; inspect `nl_saemix` for the alternative backend.
### Latent dynamics
FORMULA: zₜ = F(zₜ₋₁,uₜ) + ηₜ
FORMULA: yₜ = H(zₜ) + εₜ
State-space models distinguish process noise from measurement noise; sparse measurements may not identify both. Inspect `nl_state_space` and `nl_error_decompose`. An ODE with observation error is not automatically a stochastic state-space model.
### Select an observation route
Continuous, constant variance → NLS. Heterogeneous/correlated Gaussian errors → GNLS. Conditional median/quantile → quantile regression. Cluster heterogeneity → mixed models. Detection limits → censored likelihood. Selective sampling → truncated likelihood. Predictor uncertainty → measurement error. Latent process noise → state-space model. Each route has specific backend and data requirements.
### Protect the estimand
Use quantile mixed and penalized resistant quantile mixed routes only under their documented assumptions; the latter is a sensitivity fit, not a universal mixed-quantile solution. Inspect the covariance structure, random-effect identifiability, convergence and likelihood before testing nested models. Boundary tests may not follow the ordinary chi-square reference law. Report any unsupported prediction or inference route.
# CS05 | Bayesian inference | V12, V21, V26
## 1 | Prior to posterior, then diagnose
### Construct the probability model
FORMULA: p(θ|y) ∝ p(y|θ)p(θ)
Choose prior scales in scientific units. Positive rates and physical bounds require appropriate support. Use prior predictive simulations before seeing the fit; check whether they imply plausible biomass, water or nutrient trajectories. A starting value is not a prior. Report any data-informed prior construction.
### MCMC quality
Inspect split R-hat, bulk/tail effective sample size, Monte Carlo standard errors, divergences and energy diagnostics. The default R-hat threshold 1.01 is a screening guide, not a certificate. More iterations do not repair a biased parameterization or multimodality. Do not remove chains merely to improve diagnostics.
### Backend-dependent workflow
CODE:
# bfit: nl_bayes(...) result with stated priors
# These calls require a fitted supported object.
nl_bayes_diagnose(bfit)
nl_ppcheck(bfit)
ENDCODE
Use the formula and prior syntax of the supported Bayesian backend; check `?nl_bayes` and V12 before constructing it. Posterior predictive checks compare replicated observables to actual observations; they are not independent test-set validation.
### Predictive comparison
PSIS-LOO approximates leave-one-out expected log predictive density. Inspect Pareto-k warnings and uncertainty of ELPD differences. Observation-wise LOO is not necessarily new-plot LOO. Keep the same observations, likelihood and predictive unit. See `nl_bayes_compare`; do not rank a candidate solely by its point estimate.
## 2 | Approximation, simulation and calibration
### Laplace and variational inference
FORMULA: θ|y ≈ N(θ̂MAP,H⁻¹)
H is the Hessian of negative log posterior at a suitable interior mode. Laplace requires local regularity and positive curvature. ADVI optimizes a variational approximation and may underestimate dependence or tail uncertainty. Compare to well-diagnosed sampling when possible. RTMB derivatives do not establish model adequacy.
### ABC and surrogates
FORMULA: accept if d(S(y*),S(y)) ≤ ε
Approximate Bayesian computation depends on the simulator, prior, summaries, distance and tolerance. Tight tolerances reduce acceptance; insufficient summaries may lose information even as tolerance approaches zero. Validate any simulator surrogate on independent runs. Propagate surrogate error where justified.
### Simulation-based calibration
Draw θ from the prior, simulate y conditional on θ, fit with the target algorithm, then compare the simulated truth with posterior draws. Under exact calibration and appropriate rank handling, ranks are uniform. Inspect rank histograms and failures across replicated datasets. SBC checks calibration under the assumed generative model, not the adequacy of that model for agriculture.
### Analytical reference, not a fitted package result
CODE:
# Normal prior N(0,4), ybar=2, known var=1
n <- 4; ybar <- 2
v <- 1/(1/4+n)
m <- v*n*ybar
c(mean=m,sd=sqrt(v))
ENDCODE
Posterior mean 1.8824 and SD 0.4851. Use such tractable checks before interpreting approximation accuracy. Optional Stan, RTMB and BayesRTMB paths have separate requirements.
# CS06 | Prediction and decisions | V16, V22, V23, V42
## 1 | Validate at the deployment unit
### Choose the target
New row: independent observations. New group: hold out whole experimental units. Future: use earlier observations for training and later blocks for testing, with a gap when needed. Tune hyperparameters and select models inside training folds; reserve external evaluation for the completed pipeline. Document whether preprocessing is outcome-independent.
### Compact independent-data example
CODE:
# f from CS01; independent rows only
nl_cv(f,k=5,target="new_row",
  prespecified=TRUE,seed=42)
nl_conformal(f,newdata=data.frame(x=1:10),
  alpha=.1,prespecified=TRUE,seed=42)
ENDCODE
The prespecified flag is an analyst declaration, not an automatic leakage audit. The split and choice must genuinely have been set independently of calibration outcomes.
### Conformal prediction
FORMULA: k = ceil((ncal+1)(1−α))
Use the kth sorted calibration score; if k exceeds ncal, the finite-sample interval is unbounded. Exchangeable scores are essential. For whole-trajectory coverage use exchangeable clusters and appropriate maximum scores. Group-specific Mondrian calibration can be too sparse. Marginal coverage does not imply conditional coverage at every dose.
### Compare and combine
AICc penalizes complexity in a common likelihood; BIC uses a different penalty. Stacking learns weights from held-out predictions. Use common folds and a separate outer evaluation. Between-model dispersion or a mixture of conditional-mean variances is not automatically a calibrated predictive interval. Retain failed candidates and report conditional comparisons.
## 2 | Sensitivity, design and economic choice
### Sensitivity and identification
Local derivatives quantify perturbation near a nominal point. Morris elementary effects screen inputs; Sobol indices decompose output variance under a specified independent input distribution. Bounds and distribution matter. A sensitive parameter can still be poorly identified. A local structural screen does not establish global identifiability.
### Plan measurements
FORMULA: I(θ) = JᵀΣ⁻¹J
D-optimality favors large determinant of information; c-optimality minimizes variance of a specified linearized target. Use plausible parameter scenarios, constraints and independent replication. Near singular information, inspect rank rather than reporting an unstable inverse. Distinguish design criteria from downstream prediction targets.
### Scenario-based agronomic decision
FORMULA: margin = price × yield − cost
Expected margin, lower-tail margin and minimax regret answer different risk preferences. Restrict candidates to feasible doses. Price and yield uncertainty should be represented jointly when relevant. A technical plateau is not an economic optimum; compare boundary solutions and uncertainty. `nl_decision` evaluates a finite dose grid, not a continuous global optimum.
### Three-dose teaching calculation
CODE:
dose <- c(0,50,100)
yield <- c(4,6,6.5)
margin <- 200*yield-3*dose
cbind(dose,margin)
ENDCODE
Margins are 800, 1050 and 1000 in stipulated currency/area units. The best listed dose is 50 under these hypothetical prices. Changing costs or applying yield constraints can change the ranking; never present the illustration as field advice.
# CS07 | ODE and scientific machine learning | V20, V31, V32, V33, V37
## 1 | Mechanistic dynamics and solver checks
### Separate state and observation
FORMULA: dz/dt = f(t,z,θ,u)
FORMULA: yᵢ = h(z(tᵢ)) + εᵢ
State units, time units and forcing interpolation must agree. Specify initial conditions, observation mapping, admissible states and conservation. A latent state is not a directly measured variable. Fit error includes observation error and potentially numerical approximation error.
### Solver example
CODE:
library(nlrFlow)
fode <- function(t,state,parms)
  list(c(-parms["k"]*state[1]))
nl_ode_solve(c(N=100),0:60,fode,c(k=.03),
  audit=list(refine=TRUE,nonnegative="N"))
ENDCODE
Optional solver requirements apply. Reference: N(t)=100 exp(−0.03t); N(60) ≈ 16.53. Numerical tolerances and conservation checks should be evaluated separately from fit residuals.
### Sensitivities
FORMULA: dS/dt = fz S + fθ
Here S = ∂z/∂θ; initial-condition sensitivity must be included if initial state depends on θ. Use `nl_ode_sensitivity` for the supported local implementation. Direct, automatic and adjoint differentiation are distinct; do not assume all methods are available for all backends. Test sensitivity to solver tolerances.
### Before fitting a dynamic model
Use a classical or mechanistic baseline, independent validation trajectories, meaningful residual scales and physically plausible initial conditions. Inspect stiffness, time coverage and parameter tradeoffs. An accurate interpolation of a single trajectory may not predict a new forcing regime. Record solver method, tolerances, seed and failed runs.
## 2 | Neural ODE, UDE and PINN contracts
### Three learning formulations
Neural ODE: learned derivative integrated over time. UDE: known derivative plus learned correction. PINN: state approximation trained with observation and physics-residual penalties. Different learning targets and discretizations require different diagnostics. A small physics loss at sampled points does not prove global conservation.
### Backend inspection
CODE:
nl_sciml_info()
nl_sciml_available()
nl_sciml_setup(install=FALSE)
ENDCODE
Inspect without installing by default. Julia/SciML dependencies are optional. A dry run builds a specification only. Generic UDE and inverse hydraulic PINN training remain unsupported in this snapshot. Consult V32 and V33 before enabling numerical execution.
### Water balance and PINNs
FORMULA: ΔW = input − output − uptake
With W = Σ θᵢ Δzᵢ, use volumetric fraction and layer thickness in matching units. Inspect initial and boundary conditions, flux sign convention and conservation independently of the training loss. The Richards route requires a complete depth-time grid. Report water-storage residuals over relevant intervals.
### Evaluate learned dynamics
Hold out complete plots or a future time segment. Compare mechanistic baseline and learned model on identical partitions and scales. Inspect per-state errors, derivative closure, seed variation and solver failures. Neural corrections can absorb omitted mechanisms, observation error or parameter bias; they are not proof of causal processes.
# CS08 | Scientific discovery and dynamic control | V28, V29, V36, V38, V39, V40
## 1 | Discover mechanisms without overclaiming
### From candidate to equation
Start with scientific constraints: units, domain, monotonicity or expected extrema, asymptotes and conservation. Symbolic regression explores accuracy versus expression complexity. Operators can become invalid outside training support. Validate expression behavior on a dense grid and independent observations; symbolic simplicity alone is not mechanism evidence.
### UDE correction and reintegration
FORMULA: dz/dt = fknown + fneural
Extract sampled learned corrections, check state/time alignment and closure, and search a symbolic approximation. Reinsert the expression into the dynamic model and integrate under independent forcings. Low derivative error does not guarantee good trajectory prediction. `nl_ude_discover` is the named interface, subject to its backend contract.
### Discriminate competing models
Candidate predictions may agree on observed support but diverge at new doses or times. Use `nl_discriminate` and `nl_next_measurement` after screening admissible candidates. Current discrimination can retain AICc weights for candidates that fail shape checks; explicitly restrict the candidate set. Record the rejected models and the reason.
### Reference example: indistinguishable near zero
CODE:
x <- c(.01,.1,1,10)
a <- 12*x/(4+x)
b <- 24*x/(8+x)
cbind(x,a,b,gap=abs(a-b))
ENDCODE
Both curves approach slope 3 at zero but differ at high dose. An informative experiment needs safe, feasible measurements where predicted differences are large relative to uncertainty.
## 2 | Measurement design and control
### Dynamic design
Use measurement-time or depth candidates, spacing constraints and scientific state of interest. Curvature, discrimination, uncertainty and information criteria are not interchangeable. Information requires sensitivities and observation variance. Fixed nominal designs can fail under uncertain parameters; compare plausible scenarios and verify feasibility.
### Dynamic control
FORMULA: choose u(t) to optimize J(u)
Specify the state equations, control bounds, budget, terminal objective and trajectory constraints separately. The current bounded schedule interface does not certify general constrained optimal control. Soil relative water content is not irrigation volume; a physical water balance and conversion are required for field decisions.
### Enumerate an illustrative policy
CODE:
# Toy storage, not nl_control or field advice
u <- expand.grid(u1=c(0,2),u2=c(0,2))
u$end <- 5+u$u1+u$u2-4
u$cost <- u$u1+u$u2
subset(u,end>=3 & cost<=4)
ENDCODE
With fixed total depletion 4, final storage is 1 plus applied water. Final-state feasibility does not guarantee intermediate feasibility: simulate and check every step.
### Acceptance cycle
Known mechanism → baseline → learned correction → symbolic candidate → reintegration → independent test → discriminating experiment. Refit after genuinely new measurements, not after inspecting the held-out target. Compare all attempted fits, including failures. Keep acquisition policy distinct from evaluation of the resulting model.
# CS09 | Scientific interpretation | V43, V44, V45, V46, V47
## 1 | Parameters and finite-support geometry
### Parameter meaning
FORMULA: logistic: t₅₀ = t₀, peak rate = A/(4s)
`nl_interpret_parameters` returns point interpretations for registry parameters and alternative parameterizations. Supply predictor/response units and support. An asymptote outside the observed range is an extrapolation. A derived landmark may be precise or poorly identified; use a justified covariance or resampling method separately.
### Curve geometry
FORMULA: AGR = dm/dx; RGR = (dm/dx)/m
FORMULA: AUC ≈ Σ Δxᵢ(mᵢ+mᵢ₊₁)/2
Relative rate needs a meaningful nonzero response. Area carries response × predictor units. Numerical derivatives and threshold crossings depend on the sampled grid and refinement. Inspect boundaries, nonfinite values and the range of integration. AUC is not a mean unless divided by interval length.
### Three quantities from stipulated parameters
CODE:
p <- c(Asym=20,xmid=12,scal=3)
g <- nl_curve_features("logistic",p,
  seq(0,30,length.out=101),threshold=10,
  x_unit="day",y_unit="g")
nl_table(g)
ENDCODE
These are point geometry summaries, not confidence intervals. Report the numerical diagnostics and the supplied domain with every derived value.
### Common-fit contrasts
`nl_curve_contrast` compares response, AUC or interval secant rate in a shared supported NLS fit. Preserve common covariance; fitting groups separately and subtracting marginal standard errors is not equivalent. Rate contrasts here are finite-interval secants, not instantaneous derivatives. Use matched grids and compatible dimensions; ratios require positive quantities and log-scale inference.
## 2 | Practical importance and physical interpretation
### Equivalence and noninferiority
FORMULA: H₀: Δ ≤ L or Δ ≥ U (equivalence)
TOST rejects both one-sided null components to establish equivalence at a specified level. A nonsignificant difference is not evidence of equivalence. Noninferiority direction must be prespecified. Margins must be scientifically justified and have compatible units. Adjust for multiplicity where relevant.
### Example: practical yield difference
CODE:
e <- data.frame(estimate=.06,se=.05,df=24)
nl_practical_effect(e,-.3,.3,
  prespecified=TRUE)
ENDCODE
For an acceptable ratio 0.90–1.10, supply log(.90) and log(1.10) with scale="log_ratio". Typed contrasts preserve scale; heterogeneous additive quantities need individual margins. Posterior ROPE probabilities are not frequentist TOST p-values.
### SciML contribution interpretation
FORMULA: total derivative = known + neural
Integrate signed and absolute contributions on identical partitions using the reported time grid. Opposing components can cancel; signed net and magnitude answer different questions. Single-time partitions do not determine an integral. Ratios with zero denominators are undefined. Do not call a neural correction causal or an intervention effect.
### Report evidence, not conclusions by default
Use `nl_sciml_interpret` for sampled executed trajectories and aligned comparisons; a dry-run specification is not a trained result. Record per-state and partition errors, seed variability and physical diagnostics. `nl_table` retrieves existing sections; `nl_report` preserves settings and limitations. Context supplied by the researcher is not independently certified.
# CS10 | Reports and reproducibility | V14, V16, V42, V47
## 1 | Tables, graphics and audit trails
### Evidence for each claim
Report response and predictor units, experimental unit, sample size at the correct level, support, candidate equations, estimation method, convergence and uncertainty. Distinguish data, fitted means, prediction intervals and extrapolation. Include numerical failures and selection rules. Prefer observations plus fitted curves to bars of fitted means alone.
### Tables and graphics
CODE:
# f: compatible fitted object from CS01
nl_table(f,type="parameters")
p <- nl_plot(f,interval="confidence")
nl_save_plot(p,"curve.pdf",width=180,height=120)
ENDCODE
File writing is intentional; inspect formats and optional dependencies. Label axes and interval type. Use vector graphics where possible and inspect the actual output. A confidence band for a mean is not a prediction band for new data.
### Export typed scientific results
CODE:
# g from CS09, page 1
nl_table(g,section="refined_curve",
  render="csv",file="curve.csv")
nl_report(g,file="curve-report.md",
  context=c(domain="Agronomy",
            response="Hypothetical dry mass"))
ENDCODE
Missing sections are unavailable, not zero. Tables are on their recorded scale. Markdown reports do not re-estimate models or certify the interpretation.
### Reproduce the analysis, not just the plot
Record source data checksum, exact package version, random seeds, code, backend versions and execution status. Separate development, validation and final test data. Archive raw inputs read-only; record exclusions and transformations. Use accessible colors, readable labels and a caption that defines the estimand and uncertainty.
## 2 | Environment and scientific acceptance
### Inspect environment and provenance
CODE:
packageVersion("nlrFlow")
nl_capabilities()
nl_doctor()
nl_list_engines()
sessionInfo()
citation("nlrFlow")
ENDCODE
Do not install optional dependencies implicitly in a teaching render. A successful environment probe does not prove a particular fit succeeds. Record the analysis session, not only the report session.
### Evidence status vocabulary
Source implemented: code exists. Static audit: source inspected without runtime. Independent reference: a separate mathematical calculation was checked. Native test: the actual R/Julia function was executed. External scientific validation: evidence addresses independent data and intended use. These levels must not be collapsed into one claim of validation.
### Maintain a stable workflow
Use `nl_cache_info` and `nl_cache_clear` deliberately; cache state is not a scientific result. `nl_register_engine` is an extension interface, not proof of compatibility. `nl_migrate_fit` is preferable to editing undocumented internals of old objects. Interactive wizard choices should be captured in a script. Use `nl_teach` and `nl_tutor` as educational aids.
### Release snapshot warning
This cheatsheet set describes development snapshot 0.12.0.9017. R and Julia examples were not executed in this editorial environment. Native tests, optional backends, full vignette rendering and R CMD check remain pending. Read the relevant Rd manual and companion vignette; do not cite hypothetical calculations as agricultural evidence. See VALIDATION_12K.md for local verification.
