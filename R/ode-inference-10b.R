# Numerical trial failures are distinct from malformed callbacks and inputs.
.nl_ode_trial_error_16c <- function(message) {
  stop(structure(list(message=message,call=NULL),class=c("nlr_ode_trial_error","error","condition")))
}
.nl_ode_maxsteps_16c <- function(x) {
  if (!.nl_ode_positive_10b(x) || x!=floor(x) || x>.Machine$integer.max)
    stop("maxsteps must be a positive integer.",call.=FALSE)
  as.integer(x)
}
# Deterministic, smooth IVPs with fixed initial conditions and named parameters.
.nl_ode_pars_10b <- function(p) {
  if (!is.numeric(p) || !is.null(dim(p)) || !length(p) || any(!is.finite(p)) ||
      is.null(names(p)) || anyNA(names(p)) || any(!nzchar(names(p))) || anyDuplicated(names(p)))
    stop("Parameters must be a finite named numeric vector.",call.=FALSE)
  invisible(TRUE)
}
.nl_ode_positive_10b <- function(x) is.numeric(x) && length(x)==1L && is.finite(x) && x>0
.nl_ode_rhs_10b <- function(func,t,y,p) {
  out <- func(t,y,p)
  if (!is.list(out) || !length(out)) stop("func must return a list with derivatives first.",call.=FALSE)
  v <- out[[1L]]
  if (!is.numeric(v) || !is.null(dim(v)) || length(v)!=length(y))
    stop("Invalid RHS derivative vector.",call.=FALSE)
  if (!is.null(names(v)) && !identical(names(v),names(y))) stop("RHS names must match state order.",call.=FALSE)
  if (any(!is.finite(v))) .nl_ode_trial_error_16c("Nonfinite RHS derivative vector.")
  stats::setNames(as.numeric(v),names(y))
}
.nl_ode_jac_10b <- function(fun,x,rows,step) {
  J <- matrix(0,length(rows),length(x),dimnames=list(rows,names(x)))
  for (j in seq_along(x)) {
    h <- step*max(1,abs(x[j])); a <- b <- x; a[j] <- x[j]+h; b[j] <- x[j]-h
    if (!is.finite(a[j]) || !is.finite(b[j]) || a[j]==b[j]) stop("Invalid finite-difference step.",call.=FALSE)
    J[,j] <- (fun(a)-fun(b))/(a[j]-b[j])
  }
  if (any(!is.finite(J))) .nl_ode_trial_error_16c("Nonfinite numerical Jacobian.")
  J
}
.nl_ode_named_jac_10b <- function(x,r,cols) {
  if (!is.matrix(x) || !is.numeric(x) || !identical(dim(x),c(length(r),length(cols))) ||
      any(!is.finite(x)) || !identical(rownames(x),r) || !identical(colnames(x),cols))
    stop("Jacobian must be a finite matrix with exact state/parameter dimnames.",call.=FALSE)
  x
}
.nl_ode_integrate_10b <- function(y,times,fun,p,rtol,atol,maxsteps=5000L) {
  .nl_require("deSolve","dynamic sensitivity integration")
  sol <- withCallingHandlers(deSolve::ode(y=y,times=times,func=fun,parms=p,method="lsoda",rtol=rtol,atol=atol,maxsteps=maxsteps),
    warning=function(w) .nl_ode_trial_error_16c(paste("ODE integration warning:",conditionMessage(w))))
  tryCatch(.nl_ode_output_check(sol,times,names(y)),error=function(e) .nl_ode_trial_error_16c(conditionMessage(e)))
  if (.nl_ode_negative_status_10a(attr(sol,"istate"))) .nl_ode_trial_error_16c("Negative solver status.")
  sol
}

#' Local parameter sensitivity of a deterministic ODE
#'
#' Integrates the forward sensitivity equations, using user-supplied named RHS Jacobians or central differences of the RHS. Alternatively differences complete trajectories. No automatic differentiation through deSolve is claimed. Smooth deterministic callbacks, fixed initial states, scalar tolerances and LSODA only; no events, roots or parameter-dependent initial values.
#' @param state Named finite initial state vector, independent of parameters.
#' @param times Finite strictly monotone output times, starting at the initial time.
#' @param func Deterministic R function returning a list whose first element is the derivative vector in state order.
#' @param parms Named finite numeric parameter vector on unconstrained coordinates.
#' @param method Forward sensitivity or finite differences of complete solutions.
#' @param jac_state Optional function of t, state, parms returning a matrix with state names on both axes.
#' @param jac_parm Optional function of t, state, parms returning a matrix with state rows and parameter columns.
#' @param step Positive relative central difference step (scaled by max of one and coordinate magnitude).
#' @param rtol Positive scalar LSODA relative tolerance.
#' @param atol Positive scalar LSODA absolute tolerance for states and sensitivities.
#' @return List with trajectory, sensitivity array (time, state, parameter), derivative method, and solver settings. No global identifiability claim.
#' @examples
#' \dontrun{
#' f <- function(t,y,p) list(p[[1]]*y*(1-y/20))
#' nl_ode_sensitivity(c(B=1),0:10,f,c(r=.2))
#' g <- function(t,y,p) list(-exp(p[[1]])*y)
#' nl_ode_sensitivity(c(N=100),0:10,g,c(logk=log(.1)),method="finite_difference")
#' h <- function(t,y,p) list(p[[1]]*(30-y))
#' nl_ode_sensitivity(c(A=5),0:10,h,c(k=.2))
#' }
#' @export
nl_ode_sensitivity <- function(state,times,func,parms,method=c("forward","finite_difference"),
                               jac_state=NULL,jac_parm=NULL,step=1e-4,rtol=1e-9,atol=1e-9) {
  .nl_ode_sensitivity_16c(state,times,func,parms,method,jac_state,jac_parm,step,rtol,atol,5000L)
}
.nl_ode_sensitivity_16c <- function(state,times,func,parms,method=c("forward","finite_difference"),
                                    jac_state=NULL,jac_parm=NULL,step=1e-4,rtol=1e-9,atol=1e-9,maxsteps=5000L) {
  maxsteps <- .nl_ode_maxsteps_16c(maxsteps)
  .nl_ode_inputs_10a(state,times); .nl_ode_pars_10b(parms); method <- match.arg(method)
  if (!is.function(func) || (!is.null(jac_state) && !is.function(jac_state)) ||
      (!is.null(jac_parm) && !is.function(jac_parm))) stop("Invalid callback.",call.=FALSE)
  if (!all(vapply(list(step,rtol,atol),.nl_ode_positive_10b,logical(1)))) stop("Positive scalar step and tolerances required.",call.=FALSE)
  if (method=="finite_difference" && (!is.null(jac_state) || !is.null(jac_parm))) stop("RHS Jacobians are used only by forward sensitivity.",call.=FALSE)
  n <- length(state); q <- length(parms); sn <- names(state); pn <- names(parms)
  S <- array(0,c(length(times),n,q),dimnames=list(NULL,sn,pn))
  rhs <- function(t,y,p) list(.nl_ode_rhs_10b(func,t,y,p))
  solve_one <- function(p) .nl_ode_integrate_10b(state,times,rhs,p,rtol,atol,maxsteps)
  if (method=="forward") {
    labels <- paste0(".nlr_sensitivity_",seq_len(n*q))
    if (any(labels %in% sn)) stop("State names collide with internal sensitivity names.",call.=FALSE)
    aug <- c(state,stats::setNames(rep(0,n*q),labels))
    fn <- function(t,z,p) {
      y <- stats::setNames(as.numeric(z[seq_len(n)]),sn)
      f <- .nl_ode_rhs_10b(func,t,y,p)
      A <- if(is.null(jac_state)) .nl_ode_jac_10b(function(u) .nl_ode_rhs_10b(func,t,u,p),y,sn,step) else .nl_ode_named_jac_10b(jac_state(t,y,p),sn,sn)
      B <- if(is.null(jac_parm)) .nl_ode_jac_10b(function(v) .nl_ode_rhs_10b(func,t,y,v),p,sn,step) else .nl_ode_named_jac_10b(jac_parm(t,y,p),sn,pn)
      dS <- A %*% matrix(z[n+seq_len(n*q)],n,q)+B
      list(c(unname(f),as.vector(dS)))
    }
    z <- .nl_ode_integrate_10b(aug,times,fn,parms,rtol,atol,maxsteps)
    solution <- z[,c("time",sn),drop=FALSE]
    for(j in seq_len(q)) S[,,j] <- z[,labels[(j-1L)*n+seq_len(n)],drop=FALSE]
  } else {
    solution <- solve_one(parms)
    for(j in seq_len(q)) {
      h <- step*max(1,abs(parms[j])); a <- b <- parms; a[j] <- a[j]+h; b[j] <- b[j]-h
      if (!is.finite(a[j]) || !is.finite(b[j]) || a[j]==b[j]) stop("Invalid trajectory difference step.",call.=FALSE)
      S[,,j] <- (solve_one(a)[,sn,drop=FALSE]-solve_one(b)[,sn,drop=FALSE])/(a[j]-b[j])
    }
  }
  if(any(!is.finite(S))) .nl_ode_trial_error_16c("Nonfinite trajectory sensitivities.")
  structure(list(solution=solution,sensitivity=S,parms=parms,state=state,times=times,method=method,
                 rhs_jacobians=if(method=="forward") c(state=if(is.null(jac_state)) "central" else "user",parameter=if(is.null(jac_parm)) "central" else "user") else NULL,
                 solver=list(method="lsoda",rtol=rtol,atol=atol,step=step,maxsteps=maxsteps)),class="nlr_ode_sensitivity")
}

#' Fit a deterministic dynamic model with known observation errors
#'
#' Minimizes the independent Gaussian negative log likelihood for direct state observations with known positive SD. Uses forward sensitivity gradients and BFGS in unconstrained coordinates. Retains optimizer evidence, row-aligned residuals, local information and a trajectory finite-difference comparison. Initial and final evaluations must be valid. Recognized numerical failures during BFGS trial evaluations return Inf for line-search rejection; rejected parameters and reasons are retained. Malformed callback contracts remain errors. No incomplete trajectory or artificial gradient is accepted. Covariance is local, conditional on the initial state and observation SD, not a prediction interval or proof of identifiability.
#' @param state Fixed named initial state vector.
#' @param times Strictly monotone integration grid including every observation time.
#' @param func Deterministic smooth ODE callback as in nl_ode_sensitivity.
#' @param start Named finite starting coordinates, unconstrained; transform inside func if needed.
#' @param observations Data frame with time, state, value and sd columns; independent finite direct measurements; repeated times allowed.
#' @param jac_state Optional named state Jacobian callback.
#' @param jac_parm Optional named parameter Jacobian callback.
#' @param step Positive relative finite difference step.
#' @param rtol Positive scalar LSODA relative tolerance.
#' @param atol Positive scalar LSODA absolute tolerance.
#' @param control List passed to stats::optim (BFGS), except maxsteps (positive integer, default 5000), which controls LSODA for all integrations in the fit.
#' @param gradient_tol Positive absolute tolerance for the final scaled objective gradient.
#' @return List with optimizer, coefficients, sensitivity, row results, objective, gradient check, solver diagnostics (including rejected trials), singular values and conditional local covariance when eligible; otherwise NULL covariance. No automatic confidence interval.
#' @examples
#' \donttest{
#' t <- 0:10; f <- function(t,y,p) list(exp(p[[1]])*y*(1-y/20))
#' d <- data.frame(time=t,state="B",value=20/(1+19*exp(-.2*t)),sd=.1)
#' nl_ode_fit(c(B=1),t,f,c(logr=log(.1)),d)
#' g <- function(t,y,p) list(-exp(p[[1]])*y)
#' d <- data.frame(time=t,state="N",value=100*exp(-.1*t),sd=1)
#' nl_ode_fit(c(N=100),t,g,c(logk=log(.2)),d)
#' h <- function(t,y,p) list(exp(p[[1]])*(30-y))
#' d <- data.frame(time=t,state="A",value=30-25*exp(-.3*t),sd=.5)
#' nl_ode_fit(c(A=5),t,h,c(logk=log(.2)),d)
#' }
#' @export
nl_ode_fit <- function(state,times,func,start,observations,jac_state=NULL,jac_parm=NULL,
                       step=1e-4,rtol=1e-9,atol=1e-9,control=list(),gradient_tol=1e-3) {
  .nl_ode_inputs_10a(state,times); .nl_ode_pars_10b(start)
  if (!.nl_ode_positive_10b(gradient_tol) || !is.list(control)) stop("Invalid optimizer controls.",call.=FALSE)
  if (!is.null(control$fnscale) && !identical(as.numeric(control$fnscale),1)) stop("fnscale must be one for likelihood minimization.",call.=FALSE)
  if (length(control) && (is.null(names(control)) || anyNA(names(control)) || any(!nzchar(names(control))) || anyDuplicated(names(control))))
    stop("Optimizer controls must have unique nonempty names.",call.=FALSE)
  maxsteps <- .nl_ode_maxsteps_16c(if(is.null(control[["maxsteps"]])) 5000L else control[["maxsteps"]])
  control$maxsteps <- NULL
  d <- observations
  if (!is.data.frame(d) || anyDuplicated(names(d)) || !all(c("time","state","value","sd") %in% names(d)) || !nrow(d) ||
      !is.numeric(d$time) || !is.numeric(d$value) || !is.numeric(d$sd) || any(!is.finite(d$time)) || any(!is.finite(d$value)) || any(!is.finite(d$sd)) || any(d$sd<=0) ||
      !(is.character(d$state) || is.factor(d$state))) stop("Invalid observation table; time, state, value and positive sd required.",call.=FALSE)
  ix <- cbind(match(d$time,times),match(as.character(d$state),names(state)))
  if(anyNA(ix)) stop("Observation time/state must match the integration grid and state names exactly.",call.=FALSE)
  p <- length(start); if(nrow(d)<p) stop("Fewer observations than parameters.",call.=FALSE)
  cache <- NULL
  evaluate <- function(x,strict=FALSE) {
    x <- stats::setNames(as.numeric(x),names(start))
    if(!is.null(cache) && identical(cache$x,x)) return(cache)
    if (any(!is.finite(x))) .nl_ode_trial_error_16c("Nonfinite trial parameters.")
    # Solver failures inside an optimizer step are numerical trial failures, not
    # fit failures: the initial and final evaluations remain strict. LSODA writes
    # its diagnostics straight to stdout, so they are captured instead of flooding
    # the console on every rejected trial.
    a <- tryCatch({
      sol <- NULL
      invisible(utils::capture.output(
        sol <- .nl_ode_sensitivity_16c(state,times,func,x,"forward",jac_state,jac_parm,step,rtol,atol,maxsteps)))
      sol
    },
      error=function(e) {
        if (isTRUE(strict)) stop(e)
        .nl_ode_trial_error_16c(paste("Solver failure:",conditionMessage(e)))
      })
    mu <- a$solution[,names(state),drop=FALSE][ix]
    J <- vapply(seq_len(p),function(j) a$sensitivity[cbind(ix,j)],numeric(nrow(d)))
    J <- matrix(J,nrow(d),p,dimnames=list(NULL,names(start)))
    e <- (mu-d$value)/d$sd; W <- J/d$sd
    value <- sum(e^2)/2+sum(log(d$sd))+length(e)*log(2*pi)/2
    gradient <- as.numeric(crossprod(W,e))
    if(!is.finite(value) || any(!is.finite(gradient)) || any(!is.finite(W))) .nl_ode_trial_error_16c("Nonfinite objective or gradient.")
    cache <<- list(x=x,solution=a,mu=mu,J=J,W=W,value=value,gradient=gradient)
    cache
  }
  # Initial and final evaluations are strict. Only recognized numerical trial
  # failures receive Inf, as allowed by optim BFGS; never return fake gradients.
  initial <- evaluate(start,strict=TRUE)
  rejected <- list()
  registrar <- function(x,e) {
    rejected[[length(rejected)+1L]] <<- list(parms=stats::setNames(as.numeric(x),names(start)),reason=conditionMessage(e))
  }
  objective <- function(x) tryCatch(evaluate(x)$value,nlr_ode_trial_error=function(e) {
    registrar(x,e)
    Inf
  })
  # The gradient must accept the same trial failures as the objective, otherwise
  # a rejected BFGS step aborts the whole fit with an internal solver message.
  gradient_fun <- function(x) tryCatch(evaluate(x)$gradient,nlr_ode_trial_error=function(e) {
    registrar(x,e)
    rep(0,length(start))
  })
  opt <- tryCatch(stats::optim(start,objective,gradient_fun,method="BFGS",control=control),
    error=function(e) {e$rejected_trials <- rejected;stop(e)})
  z <- evaluate(opt$par,strict=TRUE); x <- z$x
  check <- tryCatch({
    fd <- .nl_ode_sensitivity_16c(state,times,func,x,"finite_difference",step=step,rtol=rtol,atol=atol,maxsteps=maxsteps)
    F <- matrix(vapply(seq_len(p),function(j) fd$sensitivity[cbind(ix,j)],numeric(nrow(d))),nrow(d),p)
    ratio <- max(abs(z$J-F)/(1e-5+1e-3*pmax(abs(z$J),abs(F))))
    list(status=if(ratio<=1) "pass" else "fail",max_scaled_difference=ratio,method="whole trajectory central differences")
  },error=function(e) list(status="incomplete",reason=conditionMessage(e)))
  # Assess rank directly in the weighted Jacobian, scaled to unit column norms.
  norms <- sqrt(colSums(z$W^2)); safe <- ifelse(norms>0 & is.finite(norms),norms,1)
  Wscaled <- sweep(z$W,2,safe,"/")
  if(any(!is.finite(Wscaled)) || any(!is.finite(norms))) stop("Nonfinite weighted Jacobian scale.",call.=FALSE)
  s <- svd(Wscaled,nu=0,nv=p); tol <- max(dim(Wscaled))*sqrt(.Machine$double.eps)*max(s$d)
  rank <- sum(s$d>tol); scaled_gradient <- max(abs(z$gradient)*pmax(1,abs(x)))
  eligible <- opt$convergence==0L && scaled_gradient<=gradient_tol && identical(check$status,"pass") && rank==p && all(is.finite(norms)) && all(norms>0)
  covariance <- NULL
  if(eligible) {
    V <- sweep(s$v,1,safe,"/"); C <- tcrossprod(sweep(V,2,s$d,"/"))
    if(all(is.finite(C))) {dimnames(C) <- list(names(x),names(x)); covariance <- C}
  }
  d$predicted <- z$mu; d$residual <- d$value-z$mu
  structure(list(coefficients=x,optimization=opt,objective=z$value,gradient=stats::setNames(z$gradient,names(x)),
    scaled_gradient=scaled_gradient,gradient_check=check,trajectory=z$solution,
    observations=d,jacobian=z$J,solver_diagnostics=list(maxsteps=maxsteps,initial_objective=initial$value,rejected_trials=rejected),
    information=crossprod(z$W),singular_values=s$d,rank=rank,rank_tolerance=tol,
    covariance=covariance,covariance_status=if(is.null(covariance)) "withheld" else "local_known_sd",
    assumptions="Independent Gaussian direct observations; known SD; fixed initial state; local inference only"),class="nlr_ode_fit")
}
