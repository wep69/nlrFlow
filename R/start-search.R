# 04C: opt-in initialization search, not an nlrfit backend.
.nl_separable_parameters <- function(model) switch(model,
  logistic="Asym",gompertz="Asym",richards="Asym",chapman_richards="Asym",
  mitscherlich=c("Asym","delta"),michaelis_menten="Vmax",hill=c("bottom","top"),
  monomolecular=c("Asym","y0"),power="a",gaussian_peak=c("baseline","amplitude"),
  weibull_growth="Asym",emax=c("E0","Emax"),exponential_decay=c("plateau","amplitude"),
  langmuir="qmax",freundlich="Kf",log_logistic4=c("bottom","top"),
  substrate_inhibition="Vmax",beta_yin="w_max",character())

.nl_start_candidates <- function(center,scale,strategy,iter,radius,grid_limit) {
  d <- length(center)
  if(strategy=="adaptive" || (strategy!="grid" && iter==1L)) return(matrix(center,1L,dimnames=list(NULL,names(center))))
  if(strategy=="grid") {
    if(grid_limit<2L || d*log(iter)>log(grid_limit-1L)) stop("Grid exceeds grid_limit.",call.=FALSE)
    a <- as.matrix(expand.grid(rep(list(seq(-1,1,length.out=iter)),d),KEEP.OUT.ATTRS=FALSE))
  } else {
    n <- iter-1L
    a <- if(strategy=="random") matrix(stats::runif(n*d,-1,1),n,d) else {
      # Each random stratum is occupied once per coordinate (excluding anchor).
      matrix(unlist(lapply(seq_len(d),function(j) 2*(sample.int(n)-stats::runif(n))/n-1)),n,d)
    }
  }
  a <- sweep(sweep(a,2L,radius*scale,`*`),2L,center,`+`)
  a <- rbind(center,a); colnames(a) <- names(center); rownames(a) <- NULL
  unique(a)
}

# Exact affine basis for the explicitly allowlisted registered RHS expressions.
# Evaluations at zero and unit linear coefficients construct the basis; only
# the final profiled coefficients are admissibility checked. No arbitrary RHS.
.nl_profile_linear <- function(formula,x,y,w,par,linear,ys) {
  z <- par; z[linear] <- 0
  ev <- function(p) .nl_rhs_eval(formula,data.frame(x=x),p)
  off <- ev(z)
  D <- vapply(linear,function(nm) {b <- z; b[nm] <- 1; ev(b)-off},numeric(length(x)))
  if(any(!is.finite(c(off,D)))) stop("Nonfinite affine basis.",call.=FALSE)
  A <- D*sqrt(w); sc <- apply(abs(A),2L,max)
  if(any(!is.finite(sc)|sc<=0)) stop("Zero or nonfinite profile column.",call.=FALSE)
  Q <- qr(sweep(A,2L,sc,`/`),tol=1e-10)
  if(Q$rank!=length(linear)) stop("Rank-deficient linear subproblem.",call.=FALSE)
  par[linear] <- as.numeric(qr.coef(Q,((y-off)/ys)*sqrt(w)))*ys/sc
  par
}

.nl_search_start <- function(data,response,predictor,model,anchor,strategy,control) {
  defaults <- list(iter=if(strategy=="adaptive") 1L else if(strategy=="grid") 3L else 24L,seed=20260817L,
    radius=2,maxit=500L,lower=-Inf,upper=Inf,weights=NULL,grid_limit=4096L)
  if(length(control) && (is.null(names(control))||anyNA(names(control))||anyDuplicated(names(control))||
      any(!names(control)%in%names(defaults)))) stop("Unknown or duplicate search control.",call.=FALSE)
  defaults[names(control)] <- control; ctl <- defaults
  integer_ok <- function(x,min,max) is.numeric(x)&&length(x)==1L&&is.finite(x)&&x==floor(x)&&x>=min&&x<=max
  if(!integer_ok(ctl$iter,1,10000)||!integer_ok(ctl$maxit,1,100000)||
    !integer_ok(ctl$grid_limit,1,10000)||!integer_ok(ctl$seed,0,.Machine$integer.max)||
    !is.numeric(ctl$radius)||length(ctl$radius)!=1L||!is.finite(ctl$radius)||ctl$radius<=0)
    stop("Invalid search budget, radius or seed.",call.=FALSE)
  if(strategy=="adaptive"&&ctl$iter!=1L) stop("Adaptive strategy uses one start.",call.=FALSE)
  if(strategy=="grid"&&ctl$iter<2L) stop("Grid requires at least two levels.",call.=FALSE)
  x <- data[[predictor]]; y <- data[[response]]
  if(!is.numeric(y)||!is.null(dim(y))||any(!is.finite(c(x,y)))) stop("Search requires finite complete numeric data.",call.=FALSE)
  nm <- names(anchor)
  if(length(x)<=length(nm)) stop("Search requires more observations than parameters.",call.=FALSE)
  w <- ctl$weights %||% rep(1,length(x))
  if(!is.numeric(w)||!is.null(dim(w))||length(w)!=length(x)||any(!is.finite(w)|w<=0)||
     (!is.null(names(w))&&!identical(names(w),rownames(data)))) stop("Weights must be positive, finite and row-aligned.",call.=FALSE)
  w <- w/max(w); if(any(w==0)) stop("Weight scaling underflow.",call.=FALSE)
  ys <- max(abs(y),.Machine$double.xmin^.25); xs <- max(abs(x),diff(range(x)),.Machine$double.xmin^.25)
  b <- .nl_model_bounds(model); user <- .nl_prepare_bounds(ctl$lower,ctl$upper,nm)
  lo <- stats::setNames(pmax(b$lower,user$lower),nm); hi <- stats::setNames(pmin(b$upper,user$upper),nm)
  if(any(lo>=hi)) stop("Empty intersection of scientific and user bounds.",call.=FALSE)
  linear <- if(strategy=="varpro") .nl_separable_parameters(model) else character()
  if(strategy=="varpro"&&!length(linear)) stop("Variable projection not supported for this family.",call.=FALSE)
  nonlinear <- setdiff(nm,linear)
  if(any(is.finite(user$lower[linear])|is.finite(user$upper[linear])))
    stop("User bounds on profiled linear coefficients require constrained linear least squares, not supported.",call.=FALSE)
  # Interior adjustment is only for this proposal, never a fitted estimate.
  scale <- abs(anchor); scale[scale==0] <- ys
  scale[intersect(nm,c("xmid","mu","breakpoint"))] <- xs
  original_anchor <- anchor
  for(j in nonlinear) {
    if(anchor[j]<=lo[j] || anchor[j]>=hi[j]) {
      anchor[j] <- if(is.finite(lo[j])&&is.finite(hi[j])) lo[j]/2+hi[j]/2 else
        if(is.finite(lo[j])) lo[j]+max(scale[j]*.01,.Machine$double.eps*max(abs(lo[j]),1)) else
          hi[j]-max(scale[j]*.01,.Machine$double.eps*max(abs(hi[j]),1))
    }
  }
  center <- .nl_open_transform(anchor[nonlinear],lo[nonlinear],hi[nonlinear])
  zscale <- scale[nonlinear]; zscale[is.finite(lo[nonlinear])|is.finite(hi[nonlinear])] <- 1
  if(any(!is.finite(zscale)|zscale<=0)) stop("Invalid search scale.",call.=FALSE)
  form <- .nl_model_formula(model,"y","x")
  penalty <- 1e100
  evaluate <- function(z) {
    tryCatch({
      par <- anchor
      par[nonlinear] <- .nl_open_transform(stats::setNames(z,nonlinear),lo[nonlinear],hi[nonlinear],inverse=TRUE)
      if(length(linear)) par <- .nl_profile_linear(form,x,y,w,par,linear,ys)
      if(any(!is.finite(par)|par<=lo|par>=hi)) stop("Outside open parameter bounds.")
      .nl_check_model_parameters(model,par,x)
      pred <- .nl_rhs_eval(form,data.frame(x=x),par)
      if(length(pred)!=length(y)||any(!is.finite(pred))) stop("Nonfinite prediction.")
      value <- mean(w*((y-pred)/ys)^2)
      if(!is.finite(value)||value>=penalty) stop("Scaled objective outside numerical range.")
      list(value=value,par=par,reason="")
    },error=function(e) list(value=penalty,par=NULL,reason=conditionMessage(e)),
      warning=function(w) list(value=penalty,par=NULL,reason=conditionMessage(w)))
  }
  candidates <- .nl_with_seed(ctl$seed,.nl_start_candidates(center,zscale,strategy,ctl$iter,ctl$radius,ctl$grid_limit))
  attempts <- vector("list",nrow(candidates)); best <- NULL; selected <- NA_integer_; selected_stage <- ""
  for(i in seq_len(nrow(candidates))) {
    z <- candidates[i,]; initial <- evaluate(z); invalid <- 0L; last_reason <- ""; warns <- character()
    objective <- function(t) {
      e <- evaluate(z+t*zscale)
      if(is.null(e$par)) {invalid <<- invalid+1L; last_reason <<- e$reason}
      e$value
    }
    opt <- tryCatch(withCallingHandlers(stats::optim(rep(0,length(z)),objective,
      method=if(length(z)==1L) "BFGS" else "Nelder-Mead",control=list(maxit=ctl$maxit,reltol=1e-10)),
      warning=function(w) {warns <<- c(warns,conditionMessage(w)); invokeRestart("muffleWarning")}),error=function(e)e)
    failed <- inherits(opt,"error")
    final <- if(failed) list(value=penalty,par=NULL,reason=conditionMessage(opt)) else evaluate(z+opt$par*zscale)
    code <- if(failed) NA_integer_ else opt$convergence
    # Retain both stages; never report a penalty solution as admissible.
    attempts[[i]] <- list(index=i,transformed_start=z,initial=initial,final=final,
      convergence_code=code,optimizer_message=if(failed) conditionMessage(opt) else opt$message,
      warnings=warns,invalid_evaluations=invalid,last_invalid_reason=last_reason,
      counts=if(failed) NULL else opt$counts)
    for(stage in c("initial","final")) {
      e <- attempts[[i]][[stage]]
      if(!is.null(e$par)&&(is.null(best)||e$value<best$value)) {best<-e;selected<-i;selected_stage<-stage}
    }
  }
  if(is.null(best)) stop(structure(list(message="No admissible starting proposal; inspect bounds, data and model family.",
    call=NULL,attempts=attempts,model=model,strategy=strategy),class=c("nlr_start_search_error","error","condition")))
  status <- if(selected_stage=="final"&&isTRUE(attempts[[selected]]$convergence_code==0L)) "optimizer_reported_success" else "feasible_proposal_only"
  list(schema_version=1L,start=as.list(best$par),strategy=strategy,status=status,
    scaled_objective=best$value,objective_definition="mean((weights/max(weights))*((y-fitted)/response_scale)^2)",
    response_scale=ys,weight_scale=max(ctl$weights %||% 1),selected_attempt=selected,
    selected_stage=selected_stage,attempts=attempts,linear_parameters=linear,
    bounds=list(lower=lo,upper=hi),heuristic_anchor=original_anchor,interior_anchor=anchor,
    transformed_scale=zscale,control=ctl,response=response,predictor=predictor,
    data_sha256=digest::digest(data,algo="sha256",serialize=TRUE),model=model,
    seed=ctl$seed,RNG_kind=RNGkind(),R_version=as.character(getRversion()),scientific_validation="not_established")
}
