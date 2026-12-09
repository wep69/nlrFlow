# Local regularized information design: one independent scalar observation per candidate.
.nl_dynamic_information <- function(candidates, n_points, min_distance, sensitivities, observation_sd, prior_precision) {
  if(!is.matrix(sensitivities)||!is.numeric(sensitivities)||nrow(sensitivities)!=length(candidates)||!ncol(sensitivities)||any(!is.finite(sensitivities))) stop("sensitivities must have one finite numeric row per candidate.",call.=FALSE)
  if(anyDuplicated(candidates)) stop("Information design requires unique candidates.",call.=FALSE)
  if(!is.numeric(observation_sd)||!length(observation_sd)%in%c(1L,length(candidates))||any(!is.finite(observation_sd)|observation_sd<=0)) stop("observation_sd must be positive, scalar or candidate-aligned.",call.=FALSE)
  p<-ncol(sensitivities); Q<-prior_precision
  if(!is.matrix(Q)||!is.numeric(Q)||!identical(dim(Q),c(p,p))||any(!is.finite(Q))||!isSymmetric(Q)||is.null(tryCatch(chol(Q),error=function(e) NULL))) stop("prior_precision must be a symmetric positive definite matrix.",call.=FALSE)
  ord<-order(candidates); cand<-candidates[ord]; A<-(sensitivities/rep(observation_sd,length.out=length(candidates)))[ord,,drop=FALSE]
  if(any(!is.finite(A))) stop("Nonfinite scaled sensitivities.",call.=FALSE)
  gain<-function(M,a) { z<-backsolve(chol(M),a,transpose=TRUE); log1p(sum(z*z)) }
  initial<-vapply(seq_along(cand),function(i) gain(Q,A[i,]),numeric(1))
  M<-Q; chosen<-integer(); increments<-numeric(); eligible<-rep(TRUE,length(cand))
  for(k in seq_len(min(n_points,length(cand)))) {
    ix<-which(eligible); if(!length(ix))break
    g<-vapply(ix,function(i) gain(M,A[i,]),numeric(1)); if(any(!is.finite(g)))stop("Nonfinite information gain.",call.=FALSE)
    j<-ix[which.max(g)]; chosen<-c(chosen,j); increments<-c(increments,max(g)); M<-M+tcrossprod(A[j,]); eligible[j]<-FALSE
    eligible<-eligible & abs(cand-cand[j])>=min_distance
  }
  S<-A[chosen,,drop=FALSE]; d<-svd(S,nu=0,nv=0)$d; rank<-sum(d>max(d)*max(dim(S))* .Machine$double.eps)
  structure(list(scores=data.frame(time=cand,score=initial,selected=seq_along(cand)%in%chosen),selected=cand[chosen],criterion="information",dimension="time",information=M,prior_precision=Q,data_information=crossprod(S),data_rank=rank,logdet_gain=sum(increments),selection_gain=increments,complete=length(chosen)==n_points,method="greedy local regularized D-optimal"),class="nlr_dynamic_design")
}

.nl_control_durations <- function(times,horizon) {
  pmax(0,pmin(c(times[-1L],horizon[2]),horizon[2])-pmax(times,horizon[1]))
}

.nl_control_accounting <- function(out,cfg) {
  eq<-function(a,b) isTRUE(all.equal(as.numeric(a),as.numeric(b),tolerance=1e-8))
  z<-out$control; d<-out$predictions; s<-out$summary
  dur<-.nl_control_durations(cfg$control_times,range(cfg$source_times)); input<-z$control*dur
  if(!eq(d$time,cfg$source_times)||!eq(z$duration,dur)||!eq(z$integrated_input,input)) stop("Control trajectory or duration accounting mismatch.",call.=FALSE)
  need<-c("objective","terminal_target","integrated_control","initial_objective")
  if(anyDuplicated(s$metric)||!all(need%in%s$metric)) stop("Missing control objective evidence.",call.=FALSE)
  v<-setNames(s$value,s$metric); terminal<-tail(d[[paste0(cfg$target_state,"_predicted")]],1)
  if(!eq(v["terminal_target"],terminal)||!eq(v["integrated_control"],sum(input))||!eq(v["objective"],-terminal+cfg$input_penalty*sum(input))||v["objective"]>v["initial_objective"]+1e-8*max(1,abs(v["initial_objective"]))) stop("Control objective accounting mismatch or deterioration.",call.=FALSE)
  if(!is.null(out$optimizer_status)) {
    .nl_bridge_table(out$optimizer_status,c("stage","retcode"),character(),"control optimizer")
    if(nrow(out$optimizer_status)!=1L||!identical(out$optimizer_status$stage,"control")||anyNA(out$optimizer_status$retcode)) stop("Invalid control optimizer status.",call.=FALSE)
  }
  invisible(TRUE)
}
