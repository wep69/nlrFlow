# 15M: explicit scientific candidate constraints; no silent name intersection.
.nl_candidate_controls <- function(data,predictor,grid_n,extrapolation,template,tolerance,k) {
  scalar <- function(z) is.numeric(z)&&is.null(dim(z))&&length(z)==1L&&is.finite(z)
  if(!is.character(predictor)||length(predictor)!=1L||is.na(predictor)||!predictor %in% names(data))
    stop("predictor must name a fitted data column.",call.=FALSE)
  x <- data[[predictor]]
  if(!is.numeric(x)||!is.null(dim(x))||!length(x)||any(!is.finite(x))||!is.finite(diff(range(x)))||diff(range(x))<=0)
    stop("predictor must have finite numeric values and a nonzero finite range.",call.=FALSE)
  if(!scalar(grid_n)||grid_n!=floor(grid_n)||grid_n<2||grid_n> .Machine$integer.max)
    stop("grid_n must be an integer >= 2.",call.=FALSE)
  if(!scalar(extrapolation)||extrapolation<0||any(!is.finite(range(x)+c(-1,1)*extrapolation*diff(range(x)))))
    stop("extrapolation must be finite, nonnegative and produce a finite grid.",call.=FALSE)
  if(!scalar(tolerance)||tolerance<0) stop("tolerance must be finite and nonnegative.",call.=FALSE)
  if(!is.null(k)&&(!scalar(k)||k!=floor(k)||k<2||nrow(data)<3))
    stop("k must be NULL or an integer >= 2 with at least three rows.",call.=FALSE)
  if(!is.null(template)&&(!is.data.frame(template)||nrow(template)!=1L||anyDuplicated(names(template))))
    stop("template must be a one-row data frame with unique column names.",call.=FALSE)
  invisible(TRUE)
}
.nl_candidate_constraints <- function(constraints,cf=NULL) {
  if(!is.null(constraints$positive)&&(!is.logical(constraints$positive)||!is.null(dim(constraints$positive))||length(constraints$positive)!=1L||is.na(constraints$positive)))
    stop("positive must be TRUE or FALSE.",call.=FALSE)
  mono <- constraints$monotonic
  if(!is.null(mono)&&(!is.character(mono)||!is.null(dim(mono))||length(mono)!=1L||is.na(mono)||!mono %in% c("none","increasing","decreasing")))
    stop("monotonic must be none/increasing/decreasing.",call.=FALSE)
  rr <- constraints$response_range
  if(!is.null(rr)&&(!is.numeric(rr)||!is.null(dim(rr))||length(rr)!=2L||any(!is.finite(rr))||rr[1]>=rr[2]))
    stop("response_range must contain finite lower < upper.",call.=FALSE)
  if(!is.null(constraints$parameter_bounds)) {
    pb <- as.matrix(constraints$parameter_bounds); nm <- rownames(pb)
    if(!is.numeric(pb)||ncol(pb)!=2L||!nrow(pb)||is.null(nm)||anyNA(nm)||any(!nzchar(trimws(nm)))||anyDuplicated(nm)||any(!is.finite(pb))||any(pb[,1]>pb[,2]))
      stop("parameter_bounds requires unique named rows and finite lower <= upper.",call.=FALSE)
    if(!is.numeric(cf)||!is.null(dim(cf))||is.null(names(cf))||anyNA(names(cf))||anyDuplicated(names(cf))||any(!is.finite(cf)))
      stop("parameter_bounds requires a finite named coefficient vector.",call.=FALSE)
    if(!all(nm %in% names(cf))) stop("Unknown parameter in parameter_bounds: ",paste(setdiff(nm,names(cf)),collapse=", "),call.=FALSE)
    constraints$parameter_bounds <- pb
  }
  constraints
}
.nl_candidate_checks <- function(pred,n, constraints,cf,tolerance) {
  aligned <- is.numeric(pred)&&is.null(dim(pred))&&length(pred)==n
  invalid <- if(aligned) sum(!is.finite(pred)) else n
  finite_ok <- aligned&&invalid==0L
  checks <- data.frame(check="finite_predictions",pass=finite_ok,violations=invalid,stringsAsFactors=FALSE)
  add <- function(label, v, valid=TRUE) {
    checks <<- rbind(checks,data.frame(check=label,pass=valid&&v==0L,violations=as.integer(v)))
  }
  if(isTRUE(constraints$positive)) add("positive_response",if(finite_ok) sum(pred < -tolerance) else NA_integer_,finite_ok)
  mono <- constraints$monotonic %||% "none"
  if(mono!="none") add(paste0("monotonic_",mono),if(finite_ok) {d<-diff(pred);if(mono=="increasing") sum(d < -tolerance) else sum(d > tolerance)} else NA_integer_,finite_ok)
  rr <- constraints$response_range
  if(!is.null(rr)) add("response_range",if(finite_ok) sum((rr[1]-pred)>tolerance|(pred-rr[2])>tolerance) else NA_integer_,finite_ok)
  pb <- constraints$parameter_bounds
  if(!is.null(pb)) { v<-cf[rownames(pb)];add("parameter_bounds",sum((pb[,1]-v)>tolerance|(v-pb[,2])>tolerance)) }
  checks
}
