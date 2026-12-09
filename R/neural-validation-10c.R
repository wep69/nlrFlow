# Training/forecast contract for a single dynamic trajectory.
.nl_neural_controls <- function(hidden,maxiters,learning_rate,refine,seed,dry_run) {
  integer_ok <- function(x) is.numeric(x) && length(x)>0L && all(is.finite(x)) && all(x==floor(x)) && all(x<=.Machine$integer.max)
  logical_ok <- function(x) is.logical(x) && length(x)==1L && !is.na(x)
  if(!integer_ok(hidden)||any(hidden<1)) stop('hidden must contain positive integer layer widths.',call.=FALSE)
  if(!integer_ok(maxiters)||length(maxiters)!=1L||maxiters<1) stop('maxiters must be a positive integer.',call.=FALSE)
  if(!is.numeric(learning_rate)||length(learning_rate)!=1L||!is.finite(learning_rate)||learning_rate<=0) stop('learning_rate must be positive and finite.',call.=FALSE)
  if(!integer_ok(seed)||length(seed)!=1L||seed<0) stop('seed must be a nonnegative integer.',call.=FALSE)
  if(!logical_ok(refine)||!logical_ok(dry_run)) stop('refine and dry_run must be scalar logicals.',call.=FALSE)
}
.nl_neural_split <- function(data,time,states,covariates,validation_after,future_covariates_known,nonnegative) {
  if(!is.logical(future_covariates_known)||length(future_covariates_known)!=1L||is.na(future_covariates_known)) stop('future_covariates_known must be a scalar logical.',call.=FALSE)
  if(!is.character(nonnegative)||anyNA(nonnegative)||anyDuplicated(nonnegative)||!all(nonnegative %in% states)) stop('nonnegative must name distinct states.',call.=FALSE)
  n <- nrow(data)
  if(!is.null(validation_after)) {
    if(!is.numeric(validation_after)||length(validation_after)!=1L||!is.finite(validation_after)) stop('validation_after must be a finite numeric cutoff.',call.=FALSE)
    n <- sum(data[[time]]<=validation_after)
    if(n<3L||n>=nrow(data)) stop('Temporal holdout requires at least three training times and one test time.',call.=FALSE)
    if(length(covariates)&&!future_covariates_known) stop('Declare future_covariates_known=TRUE only when the full future covariate path is available at the forecast origin.',call.=FALSE)
  }
  list(training_n=as.integer(n))
}
.nl_ude_parameters <- function(known_parameters,template) {
  if(!(is.numeric(known_parameters)||is.list(known_parameters))) stop('known_parameters must be numeric.',call.=FALSE)
  if(length(known_parameters) && (is.null(names(known_parameters))||anyNA(names(known_parameters))||any(!nzchar(names(known_parameters)))||anyDuplicated(names(known_parameters))||!all(vapply(as.list(known_parameters),function(x) is.numeric(x)&&length(x)==1L&&is.finite(x),logical(1))))) stop('known_parameters must contain distinct named finite numeric scalars.',call.=FALSE)
  kp <- as.numeric(known_parameters); names(kp) <- names(known_parameters)
  positive <- switch(template,crop_growth_rue=c('Twidth'),fruit_growth='K',nitrogen_uptake='Km',soil_carbon='Q10',character())
  nonnegative <- switch(template,crop_growth_rue=c('RUE','respiration'),fruit_growth='r',nitrogen_uptake='vmax',soil_carbon='k',character())
  if(any(kp[intersect(positive,names(kp))]<=0)||any(kp[intersect(nonnegative,names(kp))]<0)) stop('Inadmissible mechanistic parameter domain.',call.=FALSE)
  kp
}
.nl_neural_assess <- function(spec,d) {
  cfg <- spec$config; n <- cfg$training_n %||% nrow(d)
  idx <- seq_len(nrow(d)); part <- ifelse(idx<=n,'training','holdout')
  rows <- lapply(cfg$states,function(st) {
    obs <- d[[paste0(st,'_observed')]]; pred <- d[[paste0(st,'_predicted')]]
    base <- d[[paste0(st,'_mechanistic')]]
    do.call(rbind,lapply(unique(part),function(k) {
      i <- which(part==k); err <- pred[i]-obs[i]
      data.frame(state=st,partition=k,n=length(i),RMSE=sqrt(mean(err^2)),MAE=mean(abs(err)),bias=mean(err),
        mechanism_RMSE=if(is.null(base)) NA_real_ else sqrt(mean((base[i]-obs[i])^2)),
        negative_count=if(st %in% cfg$nonnegative) sum(pred[i]<0) else NA_integer_)
    }))
  })
  list(metrics=do.call(rbind,rows),membership=data.frame(time=d$time,partition=part),
    origin=d$time[n],scope=if(n<nrow(d)) 'single trajectory; fixed origin; conditional on supplied covariates and prespecified settings' else 'in-sample only',
    physical_scope='negative counts at requested times only; no state constraints or conservation proof')
}
