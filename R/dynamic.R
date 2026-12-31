#' Solve a deterministic ODE model
#'
#' Routes initial-value ODE systems to `deSolve::ode`, enabling agronomic,
#' soil-process, physiological, and environmental dynamic models that do not
#' have a convenient closed-form nonlinear regression equation. Incomplete, nonfinite or misaligned output trajectories are rejected. A backend record reports execution evidence, not numerical accuracy.
#' @param state Named initial state vector.
#' @param times At least two finite, strictly monotone numeric output times.
#' @param func ODE derivative function accepted by `deSolve::ode`.
#' @param parms Named parameter vector/list.
#' @param method ODE solver method.
#' @param ... Additional arguments to `deSolve::ode`.
#' @param audit Optional named list: `refine` (logical), `factor` (tolerance
#'   reduction greater than one), `nonnegative` (state names), `invariants`
#'   (numeric matrix with one named column per state and named rows), `atol`
#'   and `rtol` (scalar comparison tolerances). Defaults within the list are
#'   FALSE, 100, character(), NULL, 1e-5 and 1e-4, respectively. Refinement
#'   is restricted to LSODA with a deterministic, side-effect-free R callback,
#'   no events or roots, and explicitly named backend arguments. Audits are
#'   sampled-grid checks, not error bounds or proof of physical validity.
#' @return An `nlr_ode` object. Its `$solution` element is the numeric matrix
#'   returned by `deSolve::ode` (first column `time`, one column per state),
#'   together with `$times`, `$states`, `$parms`, `$method`, `$engine`, and
#'   `$diagnostics`, and optional `$audit`. The primary solution is not replaced
#'   or clipped when an audit fails. `print()` shows the solution, `summary()` lists the model
#'   specification, and `[` and `as.data.frame()` are forwarded to the solution
#'   matrix, so `sol[, "B"]` and `as.data.frame(sol)` keep working.
#' @references
#' Soetaert, K., Petzoldt, T. and Setzer, R. W. (2010). Solving differential
#' equations in R: package deSolve. *Journal of Statistical Software*,
#' 33(9), 1--25. \doi{10.18637/jss.v033.i09}
#'
#' Petzoldt, T. (2003). R as a simulation platform in ecological modelling.
#' *R News*, 3(3), 8--16.
#' @examples
#' # Example 1: crop biomass with density-dependent logistic growth (requires deSolve)
#' library(nlrFlow)
#' f <- function(t, state, parms) list(c(parms["r"] * state[1] * (1 - state[1] / parms["K"])))
#' if (requireNamespace("deSolve", quietly = TRUE)) {
#'   nl_ode_solve(c(B = 1), 0:30, f, c(r = 0.08, K = 20))
#' }
#' # Example 2: soil nutrient pool with refinement/nonnegativity audit (requires deSolve)
#' library(nlrFlow)
#' g <- function(t, state, parms) list(c(-parms["k"] * state[1]))
#' if (requireNamespace("deSolve", quietly = TRUE)) {
#'   nl_ode_solve(c(N = 100), 0:60, g, c(k = 0.03),
#'                audit = list(refine = TRUE, nonnegative = "N"))
#' }
#' # Example 3: physiological recovery after stress (requires deSolve)
#' library(nlrFlow)
#' h <- function(t, state, parms) list(c(parms["k"] * (parms["Amax"] - state[1])))
#' if (requireNamespace("deSolve", quietly = TRUE)) {
#'   nl_ode_solve(c(A = 5), 0:24, h, c(k = 0.2, Amax = 30))
#' }
#' @export
nl_ode_solve <- function(state,times,func,parms,method="lsoda",...,audit=NULL) {
  .nl_ode_inputs_10a(state,times)
  dots <- list(...)
  cfg <- .nl_ode_audit_config_10a(audit,names(state),method,func,dots)
  .nl_require("deSolve","ODE solving")
  identity <- .nl_backend_identity("deSolve",method=method,backend=deSolve::ode)
  run <- .nl_backend_call(deSolve::ode(y=state,times=times,func=func,parms=parms,method=method,...),identity)
  sol <- run$value
  tryCatch(.nl_ode_output_check(sol,times,names(state)),error=function(e) {
    record <- .nl_backend_record(identity,execution="partial",convergence="invalid",
      evidence=conditionMessage(e),warnings=run$warnings,details=list(returned_rows=NROW(sol),requested_rows=length(times)))
    stop(structure(list(message=conditionMessage(e),call=NULL,parent=e,backend_record=record),
      class=c("nlr_backend_error","error","condition")))
  })
  audit_result <- NULL
  if (!is.null(cfg)) {
    audit_result <- .nl_ode_grid_audit_10a(sol,state,cfg)
    if (cfg$refine) {
      fine <- dots
      fine$rtol <- (if(is.null(dots$rtol)) 1e-6 else dots$rtol)/cfg$factor
      fine$atol <- (if(is.null(dots$atol)) 1e-6 else dots$atol)/cfg$factor
      replay <- tryCatch({
        rr <- .nl_backend_call(do.call(deSolve::ode,c(list(y=state,times=times,func=func,parms=parms,method=method),fine)),identity)
        .nl_ode_output_check(rr$value,times,names(state))
        q <- .nl_ode_refinement_10a(sol,rr$value,names(state),cfg)
        q$warnings <- rr$warnings
        q$istate <- attr(rr$value,"istate")
        if (length(rr$warnings) || .nl_ode_negative_status_10a(q$istate)) q$status <- "incomplete"
        q
      },error=function(e) list(status="incomplete",reason=conditionMessage(e)))
      audit_result$refinement <- replay
    }
    statuses <- c(audit_result$checks$status,audit_result$refinement$status)
    audit_result$status <- if (any(statuses=="fail")) "fail" else if (length(run$warnings) ||
      .nl_ode_negative_status_10a(attr(sol,"istate")) || any(statuses=="incomplete") || !length(statuses)) "incomplete" else "pass"
    audit_result$config <- cfg
  }
  structure(list(solution=sol,times=as.numeric(sol[,1L]),states=names(state),
                 parms=parms,method=method,engine="deSolve",
                 diagnostics=summary(sol),audit=audit_result,
                 backend_record=.nl_backend_record(identity,convergence="not_applicable",
                   evidence="Requested output grid and finite state values checked; numerical accuracy not established",
                   warnings=run$warnings,details=list(elapsed_seconds=run$elapsed_seconds,istate=attr(sol,"istate"),audit_status=if(is.null(audit_result)) "not_requested" else audit_result$status))),
            class="nlr_ode")
}

#' Inspection and extraction methods for the nlr_ode result of nl_ode_solve().
#'
#' @name nlr_ode-methods
#' @rdname nlr_ode-methods
#' @param x An nlr_ode object.
#' @param object An nlr_ode object.
#' @param row.names Optional row names for conversion.
#' @param optional Passed to as.data.frame for the stored solution.
#' @param i Row index of the solution matrix.
#' @param j Column index of the solution matrix.
#' @param ... Additional arguments to conversion or matrix extraction; unused in print and summary.
#' @param drop Whether to simplify a subset, as for a matrix.
#' @details The solution contains the requested time grid and state columns, plus auxiliary output when supplied by the solver. Subsetting delegates to the solution matrix; row and column indices refer to that matrix. Summary retains audit and backend evidence, which can be incomplete or not requested. Finite values at requested times do not establish numerical accuracy or conservation throughout the integration.
#' @return Printing invisibly returns the input. Summary returns a list with method, engine, states, parameters, time range, solution, audit and backend record. Conversion returns a data frame; subsetting returns the corresponding matrix subset or simplified value.
#' @export
print.nlr_ode <- function(x,...) {
  cat("<nlr_ode> deSolve method:",x$method,"| states:",paste(x$states,collapse=", "),
      "| times:",length(x$times),"\n",sep=" ")
  print(x$solution)
  invisible(x)
}
#' @rdname nlr_ode-methods
#' @export
summary.nlr_ode <- function(object,...) {
  list(method=object$method,engine=object$engine,states=object$states,parms=object$parms,
       times=range(object$times),n_times=length(object$times),solution=object$solution,audit=object$audit,backend_record=object$backend_record)
}
#' @rdname nlr_ode-methods
#' @export
as.data.frame.nlr_ode <- function(x,row.names=NULL,optional=FALSE,...) {
  as.data.frame(x$solution,row.names=row.names,optional=optional,...)
}
#' @rdname nlr_ode-methods
#' @export
`[.nlr_ode` <- function(x,i,j,...,drop=TRUE) x$solution[i,j,...,drop=drop]

#' Fit or solve advanced dynamic nonlinear mixed models
#'
#' Provides a thin, auditable adapter to `nlmixr2::nlmixr2` for ODE-based
#' nonlinear mixed-effects models. The model function retains native nlmixr2
#' syntax so that differential equations, random effects, covariates, and
#' residual models are not silently simplified by nlrFlow.
#' @param model An nlmixr2 model function/object.
#' @param data Event/observation data accepted by nlmixr2.
#' @param est Estimation method, for example `saem` or `focei`.
#' @param control Optional nlmixr2 control object/list.
#' @param ... Additional arguments to `nlmixr2::nlmixr2`.
#' @return An `nlrfit` wrapping the nlmixr2 fitted object.
#' @references
#' Fidler M et al. (2019) Nonlinear Mixed-Effects Model Development and
#' Simulation Using nlmixr and Related R Open-Source Packages. CPT:
#' Pharmacometrics and Systems Pharmacology 8(9):621-633.
#' doi:10.1002/psp4.12445. Lindstrom MJ, Bates DM (1990) Nonlinear Mixed
#' Effects Models for Repeated Measures Data. Biometrics 46(3):673-687.
#' @examples
#' # Example 1: logistic crop biomass, SAEM estimation (needs nlmixr2)
#' library(nlrFlow)
#' set.seed(720)
#' d <- expand.grid(TIME=0:12, ID=1:16)
#' d <- d[order(d$ID, d$TIME), ]; d$EVID <- 0L; d$AMT <- 0
#' rates <- exp(log(0.25) + rnorm(16, 0, .15))
#' rate <- rates[d$ID]; TIME <- d$TIME
#' d$DV <- 20/(1 + 19*exp(-rate*TIME)) + rnorm(nrow(d), 0, .25)
#' model <- function() {
#'   ini({lr <- log(.25); eta ~ 0.03; add.sd <- 0.3})
#'   model({r <- exp(lr+eta); B(0) <- 1; d/dt(B) <- r*B*(1-B/20);
#'          B ~ add(add.sd)})
#' }
#' \dontrun{
#' nl_dynamic(model, d, est="saem")
#' }
#' # Example 2: exponential soil mineralization, FOCEI estimation
#' # (needs nlmixr2)
#' library(nlrFlow)
#' set.seed(721)
#' d <- expand.grid(TIME=0:12, ID=1:16)
#' d <- d[order(d$ID, d$TIME), ]; d$EVID <- 0L; d$AMT <- 0
#' rates <- exp(log(0.12) + rnorm(16, 0, .15))
#' rate <- rates[d$ID]; TIME <- d$TIME
#' d$DV <- 100*exp(-rate*TIME) + rnorm(nrow(d), 0, .25)
#' model <- function() {
#'   ini({lr <- log(.12); eta ~ 0.03; add.sd <- 0.3})
#'   model({r <- exp(lr+eta); N(0) <- 100; d/dt(N) <- -r*N;
#'          N ~ add(add.sd)})
#' }
#' \dontrun{
#' nl_dynamic(model, d, est="focei")
#' }
#' # Example 3: first-order physiological recovery, SAEM estimation
#' # (needs nlmixr2)
#' library(nlrFlow)
#' set.seed(722)
#' d <- expand.grid(TIME=0:12, ID=1:16)
#' d <- d[order(d$ID, d$TIME), ]; d$EVID <- 0L; d$AMT <- 0
#' rates <- exp(log(0.35) + rnorm(16, 0, .15))
#' rate <- rates[d$ID]; TIME <- d$TIME
#' d$DV <- 30 - 25*exp(-rate*TIME) + rnorm(nrow(d), 0, .25)
#' model <- function() {
#'   ini({lr <- log(.35); eta ~ 0.03; add.sd <- 0.3})
#'   model({r <- exp(lr+eta); A(0) <- 5; d/dt(A) <- r*(30-A);
#'          A ~ add(add.sd)})
#' }
#' \dontrun{
#' nl_dynamic(model, d, est="saem")
#' }
#' @export
nl_dynamic <- function(model,data,est="saem",control=list(),...) {
  .nl_require("nlmixr2","dynamic nonlinear mixed-effects models")
  f <- NULL
  for (pk in c("nlmixr2est", "nlmixr2")) {
    if (requireNamespace(pk, quietly = TRUE) && "nlmixr2" %in% getNamespaceExports(pk)) {
      f <- getExportedValue(pk, "nlmixr2")
      break
    }
  }
  if (is.null(f)) stop("Could not find nlmixr2() in nlmixr2est or nlmixr2. Install nlmixr2est or update the nlmixr2 stack.", call. = FALSE)
  identity <- .nl_backend_identity("nlmixr2",package=pk,method=est,backend=f)
  run <- .nl_backend_call(f(model,data,est=est,control=control,...),identity)
  out <- .nl_wrap(run$value,"nlmixr2",stats::as.formula("response ~ time"),data,start=NULL,metadata=list(est=est,control=control))
  out$fit_status <- list(state="unknown",evidence="No verified dynamic convergence adapter",warnings=run$warnings)
  .nl_stamp_fit(.nl_attach_backend(out,identity,run$warnings,list(elapsed_seconds=run$elapsed_seconds)))
}
