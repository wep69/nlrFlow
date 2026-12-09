# Internal bridge contract: transport integrity is not scientific validation.
.nl_bridge_hash <- function(path) digest::digest(file=path, algo="sha256", serialize=FALSE)

.nl_bridge_required <- function(mode, cfg) {
  switch(mode, neural_ode=c("predictions.csv","training.csv","diagnostics.csv","summary.csv","model.jls","optimizer_status.csv"),
         ude=c("predictions.csv","training.csv","diagnostics.csv","summary.csv","decomposition.csv","model.jls","optimizer_status.csv"),
         pinn=c("predictions.csv","diagnostics.csv","summary.csv","parameters.csv"),
         symbolic=c("candidates.csv","summary.csv"), control=c("control.csv","predictions.csv","summary.csv","optimizer_status.csv"),
         stop("Unsupported executable SciML mode.",call.=FALSE))
}

.nl_bridge_verify <- function(spec, manifest, config_hash, input_hash) {
  if (!identical(manifest$schema, "nlrflow-bridge-1") ||
      !identical(manifest$run_id, spec$run_id) || !identical(manifest$mode,spec$mode) ||
      !identical(manifest$status,"completed") || !identical(manifest$config_sha256,config_hash) ||
      !identical(manifest$input_sha256,input_hash) || !identical(manifest$runner_sha256,.nl_bridge_hash(spec$runner)))
    stop("SciML manifest identity or input integrity mismatch.",call.=FALSE)
  files <- manifest$files
  allowed <- c("predictions.csv","training.csv","decomposition.csv","diagnostics.csv","summary.csv","parameters.csv","candidates.csv","design.csv","control.csv","model.jls","optimizer_status.csv")
  if (!is.list(files) || is.null(names(files)) || anyDuplicated(names(files)) ||
      !all(names(files) %in% allowed) || !all(.nl_bridge_required(spec$mode,spec$config) %in% names(files)))
    stop("SciML manifest missing required outputs or contains unknown files.",call.=FALSE)
  for (nm in names(files)) {
    p <- file.path(spec$output_dir,nm)
    if (!file.exists(p) || isTRUE(file.info(p)$isdir) || file.info(p)$size <= 0 ||
        !identical(.nl_bridge_hash(p),files[[nm]])) stop("SciML output integrity mismatch: ",nm,call.=FALSE)
  }
  invisible(TRUE)
}

.nl_bridge_table <- function(d, columns, numeric=columns, label="output") {
  if (!is.data.frame(d) || !nrow(d) || anyDuplicated(names(d)) || !all(columns %in% names(d)))
    stop("Invalid SciML table: ",label,call.=FALSE)
  if (!all(vapply(d[numeric],function(x) is.numeric(x)&&all(is.finite(x)),logical(1))))
    stop("Nonfinite or nonnumeric SciML output: ",label,call.=FALSE)
  invisible(TRUE)
}

.nl_bridge_validate_outputs <- function(spec, out) {
  cfg <- spec$config; mode <- spec$mode; d <- out$predictions
  if(mode=="symbolic") {
    .nl_bridge_table(out$candidates,c("complexity","loss","equation"),c("complexity","loss"),"candidates")
    if(any(out$candidates$complexity<1 | out$candidates$loss<0) || anyNA(out$candidates$equation) || any(!nzchar(out$candidates$equation))) stop("Invalid symbolic candidates.",call.=FALSE)
    if(!is.null(cfg$training_n)) {
      z <- out$candidates; nv <- nrow(spec$data)-cfg$training_n
      .nl_bridge_table(z,c("candidate_id","n_validation","n_valid","validation_rmse","validation_mae","validation_status"),c("candidate_id","n_validation","n_valid"),"symbolic validation")
      ok <- z$validation_status=="evaluated"
      .nl_bridge_table(out$summary,c("metric","value"),"value","symbolic summary")
      if(sum(out$summary$metric=="n_candidates",na.rm=TRUE)!=1L||!isTRUE(out$summary$value[out$summary$metric=="n_candidates"]==nrow(z))) stop("Symbolic candidate count mismatch.",call.=FALSE)
      if(anyNA(ok)||!all(z$validation_status %in% (if(nv>0) c("evaluated","failed") else "not_requested"))||!identical(as.numeric(z$candidate_id),as.numeric(seq_len(nrow(z))))||any(z$n_validation!=nv|z$n_valid<0|z$n_valid>nv|z$n_valid!=floor(z$n_valid))||any(ok & z$n_valid!=nv)||any(!is.finite(z$validation_rmse[ok])|!is.finite(z$validation_mae[ok])|z$validation_rmse[ok]<0|z$validation_mae[ok]<0)||any(!is.na(z$validation_rmse[!ok])|!is.na(z$validation_mae[!ok]))) stop("Invalid symbolic validation evidence.",call.=FALSE)
    }
  } else if(mode=="pinn" && identical(cfg$problem,"richards_1d")) {
    .nl_bridge_table(d,c("time","depth","observed","predicted"),label="Richards predictions")
    a <- d[order(d$time,d$depth),c("time","depth","observed")]
    b <- spec$data[order(spec$data[[cfg$time]],spec$data[[cfg$depth]]),c(cfg$time,cfg$depth,cfg$response)]
    if(nrow(d)!=nrow(spec$data)||anyDuplicated(d[c("time","depth")])||!isTRUE(all.equal(unname(as.matrix(a)),unname(as.matrix(b)),check.attributes=FALSE))) stop("Richards grid or observed values mismatch.",call.=FALSE)
  } else {
    states <- if(mode=="control") cfg$source_config$states else if(mode=="pinn") cfg$response else cfg$states
    cols <- c("time",paste0(states,"_predicted"),if(mode!="control") paste0(states,"_observed"))
    .nl_bridge_table(d,cols,label="trajectory")
    if(is.unsorted(d$time,strictly=TRUE)) stop("Invalid output time grid.",call.=FALSE)
    if(mode!="control") {
      sorted <- spec$data[order(spec$data[[cfg$time]]),,drop=FALSE]
      if(!isTRUE(all.equal(d$time,sorted[[cfg$time]],check.attributes=FALSE))) stop("SciML time grid mismatch.",call.=FALSE)
      for(st in states) if(!isTRUE(all.equal(d[[paste0(st,"_observed")]],sorted[[st]],check.attributes=FALSE))) stop("SciML observed values mismatch.",call.=FALSE)
    }
  }
  if(mode %in% c("neural_ode","ude")) {
    .nl_bridge_table(out$training,c("iteration","loss"),label="training")
    .nl_bridge_table(out$optimizer_status,c("stage","retcode"),character(),"optimizer status")
    if(!identical(out$optimizer_status$stage,c("adam","refinement")) || anyNA(out$optimizer_status$retcode)) stop("Missing optimizer status.",call.=FALSE)
  }
  if(mode=="ude") {
    if(!is.null(cfg$training_n) && cfg$training_n<nrow(d)) {
      cols <- paste0(cfg$states,"_mechanistic")
      .nl_bridge_table(d,cols,cols,"mechanistic baseline")
      for(st in cfg$states) if(!isTRUE(all.equal(d[[paste0(st,"_mechanistic")]][1],d[[paste0(st,"_observed")]][1]))) stop("Mechanistic baseline initial state mismatch.",call.=FALSE)
    }
    .nl_bridge_table(out$decomposition,c("time","state","observed","fitted","known","neural","total"),c("time","observed","fitted","known","neural","total"),"decomposition")
    if(nrow(out$decomposition)!=nrow(spec$data)*length(cfg$states)||anyDuplicated(out$decomposition[c("time","state")])||!setequal(out$decomposition$state,cfg$states)||!isTRUE(all.equal(out$decomposition$total,out$decomposition$known+out$decomposition$neural))) stop("Invalid UDE decomposition.",call.=FALSE)
  }
  if(mode=="ude") {
    for(st in cfg$states) {
      z <- out$decomposition[out$decomposition$state==st,,drop=FALSE]; z <- z[order(z$time),,drop=FALSE]
      if(!isTRUE(all.equal(z$time,d$time,check.attributes=FALSE))||!isTRUE(all.equal(z$observed,d[[paste0(st,"_observed")]],check.attributes=FALSE))||!isTRUE(all.equal(z$fitted,d[[paste0(st,"_predicted")]],check.attributes=FALSE))) stop("UDE decomposition trajectory mismatch.",call.=FALSE)
    }
  }
  if(mode=="pinn") {
    .nl_bridge_table(out$parameters,c("parameter","value"),"value","parameters")
    required <- switch(cfg$problem,richards_1d=c("theta_r","theta_s","alpha","n","Ks"),logistic_growth=c("r","K"),first_order_nutrient=c("k","K"))
    if(anyDuplicated(out$parameters$parameter)||!setequal(out$parameters$parameter,required)) stop("PINN parameter schema mismatch.",call.=FALSE)
    p <- setNames(out$parameters$value,out$parameters$parameter)
    if(cfg$problem=="richards_1d") {
      if(p["theta_r"]<0||p["theta_s"]>1||p["theta_s"]<=p["theta_r"]||p["alpha"]<=0||p["n"]<=1||p["Ks"]<=0) stop("Inadmissible hydraulic parameters.",call.=FALSE)
    } else if(any(p<=0)) stop("Inadmissible physical parameters.",call.=FALSE)
    if(!isTRUE(all.equal(unname(p[required]),as.numeric(unlist(cfg$parameters[required])),tolerance=1e-10))) stop("Fixed PINN parameters changed.",call.=FALSE)
    .nl_bridge_table(out$diagnostics,c("metric","value"),"value","physics diagnostics")
    dm <- out$diagnostics$metric; dv <- out$diagnostics$value
    need <- c("physics_loss","data_mse","initial_max_abs")
    if(!is.null(cfg$audit_points)) need <- c(need,"audit_reference_rmse","audit_reference_max_abs","audit_grid_n","audit_physics_mse","audit_derivative_step_rmse")
    if(cfg$problem=="richards_1d") {
      need <- c(need,"sample_outside_hydraulic_count")
      if(!is.null(cfg$audit_points)) need <- c(need,"audit_water_balance_max_abs_cm","audit_boundary_net_flux_integral_cm","audit_outside_hydraulic_count")
    }
    if(anyNA(dm)||anyDuplicated(dm)||!all(need%in%dm)||any(dv[dm!="audit_boundary_net_flux_integral_cm"]<0)) stop("Incomplete or invalid PINN diagnostics.",call.=FALSE)
  }
  if(mode=="control") {
    .nl_bridge_table(out$control,c("time","control","duration","integrated_input"),label="control")
    if(nrow(out$control)!=length(cfg$control_times)||!isTRUE(all.equal(out$control$time,as.numeric(cfg$control_times)))||any(out$control$control<cfg$lower-1e-8|out$control$control>cfg$upper+1e-8)||any(out$control$duration<0)) stop("Invalid control schedule.",call.=FALSE)
  }
  .nl_bridge_table(out$summary,c("metric","value"),"value","summary")
  if(mode=="control") .nl_control_accounting(out,cfg)
  invisible(TRUE)
}

.nl_symbolic_portable <- function(eq) {
  if (!is.data.frame(eq) || !nrow(eq) || !all(c("complexity","loss","equation") %in% names(eq))) stop("PySR did not return a usable equation table.",call.=FALSE)
  keep <- c("complexity","loss","equation",intersect("score",names(eq)))
  out <- eq[keep]; out$equation <- as.character(out$equation)
  .nl_bridge_table(out,c("complexity","loss","equation"),c("complexity","loss"),"PySR equations")
  if(anyNA(out$equation)||any(!nzchar(out$equation))||any(out$complexity<1|out$loss<0)) stop("Invalid PySR equations.",call.=FALSE)
  out
}
