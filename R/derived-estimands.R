# 04D: explicit, support-restricted estimands for registered curves.
.nl_derived_keys <- function(quantities) {
  unlist(lapply(quantities,function(q) switch(q,
    AGR=character(),RGR=character(),AGRmax=c("AGRmax","t_AGRmax"),
    peak=c("peak_x","peak_y"),growth_exact=c("inflection_exact","AGRmax_exact","x_AGRmax_exact"),
    plateau=c("plateau_x","plateau_y"),agronomic=c("AONR","AONR_y"),
    economic=c("EONR","EONR_y","EONR_margin"),q)),use.names=FALSE)
}
.nl_derived_control <- function(control,quantities) {
  if(!is.list(control) || (length(control) && (is.null(names(control)) || anyNA(names(control)) || any(!nzchar(names(control))) || anyDuplicated(names(control)))))
    stop("derive_control must be a uniquely named list.",call.=FALSE)
  allowed <- c("target","product_price","input_cost")
  if(length(setdiff(names(control),allowed))) stop("Unknown derive_control field.",call.=FALSE)
  scalar <- function(x) is.numeric(x) && length(x)==1L && is.finite(x)
  if("critical" %in% quantities && !scalar(control$target)) stop("critical requires a finite derive_control$target.",call.=FALSE)
  if("economic" %in% quantities && (!scalar(control$product_price) || control$product_price<=0 || !scalar(control$input_cost) || control$input_cost<0))
    stop("economic requires positive product_price and nonnegative input_cost.",call.=FALSE)
  control
}
.nl_growth_models <- function() c("logistic","gompertz","richards","chapman_richards","weibull_growth","von_bertalanffy")
.nl_economic_models <- function() c("linear_plateau","quadratic_plateau","mitscherlich","monomolecular","michaelis_menten","emax","langmuir","rectangular_hyperbola")
.nl_ed_models <- function() c("hill","log_logistic4","emax","brain_cousens")
.nl_plateau_onset <- function(model,p) switch(model,linear_plateau=unname(p["breakpoint"]),quadratic_plateau=unname(-p["b1"]/(2*p["b2"])),nonrectangular_hyperbola=if(p[["theta"]]==1) p[["Amax"]]/p[["alpha"]] else NA_real_,NA_real_)
.nl_brain_peak <- function(p,lo,hi) {
  if(p[["f"]]==0) return(0)
  # Derivative numerator changes sign once. Use log sums rather than powers.
  s <- p[["slope"]]; f <- p[["f"]]; d <- p[["top"]]-p[["bottom"]]; e <- p[["EC50"]]
  g <- function(x) {
    if(x==0) return(1)
    lx <- log(x); a <- log(s)+log(d)+(s-1)*lx-s*log(e)
    b <- log(s-1)+log(f)+s*(lx-log(e)); m <- max(a,b)
    if(!is.finite(m)) return(if(m>0) -1 else 1)
    # Bounded monotone sign function avoids overflow in root search.
    tanh((log(f)-m-log(exp(a-m)+exp(b-m)))/2)
  }
  if(g(lo)<0 || g(hi)>0) return(NA_real_)
  if(g(lo)==0) return(lo)
  if(g(hi)==0) return(hi)
  .nl_derived_root(g,lo,hi)
}
.nl_derived_root <- function(fun,lo,hi) {
  # Solve on unit interval, independent of predictor units.
  r <- stats::uniroot(function(t) fun(lo+(hi-lo)*t),c(0,1),tol=1e-12,maxiter=200L,check.conv=TRUE)
  lo+(hi-lo)*r$root
}
.nl_critical_roots <- function(model,p,ev,lo,hi,target) {
  bp <- .nl_plateau_onset(model,p)
  # Finite-x asymptotes must not become roots through floating-point saturation.
  unattainable <- with(as.list(p),switch(model,
    logistic=c(0,Asym),gompertz=c(0,Asym),richards=c(0,Asym),
    chapman_richards=Asym,mitscherlich=Asym,michaelis_menten=Vmax,
    hill=top,monomolecular=Asym,rectangular_hyperbola=Amax-Rd,
    nonrectangular_hyperbola=if(theta<1) Amax-Rd else numeric(),
    gaussian_peak=baseline,weibull_growth=Asym,von_bertalanffy=Asym,
    emax=E0+Emax,exponential_decay=plateau,langmuir=qmax,van_genuchten=theta_r,
    log_logistic4=if(slope>0) bottom else top,brain_cousens=bottom,numeric()))
  if(target %in% unattainable) return(list(roots=numeric(),intervals=matrix(numeric(),ncol=2L,dimnames=list(NULL,c("lower","upper"))),status="unattainable_finite"))
  cut <- switch(model,gaussian_peak=p[["mu"]],substrate_inhibition=sqrt(p[["Km"]])*sqrt(p[["Ki"]]),
                brain_cousens=.nl_brain_peak(p,lo,hi),van_genuchten=0,bp)
  knots <- sort(unique(c(lo,cut[is.finite(cut)&cut>lo&cut<hi],hi)))
  y <- ev(knots); if(any(!is.finite(y))) stop("Nonfinite critical-level endpoints.",call.=FALSE)
  roots <- numeric(); intervals <- matrix(numeric(),ncol=2L,dimnames=list(NULL,c("lower","upper")))
  for(i in seq_len(length(knots)-1L)) {
    a <- knots[i]; b <- knots[i+1L]; ya <- y[i]; yb <- y[i+1L]
    flat <- (is.finite(bp) && a>=bp) || (model=="power" && p[["b"]]==0)
    if(flat) {
      if(ya==target) intervals <- rbind(intervals,c(a,b))
      next
    }
    # Equal floating-point endpoints of a mathematically nonconstant branch
    # do not prove a root or a continuum of roots.
    if(ya==yb) {
      if(ya==target) return(list(roots=numeric(),intervals=intervals,status="unresolved_numeric"))
      next
    }
    if(ya==target) roots <- c(roots,a)
    if(yb==target) roots <- c(roots,b)
    if((ya<target && yb>target)||(ya>target && yb<target)) {
      sc <- max(abs(c(ya,yb,target)),.Machine$double.xmin)
      r <- .nl_derived_root(function(x) ev(x)/sc-target/sc,a,b)
      if(abs(ev(r)/sc-target/sc)>1e-8) return(list(roots=numeric(),intervals=intervals,status="unresolved_numeric"))
      roots <- c(roots,r)
    }
  }
  roots <- sort(unique(roots))
  if(nrow(intervals)) for(i in seq_len(nrow(intervals))) roots <- roots[roots<intervals[i,1L]|roots>intervals[i,2L]]
  list(roots=roots,intervals=intervals,status=if(nrow(intervals)) "interval" else if(length(roots)>1L) "multiple" else if(length(roots)==1L) "unique" else "outside_support")
}
.nl_exact_growth <- function(model,p,ev,lo,hi) {
  q <- as.list(p)
  inf <- with(q,switch(model,logistic=xmid,gompertz=xmid,richards=xmid-scal*log(nu),
    chapman_richards=if(m>1) log(m)/k else NA_real_,weibull_growth=if(shape>1) scal*((shape-1)/shape)^(1/shape) else NA_real_,
    von_bertalanffy=(log(b)+log(3))/k))
  rate <- function(x) with(q,switch(model,
    logistic=Asym/scal*stats::plogis((x-xmid)/scal)*stats::plogis((xmid-x)/scal),
    gompertz={z <- -k*(x-xmid); Asym*k*exp(z-exp(z))},
    richards=ev(x)*stats::plogis((xmid-x)/scal)/scal/nu,
    chapman_richards=Asym*m*k*exp(-k*x)*(-expm1(-k*x))^(m-1),
    weibull_growth=Asym*shape/scal*(x/scal)^(shape-1)*exp(-(x/scal)^shape),
    von_bertalanffy=3*Asym*b*k*exp(-k*x)*(1-b*exp(-k*x))^2))
  x <- sort(unique(c(lo,hi,inf[is.finite(inf)&inf>=lo&inf<=hi])))
  r <- rate(x); j <- if(all(is.finite(r))) which.max(r) else integer()
  # The scalar maximum is undefined at a singular derivative; no finite surrogate.
  list(values=c(inflection_exact=if(is.finite(inf)&&inf>lo&&inf<hi) inf else NA_real_,
    AGRmax_exact=if(length(j)) r[j] else NA_real_,x_AGRmax_exact=if(length(j)) x[j] else NA_real_),
    status=if(!length(j)) "nonfinite_derivative" else if(sum(r==r[j])>1L) "numerical_tie" else if(x[j] %in% c(lo,hi)) "boundary" else "interior")
}
.nl_dose_optimum <- function(model,p,ev,lo,hi,product_price,input_cost) {
  if(lo<0) stop("Dose optimization requires nonnegative support.",call.=FALSE)
  if(model=="emax" && p[["Emax"]]<=0) stop("Dose optimization requires increasing Emax.",call.=FALSE)
  ratio <- input_cost/product_price
  if(!is.finite(ratio) || (input_cost>0 && ratio==0)) stop("Unrepresentable price ratio.",call.=FALSE)
  bp <- .nl_plateau_onset(model,p)
  marginal <- function(x) with(as.list(p),switch(model,
    linear_plateau=if(x<breakpoint) slope else 0,
    quadratic_plateau=if(x<bp) b1+2*b2*x else 0,
    mitscherlich=delta*k*exp(-k*x),monomolecular=(Asym-y0)*k*exp(-k*x),
    michaelis_menten=(Vmax/Km)/(1+x/Km)^2,emax=(Emax/EC50)/(1+x/EC50)^2,
    langmuir=qmax*K/(1+K*x)^2,rectangular_hyperbola=alpha/(1+alpha*x/Amax)^2))
  x <- upper <- NA_real_
  if(ratio==0) {
    x <- if(is.finite(bp)) min(hi,max(lo,bp)) else hi; upper <- hi
  } else if(model=="linear_plateau") {
    if(lo>=bp || ratio>p[["slope"]]) x <- upper <- lo
    else if(ratio==p[["slope"]]) {x <- lo;upper <- min(hi,bp)}
    else x <- upper <- min(hi,bp)
  } else {
    a <- marginal(lo); b <- marginal(hi)
    if(any(!is.finite(c(a,b)))) stop("Nonfinite marginal response.",call.=FALSE)
    # Zero underflow on a strictly increasing branch is not evidence of a tie.
    if(a<=ratio) x <- lo else if(b>=ratio) x <- hi else {
      sc <- max(a,b,ratio,.Machine$double.xmin)
      x <- .nl_derived_root(function(t) marginal(t)/sc-ratio/sc,lo,hi)
    }
    upper <- x
  }
  y <- ev(x); margin <- product_price*y-input_cost*x
  if(any(!is.finite(c(x,upper,y,margin)))) stop("Nonfinite optimum or margin.",call.=FALSE)
  list(x=x,y=y,margin=margin,maximizers=c(lower=x,upper=upper),
       status=if(upper>x) "interval_earliest" else if(x %in% c(lo,hi)) "boundary" else "interior",
       price_ratio=ratio)
}
.nl_extended_estimands <- function(model,p,grid,quantities,control) {
  .nl_check_model_parameters(model,p,grid)
  lo <- min(grid); hi <- max(grid)
  f <- .nl_model_formula(model,"y","x")
  ev <- function(x) .nl_rhs_eval(f,data.frame(x=x),p)
  keys <- .nl_derived_keys(quantities); ans <- setNames(rep(NA_real_,length(keys)),keys); details <- list()
  ed <- intersect(quantities,paste0("ED",c(10,25,50,75,90)))
  for(key in ed) {
    a <- as.numeric(sub("ED","",key))/100
    # Fraction of the transition from zero dose to the infinite-dose limit.
    target <- with(as.list(p),switch(model,hill=bottom+a*(top-bottom),emax=E0+a*Emax,
      log_logistic4=if(slope>0) top-a*(top-bottom) else bottom+a*(top-bottom),brain_cousens=top-a*(top-bottom)))
    if(model=="brain_cousens") d <- .nl_critical_roots(model,p,ev,lo,hi,target) else {
      lx <- with(as.list(p),switch(model,hill=log(EC50)+stats::qlogis(a)/h,
        emax=log(EC50)+stats::qlogis(a),log_logistic4=log(EC50)+stats::qlogis(a)/abs(slope)))
      root <- exp(lx); ok <- is.finite(root)&&root>0&&root>=lo&&root<=hi
      d <- list(roots=if(ok) root else numeric(),intervals=matrix(numeric(),ncol=2L),status=if(ok) "unique" else "outside_support")
    }
    if(d$status=="unique") ans[key] <- d$roots
    details[[key]] <- c(d,list(target=target,fraction=a,definition="fraction of zero-to-infinite dose response transition"))
  }
  if("critical" %in% quantities) {
    d <- .nl_critical_roots(model,p,ev,lo,hi,control$target)
    if(d$status=="unique") ans["critical"] <- d$roots
    details$critical <- c(d,list(target=control$target))
  }
  if("growth_exact" %in% quantities) {
    d <- .nl_exact_growth(model,p,ev,lo,hi); ans[names(d$values)] <- d$values; details$growth_exact <- d
  }
  if("plateau" %in% quantities) {
    bp <- .nl_plateau_onset(model,p)
    if(is.finite(bp)&&bp>=lo&&bp<=hi) ans[c("plateau_x","plateau_y")] <- c(bp,ev(bp))
    details$plateau <- list(onset=bp,status=if(is.finite(ans["plateau_x"])) "within_support" else "outside_support")
  }
  if("peak" %in% quantities && model=="brain_cousens") {
    px <- .nl_brain_peak(p,lo,hi)
    if(is.finite(px)&&px>=lo&&px<=hi) ans[c("peak_x","peak_y")] <- c(px,ev(px))
    details$peak <- list(status=if(is.finite(ans["peak_x"])) "within_support" else "outside_support")
  }
  if("AUC_integral" %in% quantities) {
    bp <- .nl_plateau_onset(model,p)
    cuts <- sort(unique(c(lo,bp[is.finite(bp)&bp>lo&bp<hi],hi)))
    z <- lapply(seq_len(length(cuts)-1L),function(i) stats::integrate(ev,cuts[i],cuts[i+1L],rel.tol=1e-8,abs.tol=0,stop.on.error=FALSE))
    ok <- all(vapply(z,function(v) identical(v$message,"OK")&&is.finite(v$value)&&is.finite(v$abs.error),logical(1)))
    integral <- sum(vapply(z,`[[`,numeric(1),"value")); ok <- ok && is.finite(integral)
    if(ok) ans["AUC_integral"] <- integral
    details$AUC_integral <- list(status=if(ok) "integrated" else "quadrature_failed",absolute_error=sum(vapply(z,`[[`,numeric(1),"abs.error")))
  }
  for(key in intersect(c("agronomic","economic"),quantities)) {
    d <- if(key=="economic") .nl_dose_optimum(model,p,ev,lo,hi,control$product_price,control$input_cost) else .nl_dose_optimum(model,p,ev,lo,hi,1,0)
    if(key=="economic") ans[c("EONR","EONR_y","EONR_margin")] <- c(d$x,d$y,d$margin) else ans[c("AONR","AONR_y")] <- c(d$x,d$y)
    details[[key]] <- d
  }
  list(summary=ans,details=details)
}
