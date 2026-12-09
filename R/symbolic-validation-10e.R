# Symbolic search and candidate validation are deliberately separate operations.
.nl_symbolic_split <- function(data,response,predictors,validation_rows=NULL) {
  if(!is.data.frame(data)||anyDuplicated(names(data))||!is.character(response)||length(response)!=1L||anyNA(response)||!nzchar(response)||!is.character(predictors)||!length(predictors)||anyNA(predictors)||any(!nzchar(predictors))||anyDuplicated(predictors)||response%in%predictors||!all(c(response,predictors)%in%names(data))) stop("Invalid response or predictors.",call.=FALSE)
  if(!all(vapply(data[c(response,predictors)],function(x)is.numeric(x)&&is.null(dim(x))&&all(is.finite(x)),logical(1)))) stop("Symbolic inputs must be finite numeric vectors.",call.=FALSE)
  n <- nrow(data)
  if(is.null(validation_rows)) validation_rows <- integer()
  if(!is.numeric(validation_rows)||anyNA(validation_rows)||any(!is.finite(validation_rows))||any(validation_rows!=floor(validation_rows)|validation_rows<1|validation_rows>n)||anyDuplicated(validation_rows)) stop("validation_rows must contain unique integer row indices.",call.=FALSE)
  validation_rows <- sort(as.integer(validation_rows)); train <- setdiff(seq_len(n),validation_rows)
  if(length(train)<3L) stop("At least three training rows are required.",call.=FALSE)
  list(train=train,validation=validation_rows)
}

.nl_symbolic_metrics <- function(y, predict_candidate, n_candidates) {
  n <- length(y)
  out <- data.frame(candidate_id=seq_len(n_candidates),n_validation=rep(n,n_candidates),n_valid=integer(n_candidates),validation_rmse=rep(NA_real_,n_candidates),validation_mae=rep(NA_real_,n_candidates),validation_status=rep(if(n) "failed" else "not_requested",n_candidates),validation_message=rep("",n_candidates))
  if(!n) return(out)
  for(i in seq_len(n_candidates)) {
    z <- tryCatch(predict_candidate(i),error=function(e)e)
    if(inherits(z,"error")) {out$validation_message[i]<-conditionMessage(z);next}
    if(!is.numeric(z)||length(z)!=n) {out$validation_message[i]<-"Invalid prediction shape or type";next}
    out$n_valid[i] <- sum(is.finite(z))
    if(out$n_valid[i]!=n) {out$validation_message[i]<-"Nonfinite prediction";next}
    e <- z-y; rmse <- sqrt(mean(e^2)); mae <- mean(abs(e))
    if(!all(is.finite(c(rmse,mae)))) {out$validation_message[i]<-"Nonfinite metric";next}
    out$validation_rmse[i]<-rmse;out$validation_mae[i]<-mae;out$validation_status[i]<-"evaluated"
  }
  out
}

.nl_ude_symbolic_data <- function(object,predictors,state,validation_after=NULL) {
  d <- object$decomposition
  source <- if(inherits(object,"nlr_missing_physics")) object$source else object
  if(!is.data.frame(d)||!all(c("time","state","neural")%in%names(d))||anyNA(d$state)||anyDuplicated(d[c("time","state")])||!is.numeric(d$time)||any(!is.finite(d$time))) stop("Invalid UDE decomposition.",call.=FALSE)
  states <- unique(as.character(d$state))
  if(is.null(state)) {if(length(states)!=1L) stop("Specify one state for symbolic discovery.",call.=FALSE);state<-states[1]}
  if(!is.character(state)||length(state)!=1L||anyNA(state)||!state%in%states) stop("Requested state is absent.",call.=FALSE)
  if(any(predictors%in%c("observed","neural","total","neural_fraction","important","state"))) stop("Predictors cannot use observed responses or quantities containing the neural target.",call.=FALSE)
  d <- d[d$state==state,,drop=FALSE];d <- d[order(d$time),,drop=FALSE]
  source_cut <- NULL; s <- source$spec
  if(!is.null(s$config$training_n)) {
    ts <- sort(unique(s$data[[s$config$time]])); k <- s$config$training_n
    if(!is.numeric(k)||length(k)!=1L||!is.finite(k)||k!=floor(k)||k<3L||k>length(ts)||!isTRUE(all.equal(as.numeric(d$time),as.numeric(ts),tolerance=1e-12))) stop("UDE source time/partition mismatch.",call.=FALSE)
    if(k<length(ts)) source_cut <- ts[k]
  }
  if(!is.null(validation_after)&&(!is.numeric(validation_after)||length(validation_after)!=1L||!is.finite(validation_after))) stop("validation_after must be one finite time.",call.=FALSE)
  if(!is.null(source_cut)&&!is.null(validation_after)&&validation_after>source_cut) stop("Cannot include the upstream holdout in symbolic training.",call.=FALSE)
  cutoff <- if(is.null(validation_after)) source_cut else validation_after
  held <- if(is.null(cutoff)) NULL else which(d$time>cutoff)
  if(!is.null(cutoff)&&!length(held)) stop("No times after validation_after.",call.=FALSE)
  split <- .nl_symbolic_split(d,"neural",predictors,held)
  list(data=d,state=state,split=split,cutoff=cutoff,source_cut=source_cut)
}

.nl_symbolic_controls <- function(niterations,maxsize,seed) {
  valid <- function(x,lo) is.numeric(x)&&length(x)==1L&&is.finite(x)&&x==floor(x)&&x>=lo&&x<=.Machine$integer.max
  if(!valid(niterations,1)||!valid(maxsize,3)||!valid(seed,0)) stop("niterations, maxsize and seed must be valid integers.",call.=FALSE)
}
