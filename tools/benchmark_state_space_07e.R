# Native replay: compare estimated-model objective to exact scalar OU reference.
args <- commandArgs(trailingOnly=TRUE)
if(length(args)!=1L||file.exists(args[1])) stop("Supply a new output directory.")
dir.create(args[1],recursive=TRUE)
library(nlrFlow)
if(!requireNamespace("ctsmTMB",quietly=TRUE)) stop("ctsmTMB required.")
set.seed(7005)
builder <- function(m) {
  m$addSystem(dx~theta*(mu-x)*dt+sigma_x*dw)
  m$addObs(y~x); m$setVariance(y~sigma_y^2)
  m$setParameter(theta=c(initial=1,lower=.01,upper=10),mu=1,
    sigma_x=c(initial=.2,lower=.001,upper=2),sigma_y=.1)
  m$setInitialState(list(mean=1,cov=.04)); m
}
rows <- list()
for(case in c("regular","irregular","missing")) {
  t <- if(case=="irregular") c(0,cumsum(runif(100,.1,.4))) else seq(0,20,by=.2)
  x <- numeric(length(t)); x[1] <- rnorm(1,1,.2)
  for(i in 2:length(t)) {a <- exp(-(t[i]-t[i-1])); x[i] <- 1+a*(x[i-1]-1)+rnorm(1,0,.2*sqrt((1-a^2)/2))}
  d <- data.frame(t=t,y=x+rnorm(length(t),0,.1)); if(case=="missing") d$y[seq(8,95,7)] <- NA
  warn <- character(); err <- ""; delta <- NA_real_; status <- "failed"; exact <- NA_real_; native <- NA_real_
  fit <- tryCatch(withCallingHandlers(nl_state_space(builder,d,method="ekf",ode.solver="rk4",ode.timestep=.005,silent=TRUE,control=list(trace=0,iter.max=1000,eval.max=1000)),warning=function(w){warn<<-c(warn,conditionMessage(w));invokeRestart("muffleWarning")}),error=function(e){err<<-conditionMessage(e);NULL})
  if(!is.null(fit)) {
    status <- fit$fit_status$state
    tryCatch({
      dec <- nl_error_decompose(fit,"sigma_x","sigma_y",fixed_parameters=c(sigma_y=.1))
      b <- fit$fit$par.fixed
      ref <- nlrFlow:::.nl_ss_ou_reference(t,d$y,b[["theta"]],1,b[["sigma_x"]],.1,1,.04)
      exact <- -sum(ref$loglik,na.rm=TRUE); native <- fit$fit$nll; delta <- native-exact
      write.csv(ref,file.path(args[1],paste0(case,"-exact.csv")),row.names=FALSE)
      write.csv(dec$parameter_table,file.path(args[1],paste0(case,"-parameters.csv")),row.names=FALSE)
      saveRDS(fit,file.path(args[1],paste0(case,".rds")))
    },error=function(e){err<<-conditionMessage(e)})
  }
  # Conservative gate: investigate discrepancies, including conventions for the first observation.
  rows[[length(rows)+1L]] <- data.frame(case=case,status=status,native_nll=native,exact_nll=exact,difference=delta,within_tolerance=is.finite(delta)&&abs(delta)<=.05,warning=paste(warn,collapse=" | "),error=err)
}
z <- do.call(rbind,rows); write.csv(z,file.path(args[1],"attempts.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(args[1],"environment.txt"))
if(any(z$status!="converged")||!all(z$within_tolerance)||any(nzchar(z$error))||any(nzchar(z$warning))) quit(status=1L)
