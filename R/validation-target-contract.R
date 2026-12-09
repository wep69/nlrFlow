# 09A: explicit point-prediction target and leakage-aware split plans.
.nl_cv_plan <- function(data,k,seed,group,fold_id,target,time,initial,gap) {
  .nl_count(k,"k",2L); .nl_count(gap,"gap",0L)
  n <- nrow(data)
  if(target=="auto") target <- if(is.null(group)) "new_row" else "new_group"
  if(target!="future") {
    if(!is.null(time)||!is.null(initial)||gap!=0L) stop("time, initial and gap require target='future'.",call.=FALSE)
    if(target=="new_row"&&!is.null(group)) stop("new_row cannot use group; choose new_group.",call.=FALSE)
    if(target=="new_group"&&is.null(group)) stop("new_group requires independent-unit identifiers.",call.=FALSE)
    ids <- if(is.null(group)) seq_len(n) else .nl_cluster_ids(data,group)
    if(!is.null(dim(ids))|| (is.numeric(ids)&&any(!is.finite(ids))) || any(!nzchar(trimws(as.character(ids)))))
      stop("Invalid validation-unit identifiers.",call.=FALSE)
    f <- .nl_fold_assignment(data,k,seed,group,fold_id)
    splits <- lapply(seq_len(k),function(i) list(train=which(f!=i),test=which(f==i),gap=integer()))
    return(list(target=target,fold=f,unit=match(ids,unique(ids)),unit_label=as.character(ids),splits=splits,time=NULL,initial=NULL,gap=0L,horizon=rep(NA_integer_,n)))
  }
  if(!is.null(group)||!is.null(fold_id)) stop("future does not accept group or fold_id; combined new-group/future validation needs a separate design.",call.=FALSE)
  if(is.character(time)&&length(time)==1L&&time %in% names(data)) time <- data[[time]]
  if(!(is.numeric(time)||inherits(time,"Date")||inherits(time,"POSIXct"))||!is.null(dim(time))||length(time)!=n||any(!is.finite(as.numeric(time))))
    stop("future requires finite row-aligned numeric, Date or POSIXct time.",call.=FALSE)
  t <- as.numeric(time); u <- sort(unique(t)); r <- match(t,u); nt <- length(u)
  if(is.null(initial)) initial <- floor(nt/2)
  .nl_count(initial,"initial",1L)
  if(initial<=gap||initial>=nt||nt-initial<k) stop("Not enough distinct times for initial training, gap and k nonempty future blocks.",call.=FALSE)
  # Nonoverlapping contiguous test blocks, expanding training. Ties stay together.
  block <- rep(seq_len(k), times=rep((nt-initial)%/%k,k)+as.integer(seq_len(k)<=(nt-initial)%%k))
  f <- c(rep(0L,initial),block)[r]; horizon <- rep(NA_integer_,n)
  splits <- lapply(seq_len(k),function(i) {
    te <- which(f==i); first <- min(r[te]); last_train <- first-gap-1L
    horizon[te] <<- r[te]-last_train
    list(train=which(r<=last_train),test=te,gap=which(r>last_train&r<first))
  })
  list(target=target,fold=f,unit=r,unit_label=as.character(time),splits=splits,time=time,initial=initial,gap=gap,horizon=horizon)
}
.nl_cv_metrics <- function(e,unit) {
  if(!length(e)||any(!is.finite(e))||length(unit)!=length(e)||anyNA(unit)) stop("Incomplete validation errors or unit identity.",call.=FALSE)
  # Equal unit weighting averages each unit's squared/absolute error, then takes the root.
  # Scale first to avoid overflow for large but finite errors.
  s <- max(abs(e)); if(s==0) return(c(RMSE=0,MAE=0,Bias=0,unit_RMSE=0,unit_MAE=0,unit_Bias=0))
  q <- e/s; z <- split(q,unit)
  c(RMSE=s*sqrt(mean(q^2)),MAE=s*mean(abs(q)),Bias=s*mean(q),
    unit_RMSE=s*sqrt(mean(vapply(z,function(x)mean(x^2),numeric(1)))),
    unit_MAE=s*mean(vapply(z,function(x)mean(abs(x)),numeric(1))),
    unit_Bias=s*mean(vapply(z,mean,numeric(1))))
}
.nl_cv_support <- function(object,train,test) {
  # Marginal observed-range check only, not joint-support or causal transportability.
  vars <- intersect(all.vars(object$formula[[3L]]),names(object$data))
  vars <- vars[vapply(object$data[vars],function(x)is.numeric(x)&&is.null(dim(x))&&all(is.finite(x)),logical(1))]
  if(!length(vars)) return(rep(NA,nrow(test)))
  Reduce(`|`,lapply(vars,function(v) test[[v]]<min(train[[v]])|test[[v]]>max(train[[v]])))
}
