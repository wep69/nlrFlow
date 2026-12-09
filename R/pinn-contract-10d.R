# Input checks for the fixed-parameter PINN templates.
.nl_pinn_controls <- function(data,time,response,depth,covariates,problem,parameters,estimate_parameters,hidden,maxiters,collocation_points,seed,dry_run,audit_points) {
  name_ok <- function(x) is.character(x) && length(x)==1L && !is.na(x) && nzchar(x)
  flag <- function(x) is.logical(x) && length(x)==1L && !is.na(x)
  int <- function(x,lo,hi=.Machine$integer.max) is.numeric(x) && length(x)==1L && is.finite(x) && x>=lo && x<=hi && x==floor(x)
  if(!is.data.frame(data)||!nrow(data)||anyDuplicated(names(data))) stop("PINN requires a nonempty data frame with unique columns.",call.=FALSE)
  if(!name_ok(time)||!name_ok(response)|| (problem=="richards_1d" && !name_ok(depth))) stop("Invalid PINN column names.",call.=FALSE)
  if(!is.character(covariates)||anyNA(covariates)||any(!nzchar(covariates))||anyDuplicated(c(time,response,if(problem=="richards_1d") depth,covariates))) stop("PINN columns must have distinct roles.",call.=FALSE)
  if(problem!="richards_1d"&&length(covariates)) stop("Scalar PINN templates do not use covariates.",call.=FALSE)
  if(!flag(estimate_parameters)||!flag(dry_run)) stop("estimate_parameters and dry_run must be logical scalars.",call.=FALSE)
  if(estimate_parameters&&!dry_run) stop("Inverse PINN is dry-run only.",call.=FALSE)
  if(!is.numeric(parameters)||is.null(names(parameters))||anyNA(names(parameters))||any(!nzchar(names(parameters)))||anyDuplicated(names(parameters))||any(!is.finite(parameters))) stop("PINN requires unique named finite numeric parameters.",call.=FALSE)
  required <- switch(problem,richards_1d=c("theta_r","theta_s","alpha","n","Ks"),logistic_growth=c("r","K"),first_order_nutrient=c("k","K"))
  if(!setequal(names(parameters),required)) stop(problem," PINN requires exactly: ",paste(required,collapse=", "),call.=FALSE)
  if(!length(hidden)||!all(vapply(hidden,int,logical(1),lo=1))) stop("hidden must contain positive integer widths.",call.=FALSE)
  if(!int(maxiters,1)||!int(collocation_points,50)||!int(seed,0)) stop("Invalid integer maxiters, collocation_points or seed.",call.=FALSE)
  if(!is.null(audit_points)&&!int(audit_points,11,100001)) stop("audit_points must be NULL or an integer from 11 to 100001.",call.=FALSE)
  invisible(TRUE)
}

.nl_pinn_forcing <- function(data,time,covariates) {
  rain <- covariates[grepl("rain|irrig",covariates,ignore.case=TRUE)]
  et <- covariates[grepl("^et|evapotransp",covariates,ignore.case=TRUE)]
  if(length(rain)>1L||length(et)>1L||length(intersect(rain,et))||!setequal(c(rain,et),covariates)) stop("Ambiguous or unsupported Richards forcing columns; supply one combined rain/irrigation and one ET column.",call.=FALSE)
  for(nm in covariates) {
    if(any(data[[nm]]<0)||any(vapply(split(data[[nm]],data[[time]]),function(x) length(unique(x))!=1L,logical(1)))) stop("Richards forcing must be nonnegative and identical across depths at each time.",call.=FALSE)
  }
  list(rain=if(length(rain)) rain else NULL,et=if(length(et)) et else NULL)
}
