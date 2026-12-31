# Phase D2: symbolic discovery, validation and sequential model discrimination --

#' Symbolic regression through PySR
#'
#' Runs high-performance symbolic regression through the optional Python `pysr`
#' package (whose search engine is SymbolicRegression.jl). The function returns
#' the Pareto-style equation table rather than silently selecting a biological
#' law. Candidate equations should subsequently be screened with
#' `nl_validate_candidate()` or entered into `nl_discover()` with explicit
#' parameterization and domain constraints.
#'
#' @param data Data frame.
#' @param response Numeric response column name.
#' @param predictors Character vector of numeric predictor columns.
#' @param niterations PySR evolutionary iterations.
#' @param binary_operators Allowed binary operators.
#' @param unary_operators Allowed unary operators.
#' @param maxsize Maximum expression complexity/size.
#' @param model_selection PySR model-selection rule.
#' @param python_env Optional reticulate Python environment name/path.
#' @param seed Random seed forwarded when supported by PySR.
#' @param ... Additional named arguments passed to `pysr.PySRRegressor`.
#' @param validation_rows Optional unique integer row indices excluded from search; each candidate is evaluated on these rows with no automatic selection.
#' @return An `nlr_symbolic` object containing the Python model and equation table.
#' @references
#' Cranmer, M. (2023). Interpretable machine learning for science with
#' PySR and SymbolicRegression.jl. arXiv:2305.01582.
#'
#' Schmidt, M. and Lipson, H. (2009). Distilling free-form natural laws
#' from experimental data. \emph{Science}, 324(5923), 81--85.
#' \doi{10.1126/science.1165893}
#'
#' Udrescu, S.-M. and Tegmark, M. (2020). AI Feynman: A physics-inspired
#' method for symbolic regression. \emph{Science Advances}, 6(16),
#' eaay2631. \doi{10.1126/sciadv.aay2631}
#' @examples
#' # Example 1: okra growth; data setup runs, PySR search is declared
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' head(o)
#' \dontrun{
#' nl_symbolic(o, "fruit_length", "day_after_flowering",
#'             niterations = 100)
#' }
#' # Example 2: phosphorus fertility response across soil classes
#' library(nlrFlow)
#' f <- nl_data("soil_fertility_p")
#' head(f)
#' \dontrun{
#' nl_symbolic(f, "grain_yield_Mg_ha", "P2O5_kg_ha", niterations = 100)
#' }
#' # Example 3: leaf photosynthesis against incident light
#' library(nlrFlow)
#' p <- nl_data("plant_physiology_light")
#' head(p)
#' \dontrun{
#' nl_symbolic(p, "A_umol_CO2_m2_s", "PAR_umol_m2_s", niterations = 100)
#' }
#' @export
nl_symbolic <- function(data,response,predictors,niterations=200,
                        binary_operators=c("+","-","*","/"),
                        unary_operators=c("exp","log","sqrt"),maxsize=20,
                        model_selection=c("best","accuracy","score"),
                        python_env=NULL,seed=20260817,...,validation_rows=NULL) {
  .nl_symbolic_controls(niterations,maxsize,seed)
  split <- .nl_symbolic_split(data,response,predictors,validation_rows)
  .nl_require("reticulate","PySR symbolic regression")
  model_selection<-match.arg(model_selection)
  if(!is.data.frame(data)||length(response)!=1L||!length(predictors)||anyDuplicated(predictors)||response%in%predictors||nrow(data)<3L||!response%in%names(data)||!all(predictors%in%names(data)))stop("response/predictors must be columns in data.",call.=FALSE)
  if(!is.numeric(data[[response]])||any(!vapply(data[predictors],is.numeric,logical(1))))stop("PySR response and predictors must be numeric.",call.=FALSE)
  if(any(!is.finite(as.matrix(data[c(response,predictors)])))) stop("PySR inputs must be finite.",call.=FALSE)
  if(!is.null(python_env)) {
    if(dir.exists(file.path(python_env,"conda-meta"))) reticulate::use_condaenv(python_env,required=TRUE) else if(dir.exists(python_env)) reticulate::use_virtualenv(python_env,required=TRUE) else if(file.exists(python_env)) reticulate::use_python(python_env,required=TRUE) else reticulate::use_condaenv(python_env,required=TRUE)
  }
  pysr<-tryCatch(reticulate::import("pysr",delay_load=FALSE),error=function(e)e)
  if(inherits(pysr,"error"))stop("Python package 'pysr' is not available in the active reticulate environment. Install and configure PySR before using this backend.",call.=FALSE)
  args<-c(list(niterations=as.integer(niterations),binary_operators=as.list(binary_operators),
               unary_operators=as.list(unary_operators),maxsize=as.integer(maxsize),
               model_selection=model_selection,random_state=as.integer(seed),
               deterministic=TRUE,parallelism="serial"),list(...))
  if(anyDuplicated(names(args))||any(!nzchar(names(args)))) stop("PySR extra arguments must be named and not duplicate explicit options.",call.=FALSE)
  identity <- .nl_backend_identity("PySR",method="symbolic search")
  identity$package <- "pysr"
  identity$version <- as.character(pysr$`__version__`)
  run <- .nl_backend_call(do.call(pysr$PySRRegressor,args),identity)
  reg <- run$value
  X<-as.matrix(data[split$train,predictors,drop=FALSE]);y<-as.numeric(data[[response]][split$train])
  fit_run <- .nl_backend_call(reg$fit(X,y,variable_names=as.list(predictors)),identity)
  eq<-reg$equations_
  if(inherits(eq,"python.builtin.object")) eq<-reticulate::py_to_r(eq)
  portable<-.nl_symbolic_portable(eq)
  Xv <- as.matrix(data[split$validation,predictors,drop=FALSE])
  validation <- .nl_symbolic_metrics(data[[response]][split$validation],function(i) as.numeric(reg$predict(Xv,index=as.integer(i-1L))),nrow(portable))
  pycfg<-reticulate::py_config()
  python_environment <- .nl_python_environment(pycfg)
  metadata<-list(schema_version="2",environment=python_environment,seed=seed,settings_sha256=if(.nl_cache_portable(args)) digest::digest(args,algo="sha256") else NA_character_,python=pycfg$python,python_version=as.character(pycfg$version),pysr_version=as.character(pysr$`__version__`),training_sha256=digest::digest(data[split$train,c(response,predictors),drop=FALSE],algo="sha256"),data_sha256=digest::digest(data[c(response,predictors)],algo="sha256"),deterministic_requested=TRUE,parallelism="serial",status="candidate_search_completed")
  record <- .nl_backend_record(identity,evidence="Candidate equation table checked; mechanism not validated",warnings=c(run$warnings,fit_run$warnings),
    details=list(python=metadata$python,python_version=metadata$python_version,reticulate_version=.nl_backend_version("reticulate"),environment=python_environment))
  structure(list(model=reg,equations=eq,portable_equations=portable,validation=validation,split=split,provenance=metadata,backend_record=record,response=response,predictors=predictors,
                 operators=list(binary=binary_operators,unary=unary_operators),
                 niterations=niterations,maxsize=maxsize,seed=seed,call=match.call()),
            class="nlr_symbolic")
}

.nl_mode_value <- function(x) {
  if(is.factor(x))return(factor(levels(x)[1],levels=levels(x)))
  if(is.character(x))return(x[which.max(tabulate(match(x,unique(x))))])
  if(is.logical(x))return(FALSE)
  if(is.numeric(x))return(stats::median(x,na.rm=TRUE))
  x[1]
}

.nl_prediction_grid <- function(object,predictor,grid_n=200,extrapolation=.1,template=NULL) {
  d<-object$data;if(!predictor%in%names(d))stop("predictor is absent from fitted data.",call.=FALSE);x<-as.numeric(d[[predictor]]);r<-range(x,na.rm=TRUE);span<-diff(r);lo<-r[1]-extrapolation*span;hi<-r[2]+extrapolation*span
  # Do not extrapolate across zero when the observed predictor is one-sided: doses,
  # times and concentrations are non-negative, and negative arguments make terms such
  # as C^b or log(C) non-finite, which would wrongly invalidate a sound candidate.
  if(is.finite(r[1])&&r[1]>=0&&lo<0)lo<-0
  if(is.finite(r[2])&&r[2]<=0&&hi>0)hi<-0
  if(is.null(template)){template<-d[1,,drop=FALSE];for(nm in names(template))template[[nm]]<-.nl_mode_value(d[[nm]])}
  g<-template[rep(1,grid_n),,drop=FALSE];g[[predictor]]<-seq(lo,hi,length.out=grid_n);g
}

#' Validate a candidate nonlinear equation against scientific constraints
#'
#' Combines predictive diagnostics with shape/domain checks. It can test finite
#' extrapolation, positivity, monotonicity, response bounds, parameter bounds,
#' and k-fold predictive error. Constraints are supplied explicitly so they are
#' scientific assumptions rather than hidden package defaults. The `pass` field
#' summarizes only the checks on the selected grid and parameter bounds. It does
#' not certify convergence, identifiability, inferential validity or predictive
#' adequacy. Review those separately, including failed or unavailable CV metrics.
#'
#' @param object A refit-capable `nlrfit`.
#' @param predictor Main predictor used to build a dense validation grid.
#' @param constraints Named list. Supported entries are `positive`, `monotonic`
#'   (`increasing`, `decreasing`, or `none`), `response_range`, and
#'   `parameter_bounds` (two-column numeric matrix with unique fitted parameter row names and finite ordered bounds). Invalid names and unassessable prediction constraints are not treated as passes.
#' @param grid_n Number of grid points.
#' @param extrapolation Fraction of observed predictor range added on each side.
#' @param k Number of CV folds; set `NULL` to skip cross-validation.
#' @param template Optional one-row covariate template for the prediction grid.
#' @param tolerance Numerical tolerance for shape violations.
#' @return An `nlr_candidate_validation` object with checks and metrics.
#' @references
#' Langmuir, I. (1918). The adsorption of gases on plane surfaces of
#' glass, mica and platinum. \emph{Journal of the American Chemical
#' Society}, 40(9), 1361--1403.
#'
#' Stone, M. (1974). Cross-validatory choice and assessment of statistical
#' predictions. \emph{Journal of the Royal Statistical Society: Series B},
#' 36(2), 111--147.
#'
#' Bates, D. M. and Watts, D. G. (1988). \emph{Nonlinear Regression
#' Analysis and Its Applications}. Wiley.
#' @examples
#' # Example 1: Gompertz okra growth, positivity/monotonicity/range checks
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' fo <- nl_fit(data = o, model = "gompertz", response = "fruit_length",
#'              predictor = "day_after_flowering", engine = "nls")
#' nl_validate_candidate(fo, "day_after_flowering",
#'                       list(positive = TRUE, monotonic = "increasing",
#'                            response_range = c(0, 30)))
#' # Example 2: Mitscherlich yield response on loamy soil
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' ff <- nl_fit(data = f, model = "mitscherlich",
#'              response = "grain_yield_Mg_ha", predictor = "P2O5_kg_ha",
#'              engine = "nls")
#' nl_validate_candidate(ff, "P2O5_kg_ha",
#'                       list(positive = TRUE, monotonic = "increasing"))
#' # Example 3: Langmuir sorption on clayey soil, wider extrapolation
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class == "Clayey")
#' fs <- nl_fit(data = s, model = "langmuir",
#'              response = "sorbed_P_mg_kg",
#'              predictor = "solution_P_mg_L", engine = "nls")
#' nl_validate_candidate(fs, "solution_P_mg_L",
#'                       list(positive = TRUE, monotonic = "increasing"),
#'                       extrapolation = 0.25)
#' @export
nl_validate_candidate <- function(object,predictor,constraints=list(),grid_n=200,
                                  extrapolation=.1,k=5,template=NULL,tolerance=1e-8) {
  if(!inherits(object,"nlrfit"))stop("object must be an nlrfit.",call.=FALSE)
  constraints <- .nl_check_constraint_names(constraints)
  .nl_candidate_controls(object$data,predictor,grid_n,extrapolation,template,tolerance,k)
  cf <- if(is.null(constraints$parameter_bounds)) NULL else stats::coef(object)
  constraints <- .nl_candidate_constraints(constraints,cf)
  grid <- .nl_prediction_grid(object,predictor,grid_n,extrapolation,template)
  pred <- tryCatch(stats::predict(object,newdata=grid),error=function(e) rep(NA_real_,nrow(grid)))
  checks <- .nl_candidate_checks(pred,nrow(grid),constraints,cf,tolerance)
  resp <- .nl_response_name(object$formula)
  ob <- object$data[[resp]]
  pr <- stats::predict(object,newdata=object$data)
  metrics <- data.frame(RMSE=.nl_rmse(ob,pr),MAE=.nl_mae(ob,pr),Bias=mean(pr-ob,na.rm=TRUE),AICc=.nl_aicc(object),CV_RMSE=NA_real_,CV_MAE=NA_real_)
  if(!is.null(k)){cv<-tryCatch(nl_cv(object,k=min(k,nrow(object$data)-1L)),error=function(e)NULL);if(!is.null(cv)){metrics$CV_RMSE<-cv$RMSE;metrics$CV_MAE<-cv$MAE}}
  structure(list(pass=all(checks$pass),checks=checks,metrics=metrics,grid=grid,prediction=pred,
                 constraints=constraints,predictor=predictor,extrapolation=extrapolation),class="nlr_candidate_validation")
}

#' Knowledge-guided nonlinear equation discovery
#'
#' Fits a user-defined set of mechanistically plausible registered models and/or
#' additional nonlinear formulas, then applies the same explicit scientific
#' validation constraints to every successful fit. Symbolic-regression output can
#' therefore be reparameterized into interpretable candidate formulas before
#' entering the inferential comparison.
#'
#' @param data Data frame.
#' @param response Response column name.
#' @param predictor Main predictor column name.
#' @param models Registered nlrFlow model names.
#' @param candidate_formulas Optional named list of additional formulas.
#' @param candidate_starts Named list of starts corresponding to `candidate_formulas`.
#' @param constraints Scientific constraint list passed to `nl_validate_candidate`.
#' @param engine Fitting engine.
#' @param k Cross-validation folds.
#' @param ... Additional arguments to `nl_fit` for registered models.
#' @return An `nlr_discovery` object with successful fits, failures and validation table.
#' @references
#' Schmidt M, Lipson H (2009) Distilling Free-Form Natural Laws from
#' Experimental Data. Science 324(5923):81-85. doi:10.1126/science.1165893.
#' Brunton SL, Proctor JL, Kutz JN (2016) Discovering Governing Equations
#' from Data by Sparse Identification of Nonlinear Dynamical Systems.
#' Proceedings of the National Academy of Sciences 113(15):3932-3937.
#' doi:10.1073/pnas.1517384113.
#' @examples
#' # Example 1: sigmoid growth candidates under positivity/monotonicity
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' nl_discover(o, "fruit_length", "day_after_flowering",
#'             c("gompertz", "logistic", "richards"),
#'             constraints=list(positive=TRUE, monotonic="increasing"),
#'             engine="nls")
#' # Example 2: fertilizer-response candidates including a plateau model
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy")
#' nl_discover(f, "grain_yield_Mg_ha", "P2O5_kg_ha",
#'             c("mitscherlich", "michaelis_menten", "linear_plateau"),
#'             constraints=list(positive=TRUE), engine="nls")
#' # Example 3: sorption isotherms (Langmuir versus Freundlich), clayey soil
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class=="Clayey")
#' nl_discover(s, "sorbed_P_mg_kg", "solution_P_mg_L",
#'             c("langmuir", "freundlich"),
#'             constraints=list(positive=TRUE, monotonic="increasing"),
#'             engine="nls")
#' @export
nl_discover <- function(data,response,predictor,models=character(),candidate_formulas=list(),
                        candidate_starts=list(),constraints=list(),engine="nlsLM",k=5,...) {
  fits<-list();fail<-list()
  for(m in models){z<-try(nl_fit(data=data,model=m,response=response,predictor=predictor,engine=engine,...),silent=TRUE);if(inherits(z,"try-error"))fail[[m]]<-as.character(z) else fits[[m]]<-z}
  if(length(candidate_formulas)){
    if(is.null(names(candidate_formulas))||any(names(candidate_formulas)==""))names(candidate_formulas)<-paste0("candidate_",seq_along(candidate_formulas))
    for(nm in names(candidate_formulas)){st<-candidate_starts[[nm]];if(is.null(st)){fail[[nm]]<-"No starting values supplied for candidate formula.";next};z<-try(nl_fit(candidate_formulas[[nm]],data=data,start=st,engine=engine),silent=TRUE);if(inherits(z,"try-error"))fail[[nm]]<-as.character(z) else fits[[nm]]<-z}
  }
  vals<-lapply(fits,function(z)tryCatch(nl_validate_candidate(z,predictor,constraints=constraints,k=k),error=function(e)e))
  tab<-do.call(rbind,lapply(names(fits),function(nm){
    v<-vals[[nm]]
    if(inherits(v,"error"))return(data.frame(model=nm,valid=FALSE,RMSE=NA,MAE=NA,AICc=NA,CV_RMSE=NA,error=conditionMessage(v)))
    bad<-v$checks[!v$checks$pass,,drop=FALSE]
    # Report *why* a candidate was rejected instead of leaving the error column empty,
    # so that a user formula failing the finite-prediction check is self-diagnosing.
    err<-if(nrow(bad))paste0("failed checks: ",paste0(bad$check," (",bad$violations," violation(s))",collapse="; "))else""
    data.frame(model=nm,valid=v$pass,RMSE=v$metrics$RMSE,MAE=v$metrics$MAE,AICc=v$metrics$AICc,CV_RMSE=v$metrics$CV_RMSE,error=err)}))
  structure(list(fits=fits,failures=fail,validation=vals,table=tab,constraints=constraints,response=response,predictor=predictor),class="nlr_discovery")
}

#' Discriminate among competing nonlinear models
#'
#' Compares fitted models using AICc weights, predictive error, constraint status,
#' and pairwise prediction disagreement over a common grid. Non-nested models are
#' not subjected to an invalid likelihood-ratio test.
#'
#' @param fits Named list of `nlrfit` objects or an `nlr_discovery` object.
#' @param predictor Main predictor.
#' @param constraints Optional constraint list for candidate validation.
#' @param grid_n Number of common-grid points.
#' @param extrapolation Prediction-grid extension beyond observed range.
#' @param k Cross-validation folds.
#' @return An `nlr_discrimination` object with ranking and disagreement matrix.
#' @references
#' Burnham KP, Anderson DR (2002) Model Selection and Multimodel Inference: A
#' Practical Information-Theoretic Approach, 2nd ed. Springer, New York. Box
#' GEP, Hill WJ (1967) Discrimination Among Mechanistic Models. Technometrics
#' 9(1):57-71.
#' @examples
#' # Example 1: three sigmoid growth models for okra fruit length
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' d1 <- nl_discover(o, "fruit_length", "day_after_flowering",
#'                   c("gompertz", "logistic", "richards"), engine="nls")
#' nl_discriminate(d1, "day_after_flowering")
#' # Example 2: two fertilizer-response models on loamy soil
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class=="Loamy")
#' d2 <- nl_discover(f, "grain_yield_Mg_ha", "P2O5_kg_ha",
#'                   c("mitscherlich", "michaelis_menten"), engine="nls")
#' nl_discriminate(d2, "P2O5_kg_ha")
#' # Example 3: Langmuir versus Freundlich sorption isotherms, clayey soil
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class=="Clayey")
#' d3 <- nl_discover(s, "sorbed_P_mg_kg", "solution_P_mg_L",
#'                   c("langmuir", "freundlich"), engine="nls")
#' nl_discriminate(d3, "solution_P_mg_L")
#' @export
nl_discriminate <- function(fits,predictor,constraints=list(),grid_n=200,extrapolation=.1,k=5) {
  fits <- .nl_as_fit_list(fits, min_length = 2L)
  base<-fits[[1]];grid<-.nl_prediction_grid(base,predictor,grid_n,extrapolation);P<-matrix(NA_real_,nrow(grid),length(fits),dimnames=list(NULL,names(fits)))
  tab<-vector("list",length(fits))
  for(i in seq_along(fits)){z<-fits[[i]];P[,i]<-tryCatch(as.numeric(stats::predict(z,newdata=grid)),error=function(e)NA_real_);val<-tryCatch(nl_validate_candidate(z,predictor,constraints,grid_n,extrapolation,k),error=function(e)NULL);resp<-.nl_response_name(z$formula);ob<-z$data[[resp]];pr<-tryCatch(as.numeric(stats::predict(z,newdata=z$data)),error=function(e)rep(NA_real_,length(ob)));tab[[i]]<-data.frame(model=names(fits)[i],AICc=.nl_aicc(z),RMSE=.nl_rmse(ob,pr),MAE=.nl_mae(ob,pr),CV_RMSE=if(is.null(val))NA else val$metrics$CV_RMSE,valid=if(is.null(val))FALSE else val$pass)}
  tab<-do.call(rbind,tab); amin<-min(tab$AICc,na.rm=TRUE); if(!is.finite(amin)){tab$delta_AICc<-NA_real_;tab$AICc_weight<-NA_real_}else{tab$delta_AICc<-tab$AICc-amin;w<-exp(-.5*tab$delta_AICc);tab$AICc_weight<-w/sum(w,na.rm=TRUE)};tab<-tab[order(!tab$valid,tab$AICc,tab$CV_RMSE),,drop=FALSE]
  D<-matrix(0,ncol(P),ncol(P),dimnames=list(colnames(P),colnames(P)));for(i in seq_len(ncol(P)))for(j in seq_len(ncol(P)))D[i,j]<-sqrt(mean((P[,i]-P[,j])^2,na.rm=TRUE))
  structure(list(ranking=tab,predictions=P,grid=grid,disagreement=D,predictor=predictor,constraints=constraints),class="nlr_discrimination")
}

#' Sequential experimental design for model discovery and discrimination
#'
#' Selects new predictor values where plausible nonlinear models disagree most,
#' scaled by their residual noise and optionally weighted by current model
#' probabilities. The default criterion is a T-optimal-like weighted pairwise
#' predictive separation. This closes the discovery loop: fit candidates,
#' identify the most informative new experiment, collect data, and refit.
#'
#' @param fits Named list of competing `nlrfit` objects or `nlr_discovery`.
#' @param data_template One-row data frame used to hold other covariates fixed.
#' @param predictor Predictor varied by the new experiment.
#' @param candidates Numeric candidate predictor values.
#' @param model_weights Optional non-negative model weights; defaults to normalized AICc weights.
#' @param existing Optional existing predictor values.
#' @param min_distance Minimum distance from existing/selected values.
#' @param n_points Number of sequential points proposed in the current batch.
#' @param noise_adjust Logical; divide disagreement by average residual variance.
#' @return An `nlr_sequential_discovery` object with candidate scores and selected points.
#' @references
#' Box, G. E. P. and Hill, W. J. (1967). Discrimination among mechanistic
#' models. \emph{Technometrics}, 9(1), 57--71.
#'
#' Atkinson, A. C. and Fedorov, V. V. (1975). The design of experiments for
#' discriminating between two rival models. \emph{Biometrika}, 62(1),
#' 57--70.
#'
#' Atkinson, A. C., Donev, A. N. and Tobias, R. D. (2007). \emph{Optimum
#' Experimental Designs, with SAS}. Oxford University Press.
#' @examples
#' # Example 1: next okra measurement days where growth models disagree
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' do <- nl_discover(o, "fruit_length", "day_after_flowering",
#'                   c("gompertz", "logistic", "richards"), engine = "nls")
#' nl_sequential_discovery(do, o[1, , drop = FALSE], "day_after_flowering",
#'                         1:25, existing = o$day_after_flowering,
#'                         n_points = 2)
#' # Example 2: next phosphorus doses for a loamy-soil yield response
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' df <- nl_discover(f, "grain_yield_Mg_ha", "P2O5_kg_ha",
#'                   c("mitscherlich", "michaelis_menten"), engine = "nls")
#' nl_sequential_discovery(df, f[1, , drop = FALSE], "P2O5_kg_ha",
#'                         seq(0, 300, 10), existing = f$P2O5_kg_ha,
#'                         n_points = 2)
#' # Example 3: next solution-P levels for clayey-soil sorption models
#' library(nlrFlow)
#' s <- subset(nl_data("soil_p_sorption"), soil_class == "Clayey")
#' ds <- nl_discover(s, "sorbed_P_mg_kg", "solution_P_mg_L",
#'                   c("langmuir", "freundlich"), engine = "nls")
#' nl_sequential_discovery(ds, s[1, , drop = FALSE], "solution_P_mg_L",
#'                         seq(0, max(s$solution_P_mg_L) * 1.2, length = 50),
#'                         existing = s$solution_P_mg_L, n_points = 2)
#' @export
nl_sequential_discovery <- function(fits,data_template,predictor,candidates,model_weights=NULL,
                                    existing=NULL,min_distance=0,n_points=1,noise_adjust=TRUE) {
  fits <- .nl_as_fit_list(fits, min_length = 2L)
  m<-length(fits);cand<-sort(unique(as.numeric(candidates)));if(n_points<1||n_points>length(cand))stop("Invalid n_points.",call.=FALSE)
  if(is.null(model_weights)){a<-vapply(fits,.nl_aicc,numeric(1));if(all(!is.finite(a)))w<-rep(1/m,m) else {a[!is.finite(a)]<-max(a[is.finite(a)])+20;ww<-exp(-.5*(a-min(a)));w<-ww/sum(ww)}}else{w<-as.numeric(model_weights);if(length(w)!=m||any(w<0)||sum(w)<=0)stop("model_weights must be non-negative and match fits.",call.=FALSE);w<-w/sum(w)};names(w)<-names(fits)
  noise<-vapply(fits,function(z){r<-tryCatch(as.numeric(stats::residuals(z$fit)),error=function(e)numeric());v<-stats::var(r,na.rm=TRUE);if(!is.finite(v)||v<=0)1 else v},numeric(1));noise_scale<-if(noise_adjust)sum(w*noise) else 1
  score_one<-function(x){d<-data_template[1,,drop=FALSE];d[[predictor]]<-x;mu<-vapply(fits,function(z)tryCatch(as.numeric(stats::predict(z,newdata=d))[1],error=function(e)NA_real_),numeric(1));if(any(!is.finite(mu)))return(NA_real_);wm<-sum(w*mu);sum(w*(mu-wm)^2)/noise_scale}
  selected<-numeric(0);score_tables<-list();avail<-cand
  for(k in seq_len(n_points)){eligible<-rep(TRUE,length(avail));refs<-c(existing,selected);if(length(refs)&&min_distance>0)eligible<-vapply(avail,function(x)all(abs(x-refs)>=min_distance),logical(1));sc<-rep(NA_real_,length(avail));sc[eligible]<-vapply(avail[eligible],score_one,numeric(1));tab<-data.frame(candidate=avail,score=sc,eligible=eligible);score_tables[[k]]<-tab;if(!any(is.finite(sc)))break;j<-which.max(sc);selected<-c(selected,avail[j]);avail<-avail[-j]}
  structure(list(selected=selected,scores=score_tables,weights=w,noise_variance=noise,predictor=predictor,candidates=cand,existing=existing,min_distance=min_distance,criterion="weighted predictive model-disagreement / residual-noise"),class="nlr_sequential_discovery")
}
