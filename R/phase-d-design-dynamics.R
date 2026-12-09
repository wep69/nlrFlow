# Phase D: optimal design, stochastic dynamics, GP discrepancy and surrogates --

.nl_prediction_gradient <- function(formula, data_row, parameters, rel_step=sqrt(.Machine$double.eps)) {
  b<-unlist(parameters);g<-numeric(length(b));names(g)<-names(b)
  for(j in seq_along(b)){h<-rel_step*max(abs(b[j]),1);bp<-bm<-b;bp[j]<-bp[j]+h;bm[j]<-bm[j]-h;g[j]<-(as.numeric(.nl_rhs_eval(formula,data_row,bp))[1]-as.numeric(.nl_rhs_eval(formula,data_row,bm))[1])/(2*h)}
  g
}
.nl_design_score <- function(M,criterion,c_vector=NULL,ridge=1e-10) {
  M<-(M+t(M))/2+diag(ridge,nrow(M));ev<-eigen(M,symmetric=TRUE,only.values=TRUE)$values
  if(criterion=="D") return(sum(log(pmax(ev,ridge))))
  if(criterion=="A") { iv<-tryCatch(solve(M),error=function(e)NULL); if(is.null(iv)) return(-Inf); return(-sum(diag(iv))) }
  if(criterion=="E") return(min(ev))
  if(criterion=="c") {if(is.null(c_vector))stop("c_vector is required for c-optimality.",call.=FALSE);iv<-tryCatch(solve(M),error=function(e)NULL);if(is.null(iv))return(-Inf);return(-as.numeric(t(c_vector)%*%iv%*%c_vector))}
  stop("Unknown criterion.",call.=FALSE)
}

#' Locally optimal nonlinear experimental design
#'
#' Selects candidate predictor values greedily using the Fisher information of
#' the nonlinear mean at nominal parameter values. D-, A-, E- and c-optimal
#' criteria are available. This is a local design and should be repeated across
#' plausible parameter scenarios when prior uncertainty is substantial.
#'
#' The greedy scoring rule uses a ridge; the unregularized rank is computed from the sensitivity rows before forming the information matrix. This does not establish global optimality.
#'
#' @param formula Nonlinear response formula.
#' @param data_template One-row data frame containing non-predictor covariates.
#' @param parameters Named nominal nonlinear parameter vector.
#' @param predictor Predictor column to vary.
#' @param candidates Numeric candidate predictor values.
#' @param n_points Number of distinct points selected.
#' @param criterion `D`, `A`, `E`, or `c`.
#' @param sigma Residual SD used to scale information.
#' @param c_vector Contrast vector for c-optimality.
#' @param existing Optional existing predictor values whose information is included.
#' @return An `nlr_design` object with selected points and information trajectory.
#' @examples
#' o<-nl_data("okra_growth_means"); nl_design(fruit_length~Asym*exp(-exp(-k*(day_after_flowering-xmid))),o[1,,drop=FALSE],c(Asym=18,k=.4,xmid=4),"day_after_flowering",1:25,6)
#' f<-subset(nl_data("soil_fertility_p"),soil_class=="Loamy"); nl_design(grain_yield_Mg_ha~Asym-delta*exp(-k*P2O5_kg_ha),f[1,,drop=FALSE],c(Asym=8,delta=5,k=.02),"P2O5_kg_ha",seq(0,300,10),7)
#' p<-subset(nl_data("plant_physiology_light"),water_regime=="WellWatered"); nl_design(A_umol_CO2_m2_s~Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s)-Rd,p[1,,drop=FALSE],c(Amax=30,alpha=.06,Rd=1),"PAR_umol_m2_s",seq(0,2000,100),7)
#' @export
nl_design <- function(formula,data_template,parameters,predictor,candidates,n_points,
                      criterion=c("D","A","E","c"),sigma=1,c_vector=NULL,existing=NULL) {
  criterion<-match.arg(criterion);b<-unlist(parameters);.nl_finite_vector(b,"parameters",named=TRUE);.nl_finite_vector(candidates,"candidates");.nl_count(n_points,"n_points");if(!is.null(existing)) .nl_finite_vector(existing,"existing");if(!is.numeric(sigma)||length(sigma)!=1L||!is.finite(sigma)||sigma<=0)stop("sigma must be positive and finite.",call.=FALSE);if(!is.data.frame(data_template)||nrow(data_template)!=1L)stop("data_template must have one row.",call.=FALSE);if(criterion=="c"){.nl_finite_vector(c_vector,"c_vector");if(length(c_vector)!=length(b))stop("c_vector must match parameters.",call.=FALSE);if(!is.null(names(c_vector))){if(anyDuplicated(names(c_vector))||!setequal(names(c_vector),names(b)))stop("c_vector names must match parameters.",call.=FALSE);c_vector<-c_vector[names(b)]}};if(!predictor%in%names(data_template))stop("predictor must be present in data_template.",call.=FALSE);cand<-sort(unique(as.numeric(candidates)));if(n_points<1||n_points>length(cand))stop("n_points must be between 1 and the number of unique candidates.",call.=FALSE);p<-length(b);M<-matrix(0,p,p);rownames(M)<-colnames(M)<-names(b)
  info_at<-function(x){d<-data_template[rep(1,1),,drop=FALSE];d[[predictor]]<-x;g<-as.numeric(.nl_local_jacobian(formula,d,b,sqrt(.Machine$double.eps)));tcrossprod(g)/sigma^2}
  if(!is.null(existing))for(x in existing)M<-M+info_at(x)
  remaining<-cand;sel<-numeric(0);traj<-data.frame(step=integer(),point=numeric(),score=numeric())
  for(k in seq_len(n_points)){scores<-vapply(remaining,function(x).nl_design_score(M+info_at(x),criterion,c_vector),numeric(1));j<-which.max(scores);x<-remaining[j];M<-M+info_at(x);sel<-c(sel,x);traj<-rbind(traj,data.frame(step=k,point=x,score=scores[j]));remaining<-remaining[-j]}
  all_points <- c(existing,sel)
  design_rows <- data_template[rep(1L,length(all_points)),,drop=FALSE]; design_rows[[predictor]] <- all_points
  J <- .nl_local_jacobian(formula,design_rows,b,sqrt(.Machine$double.eps))/sigma
  geometry <- .nl_jacobian_geometry(J)
  rank <- geometry$rank
  if(rank<p) warning("Selected design has rank-deficient unregularized information.",call.=FALSE)
  structure(list(selected=sel,information=M,trajectory=traj,criterion=criterion,parameters=b,predictor=predictor,candidates=cand,existing=existing,sigma=sigma,information_rank=rank,full_rank=rank==p,design_geometry=geometry,score_ridge=1e-10,scope="greedy local iid design; ridge used for scoring, not evidence of identifiability"),class="nlr_design")
}

#' Select the next informative nonlinear measurement
#'
#' Chooses one new predictor value by adding candidate Fisher information to an
#' existing local design. It is intended for sequential sampling after an
#' interim fit has updated the nominal parameters.
#'
#' @param formula Nonlinear response formula.
#' @param data_template One-row covariate template.
#' @param parameters Current named parameter estimates.
#' @param predictor Predictor column.
#' @param candidates Candidate new predictor values.
#' @param existing Existing predictor values.
#' @param criterion Optimality criterion.
#' @param sigma Residual SD.
#' @param c_vector Contrast for c-optimality.
#' @return The one-point `nlr_design` result.
#' @examples
#' o<-nl_data("okra_growth_means"); nl_next_measurement(fruit_length~Asym*exp(-exp(-k*(day_after_flowering-xmid))),o[1,,drop=FALSE],c(Asym=18,k=.4,xmid=4),"day_after_flowering",1:25,o$day_after_flowering)
#' f<-subset(nl_data("soil_fertility_p"),soil_class=="Loamy"); nl_next_measurement(grain_yield_Mg_ha~Asym-delta*exp(-k*P2O5_kg_ha),f[1,,drop=FALSE],c(Asym=8,delta=5,k=.02),"P2O5_kg_ha",seq(0,300,10),f$P2O5_kg_ha)
#' p<-subset(nl_data("plant_physiology_light"),water_regime=="WellWatered"); nl_next_measurement(A_umol_CO2_m2_s~Amax*alpha*PAR_umol_m2_s/(Amax+alpha*PAR_umol_m2_s)-Rd,p[1,,drop=FALSE],c(Amax=30,alpha=.06,Rd=1),"PAR_umol_m2_s",seq(0,2000,100),p$PAR_umol_m2_s)
#' @export
nl_next_measurement <- function(formula,data_template,parameters,predictor,candidates,existing,
                                criterion=c("D","A","E","c"),sigma=1,c_vector=NULL) {
  nl_design(formula,data_template,parameters,predictor,candidates,n_points=1,
            criterion=match.arg(criterion),sigma=sigma,c_vector=c_vector,existing=existing)
}

#' Fit a continuous-time stochastic state-space model through ctsmTMB
#'
#' Retains native state and observation outputs without interchanging prior,
#' posterior and smoothed estimates. A returned object is not proof of convergence.
#' @param model A configured ctsmTMB R6 model, or a function that configures and returns one.
#' @param data Numeric data frame with strictly increasing finite t; NA observations are forwarded unchanged. Input-specific missingness is checked by the backend.
#' @param method Filtering/estimation method passed unchanged to model$estimate.
#' @param ... Additional arguments to model$estimate.
#' @return An nlr_state_space object with native fit, time grid, missingness and backend evidence.
#' @examples
#' \dontrun{
#' builder <- function(m) {
#'   m$addSystem(dx~theta*(mu-x)*dt+sigma_x*dw)
#'   m$addObs(y~x); m$setVariance(y~sigma_y^2)
#'   m$setParameter(theta=c(initial=1,lower=.01,upper=10),mu=1,
#'     sigma_x=c(initial=.2,lower=.001,upper=2),sigma_y=.1)
#'   m$setInitialState(list(mean=1,cov=.04)); m
#' }
#' set.seed(71)
#' make_data <- function(t, sx=.2, sy=.1) {
#'   x <- numeric(length(t)); x[1] <- rnorm(1,1,.2)
#'   for(i in 2:length(t)) {
#'     a <- exp(-(t[i]-t[i-1])); x[i] <- 1+a*(x[i-1]-1)+
#'       rnorm(1,0,sx*sqrt((1-a^2)/2))
#'   }
#'   data.frame(t=t,y=x+rnorm(length(t),0,sy))
#' }
#' regular <- make_data(seq(0,12,by=.2))
#' irregular <- make_data(c(0,cumsum(runif(60,.1,.4))))
#' gaps <- make_data(seq(0,18,by=.3)); gaps$y[seq(8,55,7)] <- NA
#' fit1 <- nl_state_space(builder,regular)
#' fit2 <- nl_state_space(builder,irregular)
#' fit3 <- nl_state_space(builder,gaps)
#' }
#' @export
nl_state_space <- function(model,data,method="ekf",...) {
  .nl_ss_data(data)
  if(!is.character(method)||length(method)!=1L||is.na(method)||!nzchar(method)) stop("method must be one nonempty string.",call.=FALSE)
  .nl_require("ctsmTMB","continuous-time stochastic state-space models")
  m <- model
  if(is.function(model)) {
    ns <- asNamespace("ctsmTMB")
    ctor <- if(exists("newModel",envir=ns,inherits=FALSE)) get("newModel",envir=ns,inherits=FALSE) else NULL
    m <- if(is.function(ctor)) ctor() else get("ctsmTMB",envir=ns,inherits=FALSE)$new()
    m <- model(m)
  }
  if(!inherits(m,"ctsmTMB")||!is.function(m$estimate)) stop("model must be a configured ctsmTMB object or builder returning one.",call.=FALSE)
  identity <- .nl_backend_identity("ctsmTMB",method=method,backend=m$estimate)
  run <- .nl_backend_call(m$estimate(data,method=method,...),identity)
  f <- run$value; if(is.null(f)) stop("ctsmTMB returned no fit.",call.=FALSE)
  status <- .nl_ss_status(f)
  if(status$state!="converged") warning("State-space native convergence not established: ",status$state,call.=FALSE)
  structure(list(fit=f,model=m,data=data,method=method,call=match.call(),
    time=data$t,missing_by_column=colSums(is.na(data)),fit_status=status,
    state_scope="Native state outputs; prior, posterior and smoothed are distinct; no generic prediction intervals.",
    backend_record=.nl_backend_record(identity,convergence=status$state,evidence=status$evidence,
      warnings=run$warnings,details=list(elapsed_seconds=run$elapsed_seconds,native_code=status$code))),class="nlr_state_space")
}

#' Decompose process and observation uncertainty in a state-space fit
#'
#' Classifies explicitly named native noise parameters, without converting
#' diffusion coefficients into measurement variances or claiming variance shares.
#' Correlation is a practical confounding screen, not identifiability proof.
#' @param object An nlr_state_space object.
#' @param process_parameters Optional unique process-noise parameter names.
#' @param observation_parameters Optional unique observation-noise parameter names, disjoint from process names.
#' @param fixed_parameters Optional named numeric vector of known fixed values omitted by the backend; user-declared, not independently verified.
#' @return An nlr_error_decomposition object with parameter table, native covariance if usable, native states and innovations, and limitations.
#' @examples
#' # Synthetic adapter fixtures (not fitted models):
#' f <- structure(list(fit=list(par.fixed=c(sx=.2,sy=.1),nll=2,
#'   convergence=0)),class="nlr_state_space")
#' nl_error_decompose(f,"sx","sy")
#' g <- structure(list(fit=list(par.fixed=c(sx=.3),nll=3,
#'   convergence=0)),class="nlr_state_space")
#' nl_error_decompose(g,"sx","sy",fixed_parameters=c(sy=.1))
#' nl_error_decompose(f,process_parameters="sx")
#' @export
nl_error_decompose <- function(object,process_parameters=NULL,observation_parameters=NULL,fixed_parameters=NULL) {
  if(!inherits(object,"nlr_state_space")) stop("object must be returned by nl_state_space.",call.=FALSE)
  out <- .nl_ss_decompose(object$fit,process_parameters,observation_parameters,fixed_parameters)
  out$fit <- object$fit
  structure(out,class="nlr_error_decomposition")
}

#' Diagnose mechanistic-model discrepancy with a Gaussian process
#'
#' Fits a Gaussian-process emulator to residual structure after a nonlinear
#' mechanistic fit. This is deliberately a *sequential discrepancy diagnostic*:
#' it reveals systematic residual structure without silently letting a flexible
#' GP redefine mechanistic parameters.
#'
#' @param object An `nlrfit`.
#' @param predictors Character vector of columns used as GP inputs.
#' @param newdata Optional prediction grid.
#' @param covtype Covariance type passed to `DiceKriging::km`.
#' @param ... Additional arguments to `DiceKriging::km`.
#' @return An `nlr_gp_discrepancy` object with GP fit and corrected predictions.
#' @examples
#' \dontrun{
#' o<-nl_data("okra_growth_means"); fo<-nl_fit(data=o,model="gompertz",response="fruit_length",predictor="day_after_flowering",engine="nls"); nl_gp_discrepancy(fo,"day_after_flowering")
#' f<-subset(nl_data("soil_fertility_p"),soil_class=="Loamy"); ff<-nl_fit(data=f,model="mitscherlich",response="grain_yield_Mg_ha",predictor="P2O5_kg_ha",engine="nls"); nl_gp_discrepancy(ff,"P2O5_kg_ha")
#' s<-subset(nl_data("soil_water_retention"),texture=="Clayey"); fs<-nl_fit(data=s,model="van_genuchten",response="water_content_cm3_cm3",predictor="pressure_head_kPa",engine="nls"); nl_gp_discrepancy(fs,"pressure_head_kPa")
#' }
#' @details Requires verified NLS estimation rows; uses aligned raw residuals.
#' @export
nl_gp_discrepancy <- function(object,predictors,newdata=NULL,covtype="matern5_2",...) {
  .nl_require("DiceKriging","Gaussian-process discrepancy diagnostics");if(!inherits(object,"nlrfit"))stop("object must be an nlrfit.",call.=FALSE);if(!all(predictors%in%names(object$data)))stop("All predictors must be columns in fitted data.",call.=FALSE);s<-.nl_require_sample(object);.nl_require_design_adapter(object);r<-s$rows$residual;X<-as.data.frame(object$data[s$used_rows,predictors,drop=FALSE]);gp<-DiceKriging::km(design=X,response=r,covtype=covtype,nugget.estim=TRUE,control=list(trace=FALSE),...);nd<-newdata%||%object$data[s$used_rows,,drop=FALSE];mech<-as.numeric(stats::predict(object,newdata=nd));pg<-stats::predict(gp,newdata=as.data.frame(nd[,predictors,drop=FALSE]),type="UK",se.compute=TRUE,cov.compute=FALSE);structure(list(gp=gp,mechanistic=mech,discrepancy=as.numeric(pg$mean),discrepancy_se=as.numeric(pg$sd),corrected=mech+as.numeric(pg$mean),predictors=predictors,training_row_map=s$rows,newdata=nd,method="sequential mechanistic + GP discrepancy diagnostic"),class="nlr_gp_discrepancy")
}

#' Fit a surrogate for an expensive nonlinear simulator
#'
#' Trains a Gaussian-process or polynomial-response-surface emulator from a
#' parameter design and simulator outputs. Surrogates should be validated on
#' held-out simulator runs before use inside bootstrap, MCMC or optimization.
#'
#' @param parameters Matrix/data frame of simulator input parameters.
#' @param response Numeric simulator output or scalar summary.
#' @param method `gp` or `quadratic`.
#' @param ... Additional backend arguments.
#' @return An `nlr_surrogate` object.
#' @examples
#' \dontrun{
#' X<-expand.grid(A=seq(15,22,length=8),k=seq(.2,.7,length=8)); y<-with(X,A*k/exp(1)); nl_surrogate(X,y,"quadratic")
#' set.seed(44); X2<-data.frame(qmax=runif(50,300,800),K=runif(50,.02,.5)); y2<-with(X2,qmax*K*10/(1+K*10)); nl_surrogate(X2,y2,"gp")
#' set.seed(45); X3<-data.frame(Amax=runif(50,10,50),alpha=runif(50,.01,.2)); y3<-with(X3,Amax*alpha*1000/(Amax+alpha*1000)); nl_surrogate(X3,y3,"gp")
#' }
#' @export
nl_surrogate <- function(parameters,response,method=c("gp","quadratic"),...) {
  method<-match.arg(method);X<-as.data.frame(parameters);y<-as.numeric(response);if(nrow(X)!=length(y))stop("parameters rows and response length differ.",call.=FALSE);if(any(!vapply(X,is.numeric,logical(1))))stop("All surrogate inputs must be numeric.",call.=FALSE)
  if(method=="gp"){.nl_require("DiceKriging","Gaussian-process surrogates");fit<-DiceKriging::km(design=X,response=y,covtype="matern5_2",nugget.estim=TRUE,control=list(trace=FALSE),...);predfun<-function(newdata){z<-stats::predict(fit,newdata=as.data.frame(newdata),type="UK",se.compute=TRUE,cov.compute=FALSE);data.frame(.prediction=as.numeric(z$mean),.se=as.numeric(z$sd))}}
  else {nm<-names(X);terms<-c(nm,paste0("I(",nm,"^2)"));if(length(nm)>1)terms<-c(terms,combn(nm,2,FUN=function(z)paste(z,collapse="*")));frm<-stats::as.formula(paste(".y ~",paste(terms,collapse=" + ")));dd<-X;dd$.y<-y;fit<-stats::lm(frm,data=dd);predfun<-function(newdata){p<-stats::predict(fit,newdata=as.data.frame(newdata),se.fit=TRUE);data.frame(.prediction=as.numeric(p$fit),.se=as.numeric(p$se.fit))}}
  structure(list(fit=fit,method=method,parameters=X,response=y,predict=predfun,call=match.call()),class="nlr_surrogate")
}

#' Validate a nonlinear surrogate on independent simulator runs
#'
#' Computes prediction error and empirical interval coverage where surrogate
#' standard errors are available.
#'
#' @param object An `nlr_surrogate`.
#' @param parameters Validation parameter matrix/data frame.
#' @param response True simulator outputs.
#' @param level Nominal normal-approximation prediction level.
#' @return A data frame of validation metrics and predictions.
#' @examples
#' \dontrun{
#' # Growth rate: quadratic surrogate, distinct test grid.
#' X <- expand.grid(A=seq(15,22,length.out=8),k=seq(.2,.7,length.out=8))
#' s <- nl_surrogate(X,with(X,A*k/exp(1)),"quadratic")
#' V <- expand.grid(A=c(15.5,19.5,21.5),k=c(.23,.45,.68))
#' nl_surrogate_validate(s,V,with(V,A*k/exp(1)))
#' # Sorption: GP, new parameter combinations inside the training domain.
#' set.seed(45)
#' X <- data.frame(qmax=runif(50,300,800),K=runif(50,.02,.5))
#' s <- nl_surrogate(X,with(X,qmax*K*10/(1+K*10)),"gp")
#' V <- data.frame(qmax=c(420,570,740),K=c(.08,.18,.37))
#' nl_surrogate_validate(s,V,with(V,qmax*K*10/(1+K*10)))
#' # Photosynthesis: GP prediction on an extrapolation stress test.
#' set.seed(46)
#' X <- data.frame(Amax=runif(50,10,50),alpha=runif(50,.01,.2))
#' s <- nl_surrogate(X,with(X,Amax*alpha*1000/(Amax+alpha*1000)),"gp")
#' V <- data.frame(Amax=c(55,60,65),alpha=c(.12,.17,.23))
#' nl_surrogate_validate(s,V,with(V,Amax*alpha*1000/(Amax+alpha*1000)))
#' }
#' @export
nl_surrogate_validate <- function(object,parameters,response,level=.95) {
  if(!inherits(object,"nlr_surrogate"))stop("object must be returned by nl_surrogate.",call.=FALSE);pr<-object$predict(parameters);y<-as.numeric(response);if(length(y)!=nrow(pr))stop("response length is incompatible with predictions.",call.=FALSE);z<-stats::qnorm(1-(1-level)/2);lo<-pr$.prediction-z*pr$.se;up<-pr$.prediction+z*pr$.se;metrics<-data.frame(RMSE=.nl_rmse(y,pr$.prediction),MAE=.nl_mae(y,pr$.prediction),Bias=mean(pr$.prediction-y),Coverage=mean(y>=lo&y<=up,na.rm=TRUE),Level=level);structure(list(metrics=metrics,predictions=data.frame(observed=y,pr,lower=lo,upper=up)),class="nlr_surrogate_validation")
}
