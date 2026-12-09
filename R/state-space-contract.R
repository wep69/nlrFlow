# 07E: native fit evidence and a restricted exact scalar Gaussian reference.
.nl_ss_data <- function(data) {
  if (!is.data.frame(data) || nrow(data)<2L || anyDuplicated(names(data)) ||
      !"t" %in% names(data) || !is.numeric(data$t) || any(!is.finite(data$t)) ||
      any(!is.finite(diff(data$t))) || any(diff(data$t)<=0))
    stop("data must have a finite, strictly increasing numeric t column and at least two rows.",call.=FALSE)
  if(ncol(data)<2L || any(!vapply(data,function(x) is.numeric(x)&&is.null(dim(x))&&!any(is.infinite(x)|is.nan(x)),logical(1))))
    stop("State-space data columns must be numeric vectors without Inf or NaN; NA is forwarded to the backend.",call.=FALSE)
  if(!any(vapply(data[setdiff(names(data),"t")],function(x) any(!is.na(x)),logical(1))))
    stop("No finite non-time data supplied.",call.=FALSE)
  invisible(TRUE)
}
.nl_ss_field <- function(f,nm) tryCatch(f[[nm]],error=function(e) NULL)
.nl_ss_named <- function(x) is.numeric(x) && is.null(dim(x)) && !is.null(names(x)) && !anyNA(names(x)) && all(nzchar(names(x))) && !anyDuplicated(names(x))
.nl_ss_status <- function(f) {
  code <- .nl_ss_field(f,"convergence"); nll <- .nl_ss_field(f,"nll"); b <- .nl_ss_field(f,"par.fixed")
  valid_code <- is.numeric(code)&&length(code)==1L&&is.finite(code)&&code==trunc(code)
  valid_nll <- is.numeric(nll)&&length(nll)==1L&&is.finite(nll)
  valid_par <- .nl_ss_named(b)&&all(is.finite(b))
  state <- if(valid_code && code!=0) "nonconverged" else if(!valid_code) "unknown" else if(!valid_nll||!valid_par) "invalid" else "converged"
  list(state=state,code=code,nll=nll,valid_parameters=valid_par,
       evidence="Native numeric optimizer code, finite objective and named estimates; not scientific certification.")
}
.nl_ss_cov <- function(f,b) {
  v <- .nl_ss_field(f,"cov.fixed"); nm <- names(b)
  if(!length(b)||!is.matrix(v)||!is.numeric(v)||!identical(dim(v),rep(length(b),2L))||
     is.null(rownames(v))||is.null(colnames(v))||anyDuplicated(rownames(v))||anyDuplicated(colnames(v))||
     !setequal(rownames(v),nm)||!setequal(colnames(v),nm)||any(!is.finite(v))) return(NULL)
  v <- v[nm,nm,drop=FALSE]
  if(!isTRUE(all.equal(v,t(v),tolerance=1e-8,check.attributes=FALSE))||any(diag(v)<=0)) return(NULL)
  v <- (v+t(v))/2
  cor <- stats::cov2cor(v)
  if(any(!is.finite(cor))||min(eigen(cor,symmetric=TRUE,only.values=TRUE)$values)<=1e-10) return(NULL)
  v
}
.nl_ss_decompose <- function(f, process_parameters, observation_parameters, fixed_parameters) {
  p <- process_parameters %||% character(); o <- observation_parameters %||% character()
  for(x in list(p,o)) if(!is.character(x)||anyNA(x)||any(!nzchar(x))||anyDuplicated(x)) stop("Noise parameter names must be unique nonempty character strings.",call.=FALSE)
  if(length(intersect(p,o))) stop("Process and observation parameter names overlap.",call.=FALSE)
  fixed <- fixed_parameters %||% stats::setNames(numeric(),character())
  if(length(fixed)&&(!.nl_ss_named(fixed)||any(!is.finite(fixed)))) stop("fixed_parameters must be a finite named numeric vector.",call.=FALSE)
  if(length(fixed)&&!all(names(fixed)%in%c(p,o))) stop("fixed_parameters must refer to requested noise parameters.",call.=FALSE)
  b <- .nl_ss_field(f,"par.fixed"); if(!.nl_ss_named(b)) b <- stats::setNames(numeric(),character())
  if(length(intersect(names(b),names(fixed)))) stop("Declared fixed parameters overlap native estimated parameters.",call.=FALSE)
  allp <- c(b,fixed); missing <- setdiff(c(p,o),names(allp));
  if(length(missing)) stop("Unresolved noise parameter(s): ",paste(missing,collapse=", "),". Supply known fixed values explicitly.",call.=FALSE)
  s <- .nl_ss_status(f); v <- if(s$state=="converged") .nl_ss_cov(f,b) else NULL
  selected <- c(p,o); se <- rep(NA_real_,length(selected)); names(se)<-selected
  if(!is.null(v)) { j <- intersect(selected,names(b)); se[j] <- sqrt(diag(v))[j] }
  if(length(fixed)) se[names(fixed)] <- 0
  tab <- data.frame(parameter=selected,component=rep(c("process","observation"),c(length(p),length(o))),
     estimate=unname(allp[selected]),standard_error=unname(se),source=as.character(ifelse(selected%in%names(fixed),"user_declared_fixed","native_estimate")),stringsAsFactors=FALSE)
  warn <- character(); if(!length(p)||!length(o)) warn <- c(warn,"Both noise sources were not specified; no joint assessment.")
  if(any(!is.finite(tab$estimate))) warn <- c(warn,"Nonfinite noise parameter estimate.")
  if(s$state!="converged") warn <- c(warn,"Native convergence not established; estimated-parameter standard errors withheld.")
  if(is.null(v)) warn <- c(warn,"Usable named positive-definite native parameter covariance unavailable.")
  if(length(fixed)) warn <- c(warn,"Fixed values are user-declared; zero SE is conditional, not calibration certainty.")
  ep <- intersect(p,names(b)); eo <- intersect(o,names(b)); cross <- NULL
  if(!is.null(v)&&length(ep)&&length(eo)) {
    cross <- stats::cov2cor(v)[ep,eo,drop=FALSE]
    if(any(abs(cross)>=.95)) warn <- c(warn,"High absolute cross-component parameter correlation (>= 0.95); practical confounding screen only.")
  }
  residuals <- .nl_ss_field(f,"residuals"); nr <- .nl_ss_field(residuals,"normalized")
  if(is.null(nr)) warn <- c(warn,"Native normalized innovations unavailable.")
  list(process_parameters=allp[p],observation_parameters=allp[o],parameter_table=tab,
       parameter_covariance=v,cross_component_correlation=cross,normalized_innovations=nr,
       states=.nl_ss_field(f,"states"),warnings=warn,fit_status=s,
       identifiability="not established; inspect likelihood profiles, calibration and sampling design",
       scope="Native parameter scale; not additive variance shares or unconditional predictive uncertainty.")
}
# Scalar OU model with direct observations and known parameters; exact conditional filter.
# m0,P0 describe state at t[1] before observing y[1]. NA means skip update.
.nl_ss_ou_reference <- function(t,y,theta,mu,sigma_x,sigma_y,m0,P0) {
  if(length(t)!=length(y)) stop("t and y must have equal lengths.",call.=FALSE)
  .nl_ss_data(data.frame(t=t,y=y))
  if(length(t)!=length(y)||any(!vapply(list(theta,mu,sigma_x,sigma_y,m0,P0),function(x) is.numeric(x)&&length(x)==1L&&is.finite(x),logical(1)))||theta<=0||sigma_x<0||sigma_y<=0||P0<0) stop("Invalid scalar OU parameters.",call.=FALSE)
  n <- length(t); r <- sigma_y^2; m <- m0; P <- P0
  out <- data.frame(t=t,prior_mean=NA_real_,prior_var=NA_real_,process_increment=NA_real_,observation_var=r,innovation_var=NA_real_,innovation=NA_real_,normalized=NA_real_,posterior_mean=NA_real_,posterior_var=NA_real_,loglik=NA_real_)
  for(i in seq_len(n)) {
    q <- 0
    if(i>1L) { dt <- t[i]-t[i-1L]; a <- exp(-theta*dt); q <- sigma_x^2*(-expm1(-2*theta*dt))/(2*theta); m <- mu+a*(m-mu); P <- a^2*P+q }
    S <- P+r
    if(!is.finite(m)||!is.finite(S)||S<=0) stop("Nonfinite OU prediction moments.",call.=FALSE)
    out[i,c("prior_mean","prior_var","process_increment","innovation_var")] <- list(m,P,q,S)
    if(!is.na(y[i])) { e <- y[i]-m; K <- P/S; out[i,c("innovation","normalized","loglik")] <- list(e,e/sqrt(S),stats::dnorm(y[i],m,sqrt(S),log=TRUE)); m <- m+K*e; P <- (1-K)^2*P+K^2*r }
    out[i,c("posterior_mean","posterior_var")] <- list(m,P)
  }
  out
}
