# 10A: deterministic initial-value and sampled-grid verification contracts.
.nl_ode_inputs_10a <- function(state,times) {
  n <- names(state)
  if (!is.numeric(state) || !is.null(dim(state)) || !length(state) || any(!is.finite(state)) ||
      is.null(n) || anyNA(n) || any(!nzchar(n)) || anyDuplicated(n) || "time" %in% n)
    stop("state must be a finite numeric vector with unique nonempty names other than time.",call.=FALSE)
  if (!is.numeric(times) || !is.null(dim(times)) || length(times)<2L || any(!is.finite(times)) ||
      !(all(diff(times)>0) || all(diff(times)<0)))
    stop("times must contain at least two finite, strictly monotone values.",call.=FALSE)
  invisible(TRUE)
}
.nl_ode_negative_status_10a <- function(x) length(x)>0L && is.numeric(x) && is.finite(x[1L]) && x[1L]<0
.nl_ode_audit_config_10a <- function(audit,states,method,func,dots) {
  if (is.null(audit)) return(NULL)
  cfg <- list(refine=FALSE,factor=100,nonnegative=character(),invariants=NULL,atol=1e-5,rtol=1e-4)
  if (!is.list(audit) || (length(audit) && (is.null(names(audit)) || anyNA(names(audit)) ||
      anyDuplicated(names(audit)) || any(!names(audit) %in% names(cfg)))))
    stop("audit must be a named list of supported controls.",call.=FALSE)
  cfg[names(audit)] <- audit
  scalar <- function(x) is.numeric(x) && length(x)==1L && is.finite(x)
  if (!is.logical(cfg$refine) || length(cfg$refine)!=1L || is.na(cfg$refine) ||
      !scalar(cfg$factor) || cfg$factor<=1 || !scalar(cfg$atol) || cfg$atol<=0 ||
      !scalar(cfg$rtol) || cfg$rtol<0)
    stop("Invalid audit refinement factor or comparison tolerances.",call.=FALSE)
  if (!is.character(cfg$nonnegative) || anyNA(cfg$nonnegative) || anyDuplicated(cfg$nonnegative) ||
      any(!cfg$nonnegative %in% states)) stop("Unknown or duplicate nonnegative state.",call.=FALSE)
  a <- cfg$invariants
  if (!is.null(a)) {
    if (!is.matrix(a) || !is.numeric(a) || !nrow(a) || any(!is.finite(a)) ||
        !identical(colnames(a),states) || is.null(rownames(a)) || anyNA(rownames(a)) ||
        any(!nzchar(rownames(a))) || anyDuplicated(rownames(a)) || any(rowSums(abs(a))==0))
      stop("invariants must be a finite matrix with named nonzero rows and columns in state order.",call.=FALSE)
  }
  if (cfg$refine) {
    dn <- names(dots)
    if (!identical(method,"lsoda") || !is.function(func) || (length(dots) &&
        (is.null(dn) || anyNA(dn) || any(!nzchar(dn)) || anyDuplicated(dn) ||
         any(dn %in% c("events","rootfunc","nroot","dllname","initfunc","forcings","initforc","fcontrol","tcrit")))))
      stop("Refinement requires LSODA, an R callback and named arguments without events, roots or compiled forcings.",call.=FALSE)
    for (k in c("rtol","atol")) if (!is.null(dots[[k]])) {
      x <- dots[[k]]
      if (!is.numeric(x) || !length(x)%in%c(1L,length(states)) || any(!is.finite(x)) ||
          any(x<=0) || any(x/cfg$factor<=0)) stop("Refinement requires positive finite solver tolerances.",call.=FALSE)
    }
  }
  cfg
}
.nl_ode_grid_audit_10a <- function(sol,state,cfg) {
  z <- sol[,names(state),drop=FALSE]
  out <- data.frame(check=character(),quantity=character(),max_ratio=numeric(),status=character())
  record <- function(kind,name,ratio) {
    worst <- max(ratio)
    out[nrow(out)+1L,] <<- list(kind,name,worst,if(!is.finite(worst)) "incomplete" else if(worst>1) "fail" else "pass")
  }
  for (nm in cfg$nonnegative)
    record("nonnegative",nm,pmax(0,-z[,nm])/(cfg$atol+cfg$rtol*abs(state[[nm]])))
  a <- cfg$invariants
  if (!is.null(a)) for (i in seq_len(nrow(a))) {
    baseline <- sum(a[i,]*state)
    trajectory <- as.vector(z %*% a[i,])
    record("linear_invariant",rownames(a)[i],abs(trajectory-baseline)/(cfg$atol+cfg$rtol*abs(baseline)))
  }
  list(checks=out,scope="requested_output_grid_only")
}
.nl_ode_refinement_10a <- function(coarse,fine,states,cfg) {
  a <- coarse[,states,drop=FALSE]; b <- fine[,states,drop=FALSE]
  ratio <- abs(a-b)/(cfg$atol+cfg$rtol*pmax(abs(a),abs(b)))
  mx <- apply(ratio,2,max)
  list(status=if(any(!is.finite(mx))) "incomplete" else if(any(mx>1)) "fail" else "pass",
       max_ratio=mx,max_abs_difference=apply(abs(a-b),2,max),factor=cfg$factor,
       interpretation="Agreement at requested times; not a bound on integration error.")
}
