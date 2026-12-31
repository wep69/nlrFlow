# 04B: separable bounds and local analytic parameter derivatives.
# Bounds describe the scientific branch, not automatically imposed on nls.
.nl_model_bounds <- function(model) {
  nm <- .nl_registry()[[model]]$parameters
  if(is.null(nm)) stop("Unknown model.",call.=FALSE)
  lo <- stats::setNames(rep(-Inf,length(nm)),nm); hi <- lo; hi[] <- Inf
  pos <- switch(model,logistic=c("Asym","scal"),gompertz=c("Asym","k"),
    richards=c("Asym","scal","nu"),chapman_richards=c("Asym","k","m"),
    mitscherlich=c("Asym","delta","k"),michaelis_menten=c("Vmax","Km"),hill=c("EC50","h"),
    monomolecular="k",power="a",linear_plateau="slope",quadratic_plateau="b1",
    rectangular_hyperbola=c("Amax","alpha"),nonrectangular_hyperbola=c("Amax","alpha"),
    gaussian_peak=c("amplitude","sigma"),weibull_growth=c("Asym","scal","shape"),
    von_bertalanffy=c("Asym","b","k"),emax="EC50",exponential_decay=c("amplitude","k"),
    langmuir=c("qmax","K"),freundlich=c("Kf","n"),van_genuchten="alpha",
    log_logistic4="EC50",substrate_inhibition=c("Vmax","Km","Ki"),brain_cousens="EC50",
    beta_yin="w_max",unified_richards=c("Asym","W0","kU","d"),unified_gompertz=c("Asym","W0","kU"))
  lo[pos] <- 0
  closed_lo <- intersect(nm,switch(model,linear_plateau="breakpoint",rectangular_hyperbola="Rd",
    nonrectangular_hyperbola=c("Rd","theta"),van_genuchten="theta_r",brain_cousens="f",character()))
  lo[closed_lo] <- 0
  if(model=="nonrectangular_hyperbola") hi["theta"] <- 1
  if(model=="van_genuchten") {lo["n"] <- 1; hi["theta_s"] <- 1}
  if(model=="brain_cousens") lo["slope"] <- 1
  if(model=="quadratic_plateau") hi["b2"] <- 0
  coupled <- switch(model,hill="top>bottom",log_logistic4="top>bottom; slope!=0",
    brain_cousens="top>bottom",monomolecular="Asym>y0",van_genuchten="theta_s>theta_r",
    von_bertalanffy="x>=log(b)/k",emax="Emax!=0",beta_yin="ldtb>ldtm",
    unified_richards="Asym>W0; d!=1",unified_gompertz="Asym>W0","")
  data.frame(parameter=nm,lower=unname(lo),upper=unname(hi),lower_closed=nm %in% closed_lo,
    upper_closed=nm %in% c(if(model=="nonrectangular_hyperbola") "theta",if(model=="van_genuchten") "theta_s"),
    coupled_constraint=rep(coupled,length(nm)),stringsAsFactors=FALSE)
}

# Open-interior bijections for finite one- and two-sided bounds; never snap.
# Coupled restrictions are checked separately. Boundary values have no finite inverse.
.nl_open_transform <- function(value,lower,upper,inverse=FALSE) {
  .nl_finite_vector(value,"transformation input",named=TRUE)
  if(!is.logical(inverse)||length(inverse)!=1L||is.na(inverse)) stop("inverse must be logical.",call.=FALSE)
  if(!is.numeric(lower)||!is.numeric(upper)||!identical(names(value),names(lower))||
    !identical(names(value),names(upper))||anyNA(c(lower,upper))||any(lower>=upper))
    stop("Invalid transformation bounds.",call.=FALSE)
  ans <- value
  for(i in seq_along(value)) {
    v <- value[i]; l <- lower[i]; u <- upper[i]
    if(!inverse && (v<=l || v>=u)) stop("Open-bound transform requires interior parameters.",call.=FALSE)
    ans[i] <- if(is.finite(l)&&is.finite(u)) {
      if(inverse) l+(u-l)*stats::plogis(v) else log(v-l)-log(u-v)
    } else if(is.finite(l)) {if(inverse) l+exp(v) else log(v-l)
    } else if(is.finite(u)) {if(inverse) u-exp(v) else log(u-v)
    } else v
  }
  if(any(!is.finite(ans)) || (inverse && any(ans<=lower | ans>=upper)))
    stop("Transformation overflow or rounding to a boundary.",call.=FALSE)
  ans
}

.nl_boundary_report <- function(model,par,scale,relative_tol=1e-6) {
  .nl_check_model_parameters(model,par)
  b <- .nl_model_bounds(model); p <- par[b$parameter]
  if(!is.numeric(scale)||!identical(names(scale),names(p))||any(!is.finite(scale)|scale<=0)||
    !is.numeric(relative_tol)||length(relative_tol)!=1L||!is.finite(relative_tol)||relative_tol<0)
    stop("Supply positive named parameter scales and nonnegative tolerance.",call.=FALSE)
  b$lower_margin <- unname(p-b$lower); b$upper_margin <- unname(b$upper-p)
  b$near_boundary <- pmin(b$lower_margin,b$upper_margin)/unname(scale)<=relative_tol
  b
}

.nl_analytic_models <- function() c("logistic","gompertz","richards","michaelis_menten","hill",
  "gaussian_peak","emax","langmuir","log_logistic4","exponential_decay")

.nl_registered_jacobian <- function(model,x,par,rel_step=1e-6) {
  .nl_check_model_parameters(model,par,x)
  if(anyNA(x)||any(!is.finite(x))) stop("Finite predictors required for Jacobian.",call.=FALSE)
  if(!is.numeric(rel_step)||length(rel_step)!=1L||!is.finite(rel_step)||rel_step<=0||rel_step>=1)
    stop("rel_step must be in (0,1).",call.=FALSE)
  nm <- .nl_registry()[[model]]$parameters; par <- par[nm]
  q <- as.list(par)
  if(model=="linear_plateau" && any(x==q$breakpoint)) stop("Nondifferentiable linear plateau breakpoint.",call.=FALSE)
  if(model=="nonrectangular_hyperbola" && q$theta==1 && any(q$alpha*x==q$Amax))
    stop("Nondifferentiable hyperbola corner.",call.=FALSE)
  if(model %in% .nl_analytic_models()) {
    J <- with(q,switch(model,
      logistic={z<-(x-xmid)/scal; L<-stats::plogis(z); D<-L*stats::plogis(-z); cbind(Asym=L,xmid=-Asym*D/scal,scal=-Asym*D*z/scal)},
      gompertz={z<- -k*(x-xmid); t<-exp(z); G<-exp(-t); T<-exp(z-t); T[is.infinite(t)]<-0; cbind(Asym=G,k=Asym*T*(x-xmid),xmid=-Asym*T*k)},
      richards={z<-(xmid-x)/scal; S<-pmax(z,0)+log1p(exp(-abs(z))); G<-exp(-S/nu); L<-stats::plogis(z); cbind(Asym=G,xmid=-Asym*G*L/(nu*scal),scal=Asym*G*L*z/(nu*scal),nu=Asym*G*S/nu^2)},
      michaelis_menten={z<-log(x)-log(Km); L<-stats::plogis(z); D<-L*stats::plogis(-z); cbind(Vmax=L,Km=-Vmax*D/Km)},
      hill={z<-log(x)-log(EC50); L<-stats::plogis(h*z); D<-L*stats::plogis(-h*z); H<-D*z; H[x==0]<-0; cbind(bottom=1-L,top=L,EC50=-(top-bottom)*D*h/EC50,h=(top-bottom)*H)},
      gaussian_peak={z<-(x-mu)/sigma; G<-exp(-z^2/2); cbind(baseline=rep(1,length(x)),amplitude=G,mu=amplitude*G*z/sigma,sigma=amplitude*G*z^2/sigma)},
      emax={z<-log(x)-log(EC50); L<-stats::plogis(z); D<-L*stats::plogis(-z); cbind(E0=rep(1,length(x)),Emax=L,EC50=-Emax*D/EC50)},
      langmuir={z<-log(K)+log(x); L<-stats::plogis(z); D<-L*stats::plogis(-z); cbind(qmax=L,K=qmax*D/K)},
      log_logistic4={z<-log(x)-log(EC50); L<-stats::plogis(-slope*z); D<-L*stats::plogis(slope*z); H<-D*z; H[x==0]<-0; cbind(bottom=1-L,top=L,EC50=(top-bottom)*D*slope/EC50,slope=-(top-bottom)*H)},
      exponential_decay={G<-exp(-k*x); cbind(plateau=rep(1,length(x)),amplitude=G,k=-amplitude*x*G)}))
  } else {
    f <- .nl_model_formula(model,"y","x")
    eval_at <- function(p) {.nl_check_model_parameters(model,p,x); .nl_rhs_eval(f,data.frame(x=x),p)}
    J <- matrix(NA_real_,length(x),length(par),dimnames=list(NULL,nm))
    for(j in seq_along(par)) {
      # Reject invalid perturbations instead of silently differentiating across a boundary.
      h <- rel_step*max(abs(par[j]),1); bp<-bm<-par; bp[j]<-bp[j]+h; bm[j]<-bm[j]-h
      J[,j] <- (eval_at(bp)-eval_at(bm))/(bp[j]-bm[j])
    }
  }
  if(any(!is.finite(J))) stop("Nonfinite registered-model Jacobian.",call.=FALSE)
  J[,nm,drop=FALSE]
}
