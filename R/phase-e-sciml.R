# Phase E: Scientific machine learning for dynamic agronomic systems ---------

.nl_sciml_file <- function(...) {
  p <- system.file("julia", ..., package = "nlrFlow")
  if (!nzchar(p)) p <- file.path(getwd(), "inst", "julia", ...)
  p
}

.nl_sciml_julia <- function(julia = NULL) {
  julia <- julia %||% Sys.getenv("JULIA", unset = "julia")
  path <- Sys.which(julia)
  # Do not silently select a different executable than the one requested.
  unname(path)
}

.nl_sciml_executable_ok <- function(path) {
  if (!is.character(path) || length(path)!=1L || is.na(path) || !nzchar(path)) return(FALSE)
  info <- file.info(path)
  isTRUE(!info$isdir && is.finite(info$size) && info$size>0 && file.access(path,4L)==0L)
}
.nl_sciml_assert_executable <- function(path) {
  if (!.nl_sciml_executable_ok(path)) stop("Julia executable is not a readable nonempty binary; set JULIA or julia= to the real executable (not a WindowsApps alias).",call.=FALSE)
  invisible(TRUE)
}

.nl_sciml_packages <- function() c("SciMLBase","OrdinaryDiffEq","SciMLSensitivity","Lux","Optimization","OptimizationOptimisers",
            "OptimizationOptimJL","ComponentArrays","NeuralPDE","ModelingToolkit","SymbolicRegression",
            "CSV","DataFrames","JSON3","StableRNGs","LineSearches","Optim","Zygote")

.nl_sciml_project <- function() Sys.getenv("NLRFLOW_JULIA_PROJECT", unset = path.expand("~/.nlrFlow/julia"))

.nl_sciml_spec <- function(mode, config, data = NULL, julia = NULL,
                           output_dir = NULL, dry_run = FALSE) {
  parent <- output_dir %||% tempdir()
  if (!isTRUE(dry_run) && !dir.exists(parent) && !dir.create(parent,recursive=TRUE)) stop("Cannot create SciML output parent.",call.=FALSE)
  out <- tempfile(pattern=paste0("nlrflow_",mode,"_"),tmpdir=normalizePath(parent,mustWork=FALSE))
  structure(list(mode=mode,config=config,data=data,julia=.nl_sciml_julia(julia),
                 output_dir=normalizePath(out,mustWork=FALSE),run_id=basename(out),dry_run=dry_run,
                 julia_project=normalizePath(.nl_sciml_project(),mustWork=FALSE),
                 runner=.nl_sciml_file("nlrflow_sciml_runner.jl")),class="nlr_sciml_spec")
}

.nl_sciml_execute <- function(spec) {
  if (!inherits(spec,"nlr_sciml_spec")) stop("Invalid SciML specification.",call.=FALSE)
  if (isTRUE(spec$dry_run)) return(spec)
  if (!nzchar(spec$julia)) stop("Requested Julia executable not found.",call.=FALSE)
  .nl_sciml_assert_executable(spec$julia)
  .nl_require("jsonlite","SciML Julia bridge")
  if (!file.exists(spec$runner)) stop("SciML runner not found.",call.=FALSE)
  if (!dir.create(spec$output_dir,recursive=FALSE,showWarnings=FALSE)) stop("Cannot reserve fresh SciML execution directory.",call.=FALSE)
  .nl_bridge_required(spec$mode,spec$config)
  if (spec$mode=="ude" && identical(spec$config$template,"generic")) stop("Generic UDE execution requires a validated differentiable adapter; dry-run only in this release.",call.=FALSE)
  if (spec$mode=="pinn" && isTRUE(spec$config$estimate_parameters)) stop("Inverse PINN estimation is disabled pending a validated constrained parameter adapter.",call.=FALSE)
  environment <- .nl_julia_environment(spec$julia_project)
  lock <- .nl_julia_lock(environment$project)
  release_lock <- TRUE
  on.exit(if(release_lock) unlink(lock,recursive=TRUE),add=TRUE)
  environment <- .nl_julia_environment(spec$julia_project)
  runner_hash <- .nl_bridge_hash(spec$runner)
  executable_hash <- .nl_bridge_hash(spec$julia)
  runner_copy <- file.path(spec$output_dir,"runner-evidence.jl")
  if (!file.copy(spec$runner,runner_copy,overwrite=FALSE) ||
      !identical(runner_hash,.nl_bridge_hash(runner_copy))) stop("Runner evidence copy mismatch.",call.=FALSE)
  environment_dir <- .nl_julia_archive_environment(environment,spec$output_dir)
  input <- file.path(spec$output_dir,"input.csv"); config <- file.path(spec$output_dir,"config.json")
  if (!is.null(spec$data)) utils::write.csv(spec$data,input,row.names=FALSE)
  jsonlite::write_json(spec$config,config,auto_unbox=TRUE,pretty=TRUE,null="null",digits=NA)
  ch <- .nl_bridge_hash(config); ih <- if(is.null(spec$data)) "NONE" else .nl_bridge_hash(input)
  args <- c("--startup-file=no",paste0("--project=",shQuote(spec$julia_project)),shQuote(spec$runner),spec$mode,shQuote(config),if(is.null(spec$data)) "NONE" else shQuote(input),shQuote(spec$output_dir),shQuote(spec$run_id))
  logf <- file.path(spec$output_dir,"julia.log")
  timeout <- .nl_timeout("nlrFlow.julia_timeout",3600)
  release_lock <- FALSE
  status <- suppressWarnings(system2(spec$julia,args=args,stdout=logf,stderr=logf,
                                     timeout=timeout))
  release_lock <- !identical(as.integer(status),124L)
  if(!identical(as.integer(status),0L)) {
    msg <- paste0("Julia SciML backend failed. See ",logf)
    rec <- .nl_backend_record(.nl_backend_identity("Julia",method=spec$mode),execution="failed",
      evidence=msg,details=list(exit_status=as.integer(status),log_file=logf,run_id=spec$run_id))
    stop(structure(list(message=msg,call=NULL,backend_record=rec),class=c("nlr_backend_error","error","condition")))
  }
  mf <- file.path(spec$output_dir,"manifest.json")
  if(!file.exists(mf)) stop("Julia did not produce a completion manifest.",call.=FALSE)
  manifest <- jsonlite::read_json(mf,simplifyVector=FALSE)
  if(!identical(ch,.nl_bridge_hash(config))||(!is.null(spec$data)&&!identical(ih,.nl_bridge_hash(input)))) stop("SciML inputs changed during execution.",call.=FALSE)
  if (!identical(environment,.nl_julia_environment(spec$julia_project)) ||
      !identical(runner_hash,.nl_bridge_hash(spec$runner)) ||
      !identical(runner_hash,.nl_bridge_hash(runner_copy)) ||
      !identical(executable_hash,.nl_bridge_hash(spec$julia))) stop("SciML environment or runner changed during execution.",call.=FALSE)
  evidence_environment <- .nl_julia_environment(environment_dir)
  evidence_environment$project <- environment$project
  if (!identical(environment,evidence_environment)) stop("Archived SciML environment changed.",call.=FALSE)
  .nl_julia_manifest_check(environment,manifest)
  .nl_julia_runtime_evidence(manifest)
  .nl_bridge_verify(spec,manifest,ch,ih)
  read_if <- function(name) if(name %in% names(manifest$files)) utils::read.csv(file.path(spec$output_dir,name),check.names=FALSE,stringsAsFactors=FALSE) else NULL
  out <- list(predictions=read_if("predictions.csv"),training=read_if("training.csv"),decomposition=read_if("decomposition.csv"),diagnostics=read_if("diagnostics.csv"),summary=read_if("summary.csv"),parameters=read_if("parameters.csv"),candidates=read_if("candidates.csv"),design=read_if("design.csv"),control=read_if("control.csv"),model_file=if("model.jls" %in% names(manifest$files)) file.path(spec$output_dir,"model.jls") else NULL,log_file=logf,optimizer_status=read_if("optimizer_status.csv"),manifest=manifest)
  .nl_bridge_validate_outputs(spec,out)
  out$scientific_status <- if(spec$mode %in% c("neural_ode","ude")) "exploratory_training" else if(spec$mode=="symbolic") "candidate_hypotheses" else "numerical_result_not_scientifically_validated"
  identity <- .nl_backend_identity("Julia",method=spec$mode)
  identity$version <- manifest$julia_version %||% NA_character_
  out$backend_record <- .nl_backend_record(identity,
    evidence="Transport and output schema verified; optimization and scientific validity not established",
    details=list(executable=spec$julia,project=manifest$project,packages=manifest$packages,
      environment_sha256=manifest$environment_manifest_sha256,environment=environment,environment_dir=environment_dir,threads=manifest$threads,
      runner_sha256=runner_hash,runner_evidence=runner_copy,executable_sha256=executable_hash,seed=spec$config$seed,optimizer_status=out$optimizer_status,
      run_id=spec$run_id,exit_status=as.integer(status)))
  out
}

#' Check whether the optional Julia/SciML backend is available
#'
#' Checks for a Julia executable and, optionally, whether the Julia packages used by
#' the nlrFlow SciML layer can be imported. No software is installed.
#' @param julia Optional path or executable name.
#' @param check_packages Logical; also test required Julia packages.
#' @details Windows execution aliases that cannot be read or have zero bytes are not accepted; set JULIA or julia= to the real binary. A package probe requires Project.toml and Manifest.toml, takes the cooperative environment lock, and does not establish scientific validity. Timeouts are configurable via \code{options(nlrFlow.julia_probe_timeout = 120)}.
#' @return A logical value with diagnostic attributes.
#' @references
#' Bezanson, J., Edelman, A., Karpinski, S. and Shah, V. B. (2017).
#' Julia: A fresh approach to numerical computing.
#' \emph{SIAM Review}, 59(1), 65--98. \doi{10.1137/141000671}
#'
#' Rackauckas, C. and Nie, Q. (2017). DifferentialEquations.jl: A performant
#' and feature-rich ecosystem for solving differential equations in Julia.
#' \emph{Journal of Open Research Software}, 5(1), 15.
#' \doi{10.5334/jors.151}
#' @examples
#' # Example 1: probe for a Julia executable only (no package import)
#' library(nlrFlow)
#' nl_sciml_available(check_packages = FALSE)
#' # Example 2: an explicit nonexistent executable is reported, not assumed
#' library(nlrFlow)
#' ok <- nl_sciml_available(julia = "definitely-not-julia-xyz",
#'                          check_packages = FALSE)
#' ok
#' attr(ok, "note")
#' # Example 3: full probe including Julia packages (declared, may be slow)
#' library(nlrFlow)
#' spec <- nl_sciml_setup(install = FALSE)
#' spec$packages
#' \dontrun{
#' nl_sciml_available(check_packages = TRUE)
#' }
#' @export
nl_sciml_available <- function(julia = NULL, check_packages = FALSE) {
  exe <- .nl_sciml_julia(julia); ok <- .nl_sciml_executable_ok(exe)
  packages_ok <- NA
  if (ok && isTRUE(check_packages)) {
    expr <- paste0('empty!(LOAD_PATH); append!(LOAD_PATH, ["@", "@stdlib"]); using TOML; string(VERSION) == get(TOML.parsefile(joinpath(dirname(Base.active_project()), "Manifest.toml")), "julia_version", "") || error("Julia version mismatch"); using ',paste(.nl_sciml_packages(),collapse=", "))
    packages_ok <- tryCatch(.nl_julia_probe(exe,.nl_sciml_project(),expr),error=function(e) FALSE)
    ok <- ok && packages_ok
  }
  structure(ok, julia = exe, packages_ok = packages_ok,
            scientific_validation = "not_established",
            note = if (!nzchar(exe)) "Julia executable not found."
            else if (!.nl_sciml_executable_ok(exe)) "Julia path is not a readable nonempty binary; use JULIA or julia= with the real executable, not a WindowsApps alias."
            else if (is.na(packages_ok))
              "Julia executable found; Julia packages not checked (use check_packages = TRUE)."
            else if (!isTRUE(packages_ok))
              "Julia found but the locked environment or import probe did not pass; inspect nl_sciml_setup()."
            else "Required package imports succeeded; scientific validation not established.")
}

#' Inspect the SciML backend map
#'
#' Returns the Julia packages used by blocks 68--74 and their roles.
#' @return A data frame.
#' @references
#' Bezanson, J., Edelman, A., Karpinski, S. and Shah, V. B. (2017).
#' Julia: A fresh approach to numerical computing.
#' \emph{SIAM Review}, 59(1), 65--98. \doi{10.1137/141000671}
#'
#' Rackauckas, C. and Nie, Q. (2017). DifferentialEquations.jl: A performant
#' and feature-rich ecosystem for solving differential equations in Julia.
#' \emph{Journal of Open Research Software}, 5(1), 15.
#' \doi{10.5334/jors.151}
#' @examples
#' # Example 1: full backend map (blocks 68-74 and their roles)
#' library(nlrFlow)
#' nl_sciml_info()
#' # Example 2: packages for a single block
#' library(nlrFlow)
#' subset(nl_sciml_info(), block == 69)
#' # Example 3: packages whose role mentions design or control
#' library(nlrFlow)
#' subset(nl_sciml_info(),
#'        grepl("design|control", role, ignore.case = TRUE))
#' @export
nl_sciml_info <- function() {
  data.frame(
    block = c(68,68,69,69,70,70,71,72,73,74,74),
    package = c("OrdinaryDiffEq","Lux","SciMLSensitivity","Optimization","NeuralPDE","ModelingToolkit",
                "SciMLSensitivity","SymbolicRegression","SciMLSensitivity","Optimization","OptimizationOptimJL"),
    role = c("ODE integration","neural derivative","differentiable UDE solver","parameter training",
             "PINN discretization and inverse problems","symbolic ODE/PDE definitions","missing-physics sensitivities",
             "equation discovery","gradient and solver diagnostics",
             "dynamic experimental design","bounded optimal control"),
    required = c(TRUE,TRUE,TRUE,TRUE,TRUE,FALSE,TRUE,TRUE,TRUE,TRUE,TRUE),
    stringsAsFactors = FALSE)
}

#' Prepare or install the optional Julia SciML environment
#'
#' By default this function only returns a reproducible setup specification. With
#' `install = TRUE`, it invokes the bundled Julia setup script. It never installs
#' Julia itself.
#' @param install Logical; actually run Julia package installation.
#' @param julia Optional Julia executable.
#' @param env_dir Directory for the dedicated Julia environment.
#' @details The default environment respects NLRFLOW_JULIA_PROJECT. First installation resolves dependencies together. Existing Project.toml and Manifest.toml are instantiated, not deliberately updated, with hashes checked. Use the Julia version recorded in the manifest; incomplete environments are rejected. No certified lock is bundled.
#' @return A setup report.
#' @references
#' Bezanson, J., Edelman, A., Karpinski, S. and Shah, V. B. (2017).
#' Julia: A fresh approach to numerical computing.
#' \emph{SIAM Review}, 59(1), 65--98. \doi{10.1137/141000671}
#'
#' Rackauckas, C. and Nie, Q. (2017). DifferentialEquations.jl: A performant
#' and feature-rich ecosystem for solving differential equations in Julia.
#' \emph{Journal of Open Research Software}, 5(1), 15.
#' \doi{10.5334/jors.151}
#' @examples
#' # Example 1: reproducible setup specification only (nothing installed)
#' library(nlrFlow)
#' nl_sciml_setup(install = FALSE)
#' # Example 2: Julia packages the SciML layer would use
#' library(nlrFlow)
#' nl_sciml_setup(install = FALSE)$packages
#' # Example 3: specification for a dedicated environment directory;
#' # actual installation is declared in dontrun (needs Julia)
#' library(nlrFlow)
#' env <- file.path(tempdir(), "nlr-sciml-env")
#' nl_sciml_setup(install = FALSE, env_dir = env)$environment
#' \dontrun{
#' nl_sciml_setup(install = TRUE, env_dir = env)
#' }
#' @export
nl_sciml_setup <- function(install = FALSE, julia = NULL,
                           env_dir = .nl_sciml_project()) {
  pkgs <- .nl_sciml_packages()
  exe <- .nl_sciml_julia(julia)
  out <- list(julia = exe, environment = normalizePath(env_dir, mustWork = FALSE), packages = pkgs,
              installed = FALSE, note = "Julia is optional. The core nlrFlow package remains usable without it. Set NLRFLOW_JULIA_PROJECT to use a non-default Julia environment.")
  if (!install) { out$environment_identity <- tryCatch(.nl_julia_environment(env_dir,FALSE),error=function(e) list(error=conditionMessage(e))); return(out) }
  if (!nzchar(exe)) stop("Julia executable was not found; install Julia first and rerun nl_sciml_setup(install=TRUE).", call. = FALSE)
  .nl_sciml_assert_executable(exe)
  script <- .nl_sciml_file("setup_sciml.jl"); if(!file.exists(script)) stop("Bundled setup_sciml.jl was not found.", call.=FALSE)
  dir.create(env_dir, recursive = TRUE, showWarnings = FALSE)
  lock <- .nl_julia_lock(normalizePath(env_dir,mustWork=TRUE))
  release_lock <- TRUE
  on.exit(if(release_lock) unlink(lock,recursive=TRUE),add=TRUE)
  before <- .nl_julia_environment(env_dir,FALSE)
  timeout <- .nl_timeout("nlrFlow.julia_setup_timeout",7200)
  release_lock <- FALSE
  status <- system2(exe, c("--startup-file=no",shQuote(script), shQuote(normalizePath(env_dir, mustWork = FALSE))),
                    timeout=timeout)
  release_lock <- !identical(as.integer(status),124L)
  out$exit_status <- as.integer(status)
  out$environment_identity <- tryCatch(.nl_julia_environment(env_dir),error=function(e) list(error=conditionMessage(e)))
  out$installed <- identical(as.integer(status),0L) && isTRUE(out$environment_identity$complete) &&
    (!before$complete || identical(before,out$environment_identity))
  if (out$installed) Sys.setenv(NLRFLOW_JULIA_PROJECT = normalizePath(env_dir, mustWork = FALSE))
  out
}

.nl_sciml_validate_dynamic_data <- function(data, time, states, covariates = character()) {
  if(!is.data.frame(data)||anyDuplicated(names(data))||!is.character(time)||!is.character(states)||!is.character(covariates)||anyNA(c(time,states,covariates))||length(time)!=1L||!length(states)||anyDuplicated(c(time,states,covariates))) stop("Time, states and covariates must be distinct named columns.",call.=FALSE)
  req <- unique(c(time, states, covariates)); if(!all(req %in% names(data))) stop("All time, state and covariate columns must be present in data.", call.=FALSE)
  if(!is.numeric(data[[time]]) || any(!vapply(data[c(states,covariates)], is.numeric, logical(1)))) stop("SciML time, states, and covariates must be numeric.", call.=FALSE)
  if(any(!is.finite(as.matrix(data[req])))) stop("SciML input columns must contain finite values.", call.=FALSE)
  if(anyDuplicated(data[[time]])) stop("Neural ODE/UDE input must represent one trajectory with one row per time; subset grouping units before fitting.", call.=FALSE)
  if(length(unique(data[[time]])) < 3L) stop("At least three distinct time points are required.", call.=FALSE)
  invisible(TRUE)
}

#' Fit a Neural ODE to an agronomic dynamic trajectory
#'
#' Fits a continuous-time neural differential equation in which a Lux neural
#' network represents the derivative of one or more observed states. Exogenous
#' covariates are linearly interpolated through time. Julia/SciML is an optional
#' backend; `dry_run=TRUE` returns the complete execution specification without
#' running Julia.
#' @param data Data frame for one dynamic trajectory.
#' @param time Time column.
#' @param states Character vector of response/state columns.
#' @param covariates Numeric time-varying covariates.
#' @param hidden Hidden-layer widths.
#' @param activation Activation function (`tanh`, `relu`, or `swish`).
#' @param maxiters Adam iterations before optional BFGS refinement.
#' @param learning_rate Adam learning rate.
#' @param weight_decay Nonnegative L2 penalty on neural-network parameters.
#' @param refine Logical; perform BFGS refinement.
#' @param seed Reproducible seed.
#' @param julia Julia executable.
#' @param output_dir Optional parent directory for a unique execution subdirectory.
#' @param dry_run Return specification without execution.
#' @param validation_after Optional finite cutoff; times at or before it train the model, later times are held out. At least three training times and one test time.
#' @param future_covariates_known Declare future exogenous covariates available at forecast origin; required for temporal holdout with covariates.
#' @param nonnegative State names for a sampled-grid nonnegativity diagnostic (not a constraint on the solver).
#' @details Temporal validation is conditional on a single initial observed state, fixed hyperparameters and supplied future covariates. Training loss, interpolation and state scaling use only the training prefix. No test observation resets the trajectory. Inspect `temporal_validation` for state-specific metrics and physical flags; no independent-trajectory generalization or uncertainty is established. UDEs with holdout additionally return mechanism-only predictions.
#' @return An `nlr_neural_ode` object or an `nlr_sciml_spec` in dry-run mode.
#' @references
#' Chen, R. T. Q., Rubanova, Y., Bettencourt, J. and Duvenaud, D. (2018).
#' Neural ordinary differential equations. *Advances in Neural
#' Information Processing Systems*, 31.
#'
#' Rackauckas, C. and Nie, Q. (2017). DifferentialEquations.jl -- a
#' performant and feature-rich ecosystem for solving differential equations
#' in Julia. *Journal of Open Research Software*, 5, 15.
#' @examples
#' # Example 1: fruit growth with temperature/water covariates (dry run: specification only, no Julia training)
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fruit_growth"),
#'             fruit_id == unique(nl_data("sciml_fruit_growth")$fruit_id)[1])
#' nl_neural_ode(d, "day_after_set", "fruit_mass_g",
#'               c("temperature_C", "soil_water_rel"), dry_run = TRUE)
#' # Example 2: crop biomass with four forcing covariates (dry run)
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_crop_growth"),
#'             plot_id == unique(nl_data("sciml_crop_growth")$plot_id)[1])
#' nl_neural_ode(d, "day", "biomass_g_m2",
#'               c("temperature_C", "PAR_MJ_m2_d", "soil_water_rel", "nitrogen_rel"),
#'               dry_run = TRUE)
#' # Example 3: two coupled physiological states (dry run)
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_physiology_dynamic"),
#'             plant_id == unique(nl_data("sciml_physiology_dynamic")$plant_id)[1])
#' nl_neural_ode(d, "hour", c("A_umol_CO2_m2_s", "gs_mol_H2O_m2_s"),
#'               c("PAR_umol_m2_s", "VPD_kPa", "leaf_temperature_C", "soil_water_rel"),
#'               dry_run = TRUE)
#' @export
nl_neural_ode <- function(data,time,states,covariates=character(),hidden=c(16,16),activation="tanh",
                          maxiters=500,learning_rate=.01,weight_decay=0,refine=TRUE,seed=20260817,
                          julia=NULL,output_dir=NULL,dry_run=FALSE,validation_after=NULL,future_covariates_known=FALSE,nonnegative=character()) {
  .nl_sciml_validate_dynamic_data(data,time,states,covariates); data<-data[order(data[[time]]),,drop=FALSE]
  activation<-match.arg(activation,c("tanh","relu","swish"))
  .nl_neural_controls(hidden,maxiters,learning_rate,refine,seed,dry_run)
  split <- .nl_neural_split(data,time,states,covariates,validation_after,future_covariates_known,nonnegative)
  if(!is.numeric(weight_decay)||length(weight_decay)!=1L||!is.finite(weight_decay)||weight_decay<0)stop("weight_decay must be a finite nonnegative scalar.",call.=FALSE)
  cfg<-list(time=time,states=states,covariates=covariates,hidden=as.integer(hidden),activation=activation,
            maxiters=as.integer(maxiters),learning_rate=learning_rate,weight_decay=weight_decay,refine=refine,seed=as.integer(seed),training_n=split$training_n,
            future_covariates_known=future_covariates_known,nonnegative=nonnegative)
  spec<-.nl_sciml_spec("neural_ode",cfg,data,julia,output_dir,dry_run); if(dry_run)return(spec)
  res<-.nl_sciml_execute(spec); res$temporal_validation <- .nl_neural_assess(spec,res$predictions)
  structure(c(list(method="neural_ode",data=data,time=time,states=states,covariates=covariates,spec=spec),res),class="nlr_neural_ode")
}

.nl_ude_template <- function(template, states, covariates, known_parameters) {
  template <- match.arg(template,c("generic","crop_growth_rue","fruit_growth","nitrogen_uptake","soil_carbon"))
  if(template=="generic") return(NULL)
  requirements <- list(
    crop_growth_rue=list(states=1L,covariates=c("PAR_MJ_m2_d","temperature_C","soil_water_rel"),parameters=c("RUE","Topt","Twidth","respiration")),
    fruit_growth=list(states=1L,covariates="soil_water_rel",parameters=c("r","K")),
    nitrogen_uptake=list(states=2L,covariates="soil_water_rel",parameters=c("vmax","Km")),
    soil_carbon=list(states=1L,covariates=c("temperature_C","soil_water_rel"),parameters=c("k","Q10")))
  rq <- requirements[[template]]
  if(length(states)!=rq$states) stop("Template '",template,"' requires ",rq$states," state(s).",call.=FALSE)
  missc <- setdiff(rq$covariates,covariates); if(length(missc)) stop("Template '",template,"' requires covariate(s): ",paste(missc,collapse=", "),call.=FALSE)
  missp <- setdiff(rq$parameters,names(known_parameters)); if(length(missp)) stop("Template '",template,"' requires known parameter(s): ",paste(missp,collapse=", "),call.=FALSE)
  if(template=="crop_growth_rue") return(c("kp[\"RUE\"]*cov[\"PAR_MJ_m2_d\"]*exp(-((cov[\"temperature_C\"]-kp[\"Topt\"])/kp[\"Twidth\"])^2)*cov[\"soil_water_rel\"]-kp[\"respiration\"]*u[1]"))
  if(template=="fruit_growth") return(c("kp[\"r\"]*u[1]*(1-u[1]/kp[\"K\"])*cov[\"soil_water_rel\"]"))
  if(template=="nitrogen_uptake") return(c("kp[\"vmax\"]*u[2]/(kp[\"Km\"]+u[2])*cov[\"soil_water_rel\"]", "-kp[\"vmax\"]*u[2]/(kp[\"Km\"]+u[2])*cov[\"soil_water_rel\"]"))
  if(template=="soil_carbon") return(c("-kp[\"k\"]*u[1]*(kp[\"Q10\"]^((cov[\"temperature_C\"]-20)/10))*cov[\"soil_water_rel\"]"))
}

#' Fit a Universal Differential Equation (UDE)
#'
#' Combines a known mechanistic derivative with a neural correction. This is the
#' preferred SciML mode when agronomic knowledge is available but incomplete.
#' Built-in templates cover radiation-use-efficiency crop growth, fruit growth,
#' N uptake, and soil-carbon turnover; advanced users may specify Julia derivative
#' expressions through `known_rhs` for dry-run inspection only.
#' @param data One dynamic trajectory.
#' @param time Time column.
#' @param states State columns.
#' @param covariates Numeric covariates.
#' @param template Mechanistic template or `generic`.
#' @param known_parameters Named numeric vector/list of mechanistic parameters.
#' @param known_rhs Optional Julia expressions, one per state, for generic dry-run specifications only.
#' @param neural_scale Multiplicative scale for the learned correction.
#' @param hidden Hidden-layer widths.
#' @param maxiters Training iterations.
#' @param learning_rate Adam learning rate.
#' @param weight_decay Nonnegative L2 penalty on the neural correction; useful for protecting mechanistic interpretability.
#' @param refine Logical BFGS refinement.
#' @param seed Seed.
#' @param julia Julia executable.
#' @param output_dir Optional parent directory for a unique execution subdirectory.
#' @param dry_run Return specification only.
#' @param validation_after Optional finite cutoff; times at or before it train the model, later times are held out. At least three training times and one test time.
#' @param future_covariates_known Declare future exogenous covariates available at forecast origin; required for temporal holdout with covariates.
#' @param nonnegative State names for a sampled-grid nonnegativity diagnostic (not a constraint on the solver).
#' @details Temporal validation is conditional on a single initial observed state, fixed hyperparameters and supplied future covariates. Training loss, interpolation and state scaling use only the training prefix. No test observation resets the trajectory. Inspect `temporal_validation` for state-specific metrics and physical flags; no independent-trajectory generalization or uncertainty is established. UDEs with holdout additionally return mechanism-only predictions.
#' @return An `nlr_ude` object or dry-run specification.
#' @references
#' Chen, R. T. Q., Rubanova, Y., Bettencourt, J. and Duvenaud, D. K. (2018).
#' Neural ordinary differential equations. \emph{Advances in Neural
#' Information Processing Systems}, 31, 6572--6583.
#'
#' Rackauckas, C. et al. (2020). Universal differential equations for
#' scientific machine learning. arXiv:2001.04385.
#'
#' Raissi, M., Perdikaris, P. and Karniadakis, G. E. (2019).
#' Physics-informed neural networks: A deep learning framework for solving
#' forward and inverse problems involving nonlinear partial differential
#' equations. \emph{Journal of Computational Physics}, 378, 686--707.
#' \doi{10.1016/j.jcp.2018.10.045}
#' @examples
#' # Example 1: crop-growth RUE template, dry-run specification only
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_crop_growth"),
#'             plot_id == unique(nl_data("sciml_crop_growth")$plot_id)[1])
#' nl_ude(d, "day", "biomass_g_m2",
#'        c("temperature_C", "PAR_MJ_m2_d", "soil_water_rel",
#'          "nitrogen_rel"),
#'        template = "crop_growth_rue",
#'        known_parameters = c(RUE = 2.8, Topt = 26, Twidth = 10,
#'                             respiration = .01),
#'        dry_run = TRUE)
#' \dontrun{
#' # Actual training needs the Julia/SciML backend.
#' nl_ude(d, "day", "biomass_g_m2",
#'        c("temperature_C", "PAR_MJ_m2_d", "soil_water_rel",
#'          "nitrogen_rel"),
#'        template = "crop_growth_rue",
#'        known_parameters = c(RUE = 2.8, Topt = 26, Twidth = 10,
#'                             respiration = .01))
#' }
#' # Example 2: fruit-growth template, dry-run specification only
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fruit_growth"),
#'             fruit_id == unique(nl_data("sciml_fruit_growth")$fruit_id)[1])
#' nl_ude(d, "day_after_set", "fruit_mass_g",
#'        c("temperature_C", "soil_water_rel"),
#'        template = "fruit_growth",
#'        known_parameters = c(r = .2, K = 200), dry_run = TRUE)
#' \dontrun{
#' nl_ude(d, "day_after_set", "fruit_mass_g",
#'        c("temperature_C", "soil_water_rel"),
#'        template = "fruit_growth",
#'        known_parameters = c(r = .2, K = 200))
#' }
#' # Example 3: nitrogen-uptake template with two states, dry-run only
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fertility_dynamic"),
#'             plot_id == unique(nl_data("sciml_fertility_dynamic")$plot_id)[1])
#' nl_ude(d, "day", c("plant_N_g_m2", "soil_mineral_N_mg_kg"),
#'        c("temperature_C", "soil_water_rel"),
#'        template = "nitrogen_uptake",
#'        known_parameters = c(vmax = .08, Km = 20), dry_run = TRUE)
#' \dontrun{
#' nl_ude(d, "day", c("plant_N_g_m2", "soil_mineral_N_mg_kg"),
#'        c("temperature_C", "soil_water_rel"),
#'        template = "nitrogen_uptake",
#'        known_parameters = c(vmax = .08, Km = 20))
#' }
#' @export
nl_ude <- function(data,time,states,covariates=character(),template=c("generic","crop_growth_rue","fruit_growth","nitrogen_uptake","soil_carbon"),
                   known_parameters=numeric(),known_rhs=NULL,neural_scale=1,hidden=c(16,16),maxiters=600,
                   learning_rate=.01,weight_decay=1e-6,refine=TRUE,seed=20260817,julia=NULL,output_dir=NULL,dry_run=FALSE,validation_after=NULL,future_covariates_known=FALSE,nonnegative=character()) {
  .nl_sciml_validate_dynamic_data(data,time,states,covariates);template<-match.arg(template);data<-data[order(data[[time]]),,drop=FALSE]
  .nl_neural_controls(hidden,maxiters,learning_rate,refine,seed,dry_run)
  split <- .nl_neural_split(data,time,states,covariates,validation_after,future_covariates_known,nonnegative)
  if(!is.numeric(neural_scale)||length(neural_scale)!=1L||!is.finite(neural_scale)||neural_scale<0)stop("neural_scale must be a finite nonnegative scalar.",call.=FALSE)
  kp <- .nl_ude_parameters(known_parameters,template)
  if(any(covariates %in% c("time","state","observed","fitted","known","neural","total"))) stop("Covariate name conflicts with UDE decomposition columns.",call.=FALSE)
  if(template!="generic"&&!is.null(known_rhs)) stop("Custom RHS requires template=generic.",call.=FALSE)
  rhs<-known_rhs %||% .nl_ude_template(template,states,covariates,kp);if(is.null(rhs)||length(rhs)!=length(states))stop("Provide one known_rhs expression per state or use a compatible template.",call.=FALSE)
  if(!is.numeric(weight_decay)||length(weight_decay)!=1L||!is.finite(weight_decay)||weight_decay<0)stop("weight_decay must be a finite nonnegative scalar.",call.=FALSE)
  cfg<-list(time=time,states=states,covariates=covariates,template=template,known_parameters=as.list(kp),known_rhs=as.list(rhs),
            neural_scale=neural_scale,hidden=as.integer(hidden),maxiters=as.integer(maxiters),learning_rate=learning_rate,weight_decay=weight_decay,
            refine=refine,seed=as.integer(seed),training_n=split$training_n,
            future_covariates_known=future_covariates_known,nonnegative=nonnegative)
  spec<-.nl_sciml_spec("ude",cfg,data,julia,output_dir,dry_run);if(dry_run)return(spec)
  res<-.nl_sciml_execute(spec); res$temporal_validation <- .nl_neural_assess(spec,res$predictions);structure(c(list(method="ude",data=data,time=time,states=states,covariates=covariates,template=template,spec=spec),res),class="nlr_ude")
}

#' Fit a physics-informed neural network (PINN)
#'
#' Provides PINN workflows for a discretized one-dimensional Richards soil-water
#' equation and for simple ODE growth templates. The Richards mode uses soil-depth
#' states and can combine physical residuals with observed water contents through
#' NeuralPDE's ODE-specialized PINN algorithm.
#' @param data Data frame.
#' @param problem `richards_1d`, `logistic_growth`, or `first_order_nutrient`.
#' @param time Time column.
#' @param response Response/state column for one-state problems; water-content column for Richards mode.
#' @param depth Depth column for `richards_1d`.
#' @param covariates Richards-only forcing columns: at most one rain/irrigation and one ET column, in mm/day, constant across depths per time.
#' @param parameters Named physical parameters. Richards expects `theta_r`, `theta_s`, `alpha`, `n`, and `Ks`.
#' @param estimate_parameters Logical; inverse estimation is dry-run only pending a validated constrained adapter.
#' @param hidden Hidden-layer widths.
#' @param maxiters Maximum PINN optimizer iterations.
#' @param strategy Collocation strategy: `weighted_interval` (recommended for ODE-specialized PINNs) or `grid` (mainly for testing/reproducibility).
#' @param collocation_points Number of collocation samples used by `weighted_interval`.
#' @param seed Seed.
#' @param julia Julia executable.
#' @param output_dir Parent directory for a unique execution subdirectory.
#' @param dry_run Return execution specification only.
#' @param audit_points NULL (sampled diagnostics only) or integer >= 11: dense time-grid audit against a conventional ODE solver, with separate initial, physics, data and balance errors. Not external validation.
#' @details Richards is a depth-semidiscretized ODE with prescribed surface influx, ET sink and free drainage; no generic PDE or inverse fit. Diagnostics are not training losses or certified physical constraints.
#' @return An `nlr_pinn` object or dry-run specification.
#' @references
#' Raissi, M., Perdikaris, P. and Karniadakis, G. E. (2019). Physics-informed
#' neural networks: a deep learning framework for solving forward and
#' inverse problems involving nonlinear partial differential equations.
#' *Journal of Computational Physics*, 378, 686--707.
#'
#' van Genuchten, M. Th. (1980). A closed-form equation for predicting the
#' hydraulic conductivity of unsaturated soils. *Soil Science Society
#' of America Journal*, 44, 892--898.
#' @examples
#' # Example 1: 1-D Richards soil-water problem (dry run: specification only, no Julia training)
#' library(nlrFlow)
#' s <- nl_data("sciml_soil_water")
#' nl_pinn(s, "richards_1d", "day", "theta_cm3_cm3", depth = "depth_cm",
#'         covariates = c("rain_mm_d", "ET0_mm_d"),
#'         parameters = c(theta_r = 0.06, theta_s = 0.46, alpha = 0.035, n = 1.55, Ks = 12),
#'         dry_run = TRUE)
#' # Example 2: logistic fruit growth template (dry run)
#' library(nlrFlow)
#' f <- subset(nl_data("sciml_fruit_growth"),
#'             fruit_id == unique(nl_data("sciml_fruit_growth")$fruit_id)[1])
#' nl_pinn(f, "logistic_growth", "day_after_set", "fruit_mass_g",
#'         parameters = c(r = 0.2, K = 200), dry_run = TRUE)
#' # Example 3: first-order nutrient template (dry run)
#' library(nlrFlow)
#' n <- subset(nl_data("sciml_fertility_dynamic"),
#'             plot_id == unique(nl_data("sciml_fertility_dynamic")$plot_id)[1])
#' nl_pinn(n, "first_order_nutrient", "day", "plant_N_g_m2",
#'         parameters = c(k = 0.08, K = 18), dry_run = TRUE)
#' @export
nl_pinn <- function(data,problem=c("richards_1d","logistic_growth","first_order_nutrient"),time,response,depth=NULL,
                    covariates=character(),parameters=numeric(),estimate_parameters=FALSE,hidden=c(24,24),maxiters=1500,
                    strategy=c("weighted_interval","grid"),collocation_points=500,seed=20260817,julia=NULL,output_dir=NULL,dry_run=FALSE,audit_points=NULL) {
  problem<-match.arg(problem);strategy<-match.arg(strategy)
  .nl_pinn_controls(data,time,response,depth,covariates,problem,parameters,
                    estimate_parameters,hidden,maxiters,collocation_points,seed,dry_run,audit_points)
  if(problem=="richards_1d"&&(is.null(depth)||length(depth)!=1L||!nzchar(depth)))stop("depth must name the soil-depth column for richards_1d.",call.=FALSE)
  req<-c(time,response,covariates);if(problem=="richards_1d")req<-c(req,depth)
  if(!all(req%in%names(data)))stop("PINN columns are missing from data.",call.=FALSE);if(any(!vapply(data[req],is.numeric,logical(1))))stop("PINN input columns must be numeric.",call.=FALSE)
  if(any(!is.finite(as.matrix(data[req]))))stop("PINN input columns must contain finite values.",call.=FALSE)
  if(problem=="richards_1d" && (anyDuplicated(data[c(time,depth)]) || length(unique(data[[depth]]))<2L || nrow(data)!=length(unique(data[[time]]))*length(unique(data[[depth]])))) stop("Richards requires a unique complete depth-time grid with at least two depths.",call.=FALSE)
  if(problem!="richards_1d"&&anyDuplicated(data[[time]]))stop("One-state PINN input must contain one row per time; subset grouping units before fitting.",call.=FALSE)
  if(length(unique(data[[time]]))<3L)stop("At least three distinct times are required.",call.=FALSE)
  if(length(hidden)<1L||any(!is.finite(hidden))||any(hidden<1))stop("hidden must contain positive finite layer widths.",call.=FALSE)
  pars<-as.numeric(parameters);names(pars)<-names(parameters)
  required_pars<-switch(problem,richards_1d=c("theta_r","theta_s","alpha","n","Ks"),logistic_growth=c("r","K"),first_order_nutrient=c("k","K"))
  if(!all(required_pars%in%names(pars)))stop(problem," PINN requires parameter(s): ",paste(required_pars,collapse=", "),".",call.=FALSE)
  if(any(!is.finite(pars[required_pars])))stop("PINN physical parameters must be finite.",call.=FALSE)
  if(problem=="richards_1d"&&(pars["theta_r"]<0||pars["theta_s"]>1||pars["theta_s"]<=pars["theta_r"]||pars["alpha"]<=0||pars["n"]<=1||pars["Ks"]<=0))stop("Richards parameters require theta_s > theta_r, alpha > 0, n > 1, and Ks > 0.",call.=FALSE)
  if(problem=="logistic_growth"&&any(pars[c("r","K")]<=0))stop("Logistic PINN requires r > 0 and K > 0.",call.=FALSE)
  if(problem=="first_order_nutrient"&&any(pars[c("k","K")]<=0))stop("First-order nutrient PINN requires k > 0 and K > 0.",call.=FALSE)
  if(!is.numeric(collocation_points)||length(collocation_points)!=1L||!is.finite(collocation_points)||collocation_points<50)stop("collocation_points must be a finite scalar >= 50.",call.=FALSE)
  if(problem=="richards_1d") {
    if(any(data[[depth]]<0)) stop("Richards depths must be nonnegative cm.",call.=FALSE)
    if(any(data[[response]]<0 | data[[response]]>1)) stop("Water content must be a fraction in [0,1].",call.=FALSE)
    initial <- data[[time]]==min(data[[time]])
    if(any(data[[response]][initial]<pars["theta_r"] | data[[response]][initial]>pars["theta_s"])) stop("Initial water content outside hydraulic bounds.",call.=FALSE)
    roles <- .nl_pinn_forcing(data,time,covariates)
  } else roles <- list(rain=NULL,et=NULL)
  cfg<-list(problem=problem,time=time,response=response,depth=depth,covariates=covariates,parameters=as.list(pars),
            estimate_parameters=estimate_parameters,hidden=as.integer(hidden),maxiters=as.integer(maxiters),strategy=strategy,
            collocation_points=as.integer(collocation_points),seed=as.integer(seed),
            audit_points=if(is.null(audit_points)) NULL else as.integer(audit_points),
            rain_column=roles$rain,et_column=roles$et)
  spec<-.nl_sciml_spec("pinn",cfg,data,julia,output_dir,dry_run);if(dry_run)return(spec)
  res<-.nl_sciml_execute(spec);structure(c(list(method="pinn",data=data,problem=problem,time=time,response=response,depth=depth,spec=spec),res),class="nlr_pinn")
}

#' Extract and summarize the missing mechanism learned by a UDE
#'
#' Separates known and neural derivative contributions, computes their relative
#' importance, and identifies where the learned correction is largest.
#' @param object An `nlr_ude` object.
#' @param state Optional state name; defaults to all states.
#' @param threshold Relative neural contribution used to flag important regions.
#' @details The summary is an unweighted arithmetic mean across sampled rows within each state. It is not a time-integrated contribution, and opposing components may cancel in the total derivative. A zero denominator is protected by machine epsilon. For time-weighted contributions, cancellation and partition-specific summaries see nl_sciml_interpret(). Neither function identifies a causal mechanism.
#' @return An `nlr_missing_physics` object.
#' @references
#' Rackauckas C, Ma Y, Martensen J, Warner C, Zubov K, Supekar R, Skinner D,
#' Ramadhan A, Edelman A (2020) Universal Differential Equations for
#' Scientific Machine Learning. arXiv:2001.04385. Brunton SL, Proctor JL,
#' Kutz JN (2016) Discovering Governing Equations from Data by Sparse
#' Identification of Nonlinear Dynamical Systems. Proceedings of the National
#' Academy of Sciences 113(15):3932-3937. doi:10.1073/pnas.1517384113.
#' @examples
#' # Synthetic diagnostic fixtures, not evidence from fitted scientific
#' # models.
#' # Example 1: biomass state, small neural correction
#' library(nlrFlow)
#' fake1 <- structure(list(decomposition=data.frame(
#'                      time=0:2, state="biomass", known=c(2, 2, 1),
#'                      neural=c(.2, .6, .1), total=c(2.2, 2.6, 1.1))),
#'                    class="nlr_ude")
#' nl_missing_physics(fake1)
#' # Example 2: fruit state with sign-changing correction, lower threshold
#' library(nlrFlow)
#' fake2 <- structure(list(decomposition=data.frame(
#'                      time=0:2, state="fruit", known=c(3, 2, 1),
#'                      neural=c(.1, -.2, .5), total=c(3.1, 1.8, 1.5))),
#'                    class="nlr_ude")
#' nl_missing_physics(fake2, threshold=.15)
#' # Example 3: single named state selected from the decomposition
#' library(nlrFlow)
#' fake3 <- structure(list(decomposition=data.frame(
#'                      time=0:2, state=c("plantN", "plantN", "plantN"),
#'                      known=c(.5, .4, .3), neural=c(.3, .1, .05),
#'                      total=c(.8, .5, .35))),
#'                    class="nlr_ude")
#' nl_missing_physics(fake3, "plantN")
#' @export
nl_missing_physics <- function(object,state=NULL,threshold=.25) {
  if(!is.numeric(threshold)||length(threshold)!=1L||!is.finite(threshold)||threshold<0||threshold>1)stop("threshold must be between 0 and 1.",call.=FALSE)
  if(!inherits(object,"nlr_ude"))stop("object must be an executed nlr_ude result; a dry-run specification has no learned mechanism.",call.=FALSE)
  d<-object$decomposition;if(is.null(d))stop("The UDE backend did not return decomposition.csv.",call.=FALSE)
  if(!is.null(state)){if(!state%in%d$state)stop("Requested state is absent.",call.=FALSE);d<-d[d$state==state,,drop=FALSE]}
  den<-pmax(abs(d$known)+abs(d$neural),.Machine$double.eps);d$neural_fraction<-abs(d$neural)/den;d$important<-d$neural_fraction>=threshold
  sm<-stats::aggregate(cbind(abs_known=abs(d$known),abs_neural=abs(d$neural),neural_fraction=d$neural_fraction),list(state=d$state),mean,na.rm=TRUE)
  structure(list(decomposition=d,summary=sm,threshold=threshold,source=object),class="nlr_missing_physics")
}

#' Discover symbolic equations from a learned UDE correction
#'
#' Applies SymbolicRegression.jl to the learned neural derivative. The returned
#' Pareto frontier is a hypothesis set, not proof of a biological law; candidates
#' should be validated and, ideally, tested in new experiments.
#' @param object Executed `nlr_ude` or `nlr_missing_physics` object.
#' @param predictors Columns of the decomposition table used to explain the neural correction.
#' @param state Optional state.
#' @param niterations Symbolic-regression iterations.
#' @param binary_operators Allowed binary operators.
#' @param unary_operators Allowed unary operators.
#' @param maxsize Maximum expression size.
#' @param seed Seed.
#' @param parallelism SymbolicRegression.jl search mode: `serial` (default, reproducibility-focused) or `multithreading`.
#' @param deterministic Logical; request deterministic birth-order bookkeeping. This requires serial search.
#' @param julia Julia executable.
#' @param output_dir Parent directory for a unique execution subdirectory.
#' @param dry_run Return specification only.
#' @param validation_after Optional finite time cutoff for symbolic search. Defaults to the source UDE training boundary when available. Validation measures fidelity to the neural correction, not the biological mechanism.
#' @return An `nlr_ude_discovery` object or dry-run specification.
#' @references
#' Rackauckas, C. et al. (2020). Universal differential equations for
#' scientific machine learning. arXiv:2001.04385.
#'
#' Cranmer, M. (2023). Interpretable machine learning for science with
#' PySR and SymbolicRegression.jl. arXiv:2305.01582.
#'
#' Schmidt, M. and Lipson, H. (2009). Distilling free-form natural laws
#' from experimental data. \emph{Science}, 324(5923), 81--85.
#' \doi{10.1126/science.1165893}
#' @examples
#' # Example 1: crop-growth UDE correction, dry-run specification only
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_crop_growth"),
#'             plot_id == unique(nl_data("sciml_crop_growth")$plot_id)[1])
#' u <- nl_ude(d, "day", "biomass_g_m2",
#'             c("temperature_C", "PAR_MJ_m2_d", "soil_water_rel",
#'               "nitrogen_rel"),
#'             template = "crop_growth_rue",
#'             known_parameters = c(RUE = 2.8, Topt = 26, Twidth = 10,
#'                                  respiration = .01),
#'             dry_run = TRUE)
#' nl_ude_discover(u, c("nitrogen_rel", "soil_water_rel"), dry_run = TRUE)
#' \dontrun{
#' # Symbolic search on a trained UDE needs Julia/SymbolicRegression.jl.
#' nl_ude_discover(u, c("nitrogen_rel", "soil_water_rel"))
#' }
#' # Example 2: fruit-growth UDE correction, dry-run specification only
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fruit_growth"),
#'             fruit_id == unique(nl_data("sciml_fruit_growth")$fruit_id)[1])
#' u <- nl_ude(d, "day_after_set", "fruit_mass_g",
#'             c("temperature_C", "soil_water_rel"),
#'             template = "fruit_growth",
#'             known_parameters = c(r = .2, K = 200), dry_run = TRUE)
#' nl_ude_discover(u, c("temperature_C", "soil_water_rel"),
#'                 dry_run = TRUE)
#' \dontrun{
#' nl_ude_discover(u, c("temperature_C", "soil_water_rel"))
#' }
#' # Example 3: nitrogen-uptake UDE, one named state, dry-run only
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fertility_dynamic"),
#'             plot_id == unique(nl_data("sciml_fertility_dynamic")$plot_id)[1])
#' u <- nl_ude(d, "day", c("plant_N_g_m2", "soil_mineral_N_mg_kg"),
#'             c("temperature_C", "soil_water_rel"),
#'             template = "nitrogen_uptake",
#'             known_parameters = c(vmax = .08, Km = 20), dry_run = TRUE)
#' nl_ude_discover(u, c("temperature_C", "soil_water_rel"),
#'                 state = "plant_N_g_m2", dry_run = TRUE)
#' \dontrun{
#' nl_ude_discover(u, c("temperature_C", "soil_water_rel"),
#'                 state = "plant_N_g_m2")
#' }
#' @export
nl_ude_discover <- function(object,predictors,state=NULL,niterations=200,binary_operators=c("+","-","*","/"),
                            unary_operators=c("exp","log","sqrt"),maxsize=18,seed=20260817,
                            parallelism=c("serial","multithreading"),deterministic=TRUE,
                            julia=NULL,output_dir=NULL,dry_run=FALSE,validation_after=NULL) {
  parallelism<-match.arg(parallelism)
  .nl_symbolic_controls(niterations,maxsize,seed)
  if(!is.logical(deterministic)||length(deterministic)!=1L||is.na(deterministic)) stop("deterministic must be a logical scalar.",call.=FALSE)
  if(isTRUE(deterministic)&&parallelism!="serial")stop("deterministic=TRUE requires parallelism='serial' in SymbolicRegression.jl.",call.=FALSE)
  base_cfg<-list(predictors=predictors,state=state,niterations=as.integer(niterations),binary_operators=binary_operators,unary_operators=unary_operators,maxsize=as.integer(maxsize),seed=as.integer(seed),parallelism=parallelism,deterministic=isTRUE(deterministic),validation_after=validation_after)
  if(inherits(object,"nlr_sciml_spec") && isTRUE(dry_run)) {cfg<-c(list(source_spec=object$config),base_cfg);return(.nl_sciml_spec("ude_symbolic",cfg,NULL,julia,output_dir,TRUE))}
  if(!inherits(object,c("nlr_ude","nlr_missing_physics"))) stop("An executed UDE or missing-physics result is required.",call.=FALSE)
  prep <- .nl_ude_symbolic_data(object,predictors,state,validation_after)
  d <- prep$data; state <- prep$state
  base_cfg$state <- state; base_cfg$validation_after <- prep$cutoff
  cfg<-c(list(response="neural",training_n=length(prep$split$train)),base_cfg)
  spec<-.nl_sciml_spec("symbolic",cfg,d,julia,output_dir,dry_run);if(dry_run)return(spec);res<-.nl_sciml_execute(spec)
  structure(c(list(method="ude_symbolic",source=object,predictors=predictors,state=state,spec=spec,split=prep$split,source_cut=prep$source_cut,validation_target="neural derivative fidelity"),res),class="nlr_ude_discovery")
}

#' Diagnose Neural ODE, UDE, and PINN fits
#'
#' Combines data-fit error, training stability, physics loss when available,
#' neural-correction magnitude, and seed-to-seed variability into an interpretable
#' diagnostic table.
#' @param object Executed Neural ODE, UDE, or PINN object.
#' @param thresholds Named thresholds for `rmse_ratio`, `physics_loss`, and `neural_fraction`.
#' @param seed_fits Optional list of repeated fits from different seeds.
#' @return An `nlr_sciml_diagnostics` object.
#' @references
#' Chen, R. T. Q., Rubanova, Y., Bettencourt, J. and Duvenaud, D. K. (2018).
#' Neural ordinary differential equations. \emph{Advances in Neural
#' Information Processing Systems}, 31, 6572--6583.
#'
#' Rackauckas, C. et al. (2020). Universal differential equations for
#' scientific machine learning. arXiv:2001.04385.
#'
#' Raissi, M., Perdikaris, P. and Karniadakis, G. E. (2019).
#' Physics-informed neural networks: A deep learning framework for solving
#' forward and inverse problems involving nonlinear partial differential
#' equations. \emph{Journal of Computational Physics}, 378, 686--707.
#' \doi{10.1016/j.jcp.2018.10.045}
#' @examples
#' # Example 1: synthetic Neural ODE fixture (not a fitted scientific model)
#' library(nlrFlow)
#' f1 <- structure(list(
#'   predictions = data.frame(time = 0:2, y_observed = c(1, 2, 3),
#'                            y_predicted = c(1.1, 2.1, 2.9)),
#'   time = "time", states = "y",
#'   training = data.frame(iteration = 1:3, loss = c(1, .2, .05))),
#'   class = "nlr_neural_ode")
#' nl_sciml_diagnose(f1)
#' # Example 2: synthetic UDE fixture with known/neural decomposition
#' library(nlrFlow)
#' f2 <- structure(list(
#'   predictions = data.frame(time = 0:2, y_observed = c(1, 2, 3),
#'                            y_predicted = c(1, 2, 3)),
#'   time = "time", states = "y",
#'   training = data.frame(iteration = 1:2, loss = c(.2, .02)),
#'   decomposition = data.frame(known = c(1, 1, 1),
#'                              neural = c(.1, .2, .1))),
#'   class = "nlr_ude")
#' nl_sciml_diagnose(f2)
#' # Example 3: synthetic PINN fixture with a physics-loss diagnostic
#' library(nlrFlow)
#' f3 <- structure(list(
#'   predictions = data.frame(time = 0:2, y_observed = c(1, 2, 3),
#'                            y_predicted = c(1, 2.2, 2.8)),
#'   time = "time", states = "y",
#'   diagnostics = data.frame(metric = "physics_loss", value = .01)),
#'   class = "nlr_pinn")
#' nl_sciml_diagnose(f3)
#' @export
nl_sciml_diagnose <- function(object,thresholds=c(rmse_ratio=.20,physics_loss=.05,neural_fraction=.50),seed_fits=NULL) {
  if(inherits(object,"nlr_sciml_spec"))stop("Diagnostics require an executed fit, not dry_run=TRUE.",call.=FALSE)
  ok<-inherits(object,c("nlr_neural_ode","nlr_ude","nlr_pinn"));if(!ok)stop("Unsupported SciML object.",call.=FALSE)
  pr<-object$predictions;if(is.null(pr))stop("No predictions were returned.",call.=FALSE)
  rows<-list()
  if(all(c("observed","predicted")%in%names(pr))){
    st<-as.character(object$response %||% "state");rmse<-.nl_rmse(pr$observed,pr$predicted);scale<-diff(range(pr$observed,na.rm=TRUE));ratio<-rmse/max(scale,.Machine$double.eps)
    rows[[length(rows)+1]]<-data.frame(metric=paste0("RMSE_ratio:",st[1]),value=ratio,threshold=thresholds["rmse_ratio"],status=if(ratio<=thresholds["rmse_ratio"])"PASS" else "CHECK")
  } else {
    state_cols<-as.character(object$states %||% object$response)
    for(st in state_cols){obsnm<-paste0(st,"_observed");prednm<-paste0(st,"_predicted");if(!all(c(obsnm,prednm)%in%names(pr)))next;rmse<-.nl_rmse(pr[[obsnm]],pr[[prednm]]);scale<-diff(range(pr[[obsnm]],na.rm=TRUE));ratio<-rmse/max(scale,.Machine$double.eps);rows[[length(rows)+1]]<-data.frame(metric=paste0("RMSE_ratio:",st),value=ratio,threshold=thresholds["rmse_ratio"],status=if(ratio<=thresholds["rmse_ratio"])"PASS" else "CHECK")}
  }
  if(!is.null(object$diagnostics)&&all(c("metric","value")%in%names(object$diagnostics))){z<-object$diagnostics;for(i in seq_len(nrow(z))){thr<-if(z$metric[i]=="physics_loss")thresholds["physics_loss"] else NA;rows[[length(rows)+1]]<-data.frame(metric=z$metric[i],value=z$value[i],threshold=thr,status=if(is.finite(thr)&&z$value[i]>thr)"CHECK" else "INFO")}}
  if(inherits(object,"nlr_ude")&&!is.null(object$decomposition)){den<-abs(object$decomposition$known)+abs(object$decomposition$neural);nf<-mean(abs(object$decomposition$neural)/pmax(den,.Machine$double.eps),na.rm=TRUE);rows[[length(rows)+1]]<-data.frame(metric="mean_neural_fraction",value=nf,threshold=thresholds["neural_fraction"],status=if(nf<=thresholds["neural_fraction"])"PASS" else "CHECK")}
  seed_sd<-NA_real_;if(!is.null(seed_fits)&&length(seed_fits)>1){lastloss<-vapply(seed_fits,function(z){tr<-z$training;if(is.null(tr)||!"loss"%in%names(tr))NA_real_ else tail(tr$loss,1)},numeric(1));seed_sd<-stats::sd(lastloss,na.rm=TRUE);rows[[length(rows)+1]]<-data.frame(metric="seed_final_loss_sd",value=seed_sd,threshold=NA,status="INFO")}
  structure(list(table=if(length(rows))do.call(rbind,rows) else data.frame(),training=object$training,seed_sd=seed_sd,object=object),class="nlr_sciml_diagnostics")
}

#' Optimize measurement times for a dynamic SciML model
#'
#' Scores candidate times using trajectory curvature, predictive disagreement, or
#' uncertainty supplied by an executed dynamic model. It can be used after a UDE
#' or Neural ODE to decide when the next destructive or sensor measurement should
#' be collected.
#' @param object Executed SciML model or a list of competing executed models; NULL for information design.
#' @param candidates Candidate time or depth values.
#' @param dimension Design axis: `time` for all dynamic models or `depth` for long-form Richards PINN output.
#' @param n_points Number of times to select.
#' @param criterion `curvature`, `discrimination`, `uncertainty`, or `information` (local regularized D-optimal design).
#' @param sensitivities Numeric matrix with one row per candidate in input order, for information design.
#' @param observation_sd Known positive scalar or candidate-aligned observation SD.
#' @param prior_precision Positive definite baseline information matrix, required for information design.
#' @param state State to compare; required for multi-state trajectories. NULL uses the sole state.
#' @param min_distance Minimum spacing between selected times.
#' @return An `nlr_dynamic_design` object.
#' @references
#' Box GEP, Hill WJ (1967) Discrimination Among Mechanistic Models.
#' Technometrics 9(1):57-71. Fedorov VV (1972) Theory of Optimal Experiments.
#' Academic Press, New York. Atkinson AC, Donev AN, Tobias RD (2007) Optimum
#' Experimental Designs, with SAS. Oxford University Press.
#' @examples
#' # Synthetic diagnostic fixtures, not evidence from fitted scientific
#' # models.
#' # Example 1: curvature criterion on a single executed-model fixture
#' library(nlrFlow)
#' x <- data.frame(time=seq(0, 30, by=3),
#'                 fruit_mass_g=seq(5, 190, length.out=11))
#' fake <- structure(list(predictions=data.frame(
#'                     time=x$time, fruit_mass_g_predicted=x$fruit_mass_g),
#'                   time="time", states="fruit_mass_g"),
#'                   class="nlr_neural_ode")
#' nl_dynamic_design(fake, 0:30, 3)
#' # Example 2: discrimination criterion between two competing fixtures
#' library(nlrFlow)
#' a <- structure(list(predictions=data.frame(time=0:20,
#'                     y_predicted=0:20),
#'                     time="time", states="y"), class="nlr_neural_ode")
#' b <- structure(list(predictions=data.frame(time=0:20,
#'                     y_predicted=(0:20)^1.15),
#'                     time="time", states="y"), class="nlr_neural_ode")
#' nl_dynamic_design(list(a, b), 0:20, 3, criterion="discrimination")
#' # Example 3: information criterion from sensitivities, no fitted object
#' library(nlrFlow)
#' t <- c(1, 2, 4, 8)
#' nl_dynamic_design(NULL, t, 2, criterion="information",
#'                   sensitivities=cbind(1-exp(-.4*t), 2*t*exp(-.4*t)),
#'                   prior_precision=diag(.1, 2))
#' @export
nl_dynamic_design <- function(object,candidates,n_points=3,criterion=c("curvature","discrimination","uncertainty","information"),min_distance=0,dimension=c("time","depth"),sensitivities=NULL,observation_sd=1,prior_precision=NULL,state=NULL) {
  dimension<-match.arg(dimension);criterion<-match.arg(criterion)
  if(!is.numeric(candidates)||any(!is.finite(candidates)))stop("candidates must be finite numeric values.",call.=FALSE)
  cand<-sort(unique(candidates))
  if(inherits(object,"nlr_sciml_spec"))stop("Dynamic design requires an executed fit, not dry_run=TRUE.",call.=FALSE)
  if(length(cand)<1L||any(!is.finite(cand)))stop("candidates must contain finite times.",call.=FALSE)
  if(!is.numeric(n_points)||length(n_points)!=1L||!is.finite(n_points)||n_points<1||n_points!=floor(n_points))stop("n_points must be >= 1.",call.=FALSE)
  if(!is.numeric(min_distance)||length(min_distance)!=1L||!is.finite(min_distance)||min_distance<0)stop("min_distance must be a finite nonnegative scalar.",call.=FALSE)
  if(criterion=="information") {
    if(dimension!="time")stop("Information design currently supports time only.",call.=FALSE)
    return(.nl_dynamic_information(candidates,n_points,min_distance,sensitivities,observation_sd,prior_precision))
  }
  mods<-if(is.list(object)&&!inherits(object,c("nlr_neural_ode","nlr_ude","nlr_pinn")))object else list(object)
  if(!length(mods))stop("No dynamic models supplied.",call.=FALSE)
  long<-vapply(mods,function(z) all(c("time","depth","predicted")%in%names(z$predictions)),logical(1))
  if(any(long)&&!all(long))stop("Cannot compare depth-averaged and ordinary trajectories.",call.=FALSE)
  getcurve<-function(z,cand){
    p<-z$predictions;if(is.null(p))stop("Each object must contain predictions.",call.=FALSE)
    if(all(c("time","depth","predicted")%in%names(p))){
      if(any(!is.finite(p$predicted))||any(!is.finite(p[[dimension]])))stop("Nonfinite Richards trajectory.",call.=FALSE)
      a<-stats::aggregate(p$predicted,list(candidate=p[[dimension]]),mean); x<-a$candidate;y<-a$x
    } else {
      if(dimension=="depth")stop("dimension='depth' is currently supported for long-form Richards PINN outputs only.",call.=FALSE)
      time<-if("time"%in%names(p)) "time" else z$time %||% names(p)[1]; ss<-z$states %||% z$response
      if(is.null(state)&&length(ss)!=1L)stop("Specify state for multi-state trajectories.",call.=FALSE)
      st<-state %||% ss; if(length(st)!=1L||!st%in%ss)stop("State absent from model.",call.=FALSE)
      pred<-paste0(st,"_predicted"); if(!pred%in%names(p)||!time%in%names(p))stop("No aligned predicted state column was found.",call.=FALSE)
      x<-p[[time]];y<-p[[pred]]
    }
    if(length(x)<2L||any(!is.finite(x))||any(!is.finite(y))||anyDuplicated(x)||any(cand<min(x)|cand>max(x)))stop("Candidates require common finite trajectory support without extrapolation.",call.=FALSE)
    stats::approx(x,y,xout=cand,rule=1)$y
  }
  if(is.null(state)&&length(mods)>1L&&!all(vapply(mods,function(z) identical(z$states %||% z$response,mods[[1]]$states %||% mods[[1]]$response),logical(1))))stop("Competing models require the same state.",call.=FALSE)
  P<-do.call(cbind,lapply(mods,getcurve,cand=cand))
  if(criterion=="discrimination"&&ncol(P)<2)stop("discrimination requires at least two competing dynamic models.",call.=FALSE)
  if(criterion=="uncertainty"&&ncol(P)<2)stop("uncertainty currently requires an ensemble/list of at least two fitted dynamic models; use curvature for a single deterministic trajectory.",call.=FALSE)
  score<-if(criterion=="discrimination")apply(P,1,stats::var) else if(criterion=="curvature"){
    m<-rowMeans(P);curv<-numeric(length(cand))
    if(length(cand)>2L){
      left<-(m[2:(length(m)-1)]-m[1:(length(m)-2)])/(cand[2:(length(cand)-1)]-cand[1:(length(cand)-2)])
      right<-(m[3:length(m)]-m[2:(length(m)-1)])/(cand[3:length(cand)]-cand[2:(length(cand)-1)])
      span<-(cand[3:length(cand)]-cand[1:(length(cand)-2)])/2
      curv[2:(length(cand)-1)]<-abs(right-left)/pmax(span,.Machine$double.eps)
    }
    curv
  } else apply(P,1,stats::sd)
  selected<-numeric();eligible<-rep(TRUE,length(cand));for(i in seq_len(min(n_points,length(cand)))){s<-score;s[!eligible]<--Inf;j<-which.max(s);if(!is.finite(s[j]))break;selected<-c(selected,cand[j]);if(min_distance>0)eligible<-eligible&abs(cand-cand[j])>=min_distance else eligible[j]<-FALSE}
  scores<-data.frame(candidate=cand,score=score,selected=cand%in%selected);names(scores)[1]<-dimension
  structure(list(scores=scores,selected=selected,criterion=criterion,dimension=dimension,predictions=P,complete=length(selected)==n_points,state=state),class="nlr_dynamic_design")
}

#' Optimize a bounded dynamic control schedule
#'
#' Uses the Julia/SciML model saved by an executed Neural ODE or UDE and optimizes
#' a piecewise-constant control covariate. Agronomic use cases include irrigation
#' and fertigation schedules. The objective balances a terminal target against
#' total input cost. Only the simulated horizon contributes to exposure.
#' Inactive knots and fixed controls are not optimized; the initial objective is retained.
#' @param object Executed `nlr_neural_ode` or `nlr_ude` with a saved Julia model.
#' @param control_covariate Covariate to manipulate, for example `irrigation_mm_d`.
#' @param control_times Times at which control values may change.
#' @param lower Lower scalar or vector bound for the control schedule.
#' @param upper Upper scalar or vector bound for the control schedule.
#' @param target_state State to maximize at the terminal time.
#' @param input_penalty Penalty per unit control input.
#' @param initial Initial control schedule.
#' @param maxiters Optimization iterations.
#' @param julia Julia executable.
#' @param output_dir Parent directory for a unique execution subdirectory.
#' @param dry_run Return specification only.
#' @return An `nlr_dynamic_control` object or dry-run specification.
#' @references
#' Betts, J. T. (2010). Practical Methods for Optimal Control and Estimation
#' Using Nonlinear Programming (2nd ed.). SIAM.
#'
#' Ramsay, J. O., Hooker, G., Campbell, D. and Cao, J. (2007). Parameter
#' estimation for differential equations: A generalized smoothing approach.
#' Journal of the Royal Statistical Society, Series B, 69, 741-796.
#' @examples
#' # Example 1: crop-growth dry run; no model is trained or validated.
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_crop_growth"),
#'             plot_id == unique(nl_data("sciml_crop_growth")$plot_id)[1])
#' u <- nl_ude(d, "day", "biomass_g_m2",
#'             c("temperature_C", "PAR_MJ_m2_d", "soil_water_rel", "nitrogen_rel"),
#'             template = "crop_growth_rue",
#'             known_parameters = c(RUE = 2.8, Topt = 26, Twidth = 10, respiration = 0.01),
#'             dry_run = TRUE)
#' nl_control(u, "soil_water_rel", seq(0, 98, 14), 0.4, 1, "biomass_g_m2",
#'            dry_run = TRUE)$mode
#'
#' # Example 2: fruit-growth dry run with a shorter control horizon.
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fruit_growth"),
#'             fruit_id == unique(nl_data("sciml_fruit_growth")$fruit_id)[1])
#' u <- nl_ude(d, "day_after_set", "fruit_mass_g",
#'             c("temperature_C", "soil_water_rel"), template = "fruit_growth",
#'             known_parameters = c(r = 0.2, K = 200), dry_run = TRUE)
#' nl_control(u, "soil_water_rel", seq(0, 30, 5), 0.45, 0.95, "fruit_mass_g",
#'            dry_run = TRUE)$mode
#'
#' # Example 3: nitrogen-uptake dry run with two state variables.
#' library(nlrFlow)
#' d <- subset(nl_data("sciml_fertility_dynamic"),
#'             plot_id == unique(nl_data("sciml_fertility_dynamic")$plot_id)[1])
#' u <- nl_ude(d, "day", c("plant_N_g_m2", "soil_mineral_N_mg_kg"),
#'             c("temperature_C", "soil_water_rel"), template = "nitrogen_uptake",
#'             known_parameters = c(vmax = 0.08, Km = 20), dry_run = TRUE)
#' nl_control(u, "soil_water_rel", seq(0, 84, 14), 0.4, 0.95, "plant_N_g_m2",
#'            dry_run = TRUE)$mode
#' @export
nl_control <- function(object,control_covariate,control_times,lower,upper,target_state,input_penalty=.01,initial=NULL,maxiters=300,julia=NULL,output_dir=NULL,dry_run=FALSE) {
  if(!inherits(object,c("nlr_neural_ode","nlr_ude","nlr_sciml_spec")))stop("object must be a Neural ODE/UDE fit or dry-run specification.",call.=FALSE)
  if(!is.numeric(control_times))stop("control_times must be numeric.",call.=FALSE)
  times<-as.numeric(control_times);if(length(times)<1L||any(!is.finite(times))||is.unsorted(times,strictly=TRUE))stop("control_times must be finite and strictly increasing.",call.=FALSE)
  n<-length(times)
  if(!is.numeric(lower)||!is.numeric(upper)||!length(lower)%in%c(1L,n)||!length(upper)%in%c(1L,n))stop("Bounds must be scalar or match control_times.",call.=FALSE)
  if(!is.numeric(maxiters)||length(maxiters)!=1L||!is.finite(maxiters)||maxiters<1||maxiters!=floor(maxiters)||maxiters>.Machine$integer.max)stop("maxiters must be a positive integer.",call.=FALSE)
  lo<-rep(lower,length.out=n);up<-rep(upper,length.out=n);ini<-as.numeric(initial %||% (lo/2+up/2))
  if(any(!is.finite(lo))||any(!is.finite(up))||any(lo>up))stop("lower and upper must be finite with lower <= upper.",call.=FALSE)
  if(length(ini)!=n||any(!is.finite(ini))||any(ini<lo)||any(ini>up))stop("initial must be finite and lie within the control bounds.",call.=FALSE)
  if(!is.numeric(input_penalty)||length(input_penalty)!=1L||!is.finite(input_penalty)||input_penalty<0)stop("input_penalty must be a finite nonnegative scalar.",call.=FALSE)
  if(inherits(object,"nlr_sciml_spec")&&!object$mode%in%c("neural_ode","ude"))stop("Control requires a Neural ODE or UDE specification.",call.=FALSE)
  src_cfg<-object$config %||% object$spec$config
  src_dat<-object$data %||% object$spec$data
  time_name<-src_cfg$time %||% object$time
  if(length(control_covariate)!=1L||!control_covariate%in%src_cfg$covariates||length(target_state)!=1L||!target_state%in%src_cfg$states)stop("Unknown control covariate or target state.",call.=FALSE)
  if(is.null(src_dat)||is.null(time_name)||!time_name%in%names(src_dat))stop("Source time grid unavailable.",call.=FALSE)
  source_times<-sort(as.numeric(src_dat[[time_name]]))
  if(length(source_times)<2L||any(!is.finite(source_times))||anyDuplicated(source_times))stop("Invalid source time grid.",call.=FALSE)
  {
    horizon<-range(source_times)
    if(times[1]>horizon[1])stop("control_times must begin at or before the fitted model horizon so input cost is integrated over the full controlled interval.",call.=FALSE)
    if(tail(times,1)>horizon[2])stop("control_times cannot extend beyond the fitted model horizon.",call.=FALSE)
  }
  if(!dry_run&&!inherits(object,"nlr_sciml_spec")) {
    if(is.null(object$manifest)||is.null(object$model_file)||!identical(normalizePath(object$model_file,mustWork=FALSE),normalizePath(file.path(object$spec$output_dir,"model.jls"),mustWork=FALSE))||!file.exists(object$model_file)||!identical(.nl_bridge_hash(object$model_file),object$manifest$files[["model.jls"]])) stop("Control requires a verified source model artifact.",call.=FALSE)
  }
  cfg<-list(source_dir=object$spec$output_dir %||% object$output_dir,source_model_sha256=object$manifest$files[["model.jls"]] %||% NULL,source_environment_sha256=object$manifest$environment_manifest_sha256 %||% NULL,source_julia_version=object$manifest$julia_version %||% NULL,source_project_sha256=object$manifest$environment_project_sha256 %||% NULL,source_preferences_sha256=object$manifest$environment_preferences_sha256 %||% NULL,source_runner_sha256=object$manifest$runner_sha256 %||% NULL,source_config=src_cfg,
            control_covariate=control_covariate,control_times=times,source_times=source_times,lower=lo,upper=up,initial=as.numeric(ini),
            target_state=target_state,input_penalty=input_penalty,maxiters=as.integer(maxiters))
  spec<-.nl_sciml_spec("control",cfg,NULL,julia,output_dir,dry_run||inherits(object,"nlr_sciml_spec"));if(spec$dry_run)return(spec)
  res<-.nl_sciml_execute(spec);structure(c(list(method="dynamic_control",source=object,spec=spec),res),class="nlr_dynamic_control")
}
