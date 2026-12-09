#!/usr/bin/env Rscript
# Native replay, not executed in authoring environment. Use same data as Python.
# Rscript tools/benchmark_coverage_05e.R SOURCE OUT [replicates=3] [nls|nlsLM]
args <- commandArgs(TRUE)
if(length(args)<2L) stop('Supply source and new output directory.')
pkg <- normalizePath(args[1],mustWork=TRUE); out <- args[2]
R <- if(length(args)>=3L) as.integer(args[3]) else 3L
engine <- if(length(args)>=4L) match.arg(args[4],c('nls','nlsLM')) else 'nls'
stopifnot(!is.na(R),R>=1L,R<=300L,!file.exists(out)); dir.create(out,recursive=TRUE)
devtools::load_all(pkg,quiet=TRUE)
root <- file.path(pkg,'inst','benchmarks','05E')
d <- read.csv(gzfile(file.path(root,'simulation_data.csv.gz')))
targets <- read.csv(gzfile(file.path(root,'simulation_targets.csv.gz')))
# Convert NaN future targets to NA automatically through read.csv numeric conversion.
results <- list(); fits <- list(); ix <- 0L; fi <- 0L
capture <- function(fun) {
  warnings <- character(); err <- ''
  value <- tryCatch(withCallingHandlers(fun(),warning=function(w) {warnings <<- c(warnings,conditionMessage(w));invokeRestart('muffleWarning')}),error=function(e){err <<- conditionMessage(e);NULL})
  list(value=value,error=err,warnings=paste(warnings,collapse=' | '))
}
record <- function(s,r,cv,target,ans,truth,fit_error='') {
  ix <<- ix+1L; status <- 'ok'; hit <- width <- NA_real_; detail <- ans$error
  if(nzchar(fit_error)) {status <- 'fit_failure'; detail <- fit_error}
  else if(is.null(ans$value)) status <- 'interval_failure'
  else {
    v <- ans$value
    if(!is.matrix(v)||ncol(v)!=2L||nrow(v)!=length(truth)||any(!is.finite(v))||any(v[,1]>v[,2])) status <- 'invalid_interval'
    else {hit <- as.integer(all(v[,1]<=truth & truth<=v[,2]));width <- mean(v[,2]-v[,1])}
  }
  results[[ix]] <<- data.frame(scenario=s,rep=r,covariance=cv,target=target,status=status,covered=hit,width=width,detail=detail,warnings=ans$warnings)
}
for(s in unique(d$scenario)) for(r in seq_len(R)) {
  dat <- d[d$scenario==s & d$rep==r,,drop=FALSE]; z <- targets[targets$scenario==s & targets$rep==r,,drop=FALSE]
  stopifnot(nrow(dat)>0,nrow(z)==9L); weighted <- s=='weighted60'; clustered <- s=='cluster60'; prof <- s %in% c('iid30','iid100','weighted60','weak30')
  call <- list(data=dat,model='michaelis_menten',response='y',predictor='x',engine=engine,start=list(Vmax=8,Km=2))
  if(weighted) call$weights <- dat$w
  fit <- capture(function() do.call(nl_fit,call)); obj <- fit$value; fit_error <- fit$error
  if(is.null(obj) && !nzchar(fit_error)) fit_error <- 'native fit returned NULL'
  if(!is.null(obj) && !identical(obj$fit_status$state,'converged')) fit_error <- 'native fit not verified converged'
  b <- if(is.null(obj)) c(Vmax=NA_real_,Km=NA_real_) else tryCatch(coef(obj),error=function(e)c(Vmax=NA_real_,Km=NA_real_))
  fi <- fi+1L; fits[[fi]] <- data.frame(scenario=s,rep=r,status=if(nzchar(fit_error)) 'fit_failure' else 'returned_converged',Vmax=unname(b['Vmax']),Km=unname(b['Km']),detail=fit_error,warnings=fit$warnings)
  attempt <- function(cv,target,truth,fun) {
    a <- if(nzchar(fit_error)) list(value=NULL,error='',warnings='') else capture(fun)
    record(s,r,cv,target,a,truth,fit_error)
  }
  limits <- function(v) as.matrix(v[,c('.lower','.upper'),drop=FALSE])
  cvtypes <- if(clustered) c('model','HC0','HC1','HC2','HC3','CR0','CR1') else c('model','HC0','HC1','HC2','HC3')
  for(cv in cvtypes) {
    cl <- if(cv %in% c('CR0','CR1')) 'cluster' else NULL
    attempt(cv,'wald_Km',3,function(){a <- nl_confint(obj,covariance=cv,cluster=cl);as.matrix(a[a$parameter=='Km',c('lower','upper'),drop=FALSE])})
    attempt(cv,'mean_mid',z$truth[5],function() limits(nl_predict(obj,newdata=z[5,'x',drop=FALSE],interval='confidence',method='delta',covariance=cv,cluster=cl)))
    attempt(cv,'mean_grid_bonferroni',z$truth,function() limits(nl_predict(obj,newdata=z['x'],interval='confidence',method='delta',covariance=cv,cluster=cl,band='simultaneous',simultaneous_method='bonferroni')))
  }
  attempt('model','mean_grid_scheffe',z$truth,function() limits(nl_predict(obj,newdata=z['x'],interval='confidence',method='delta',band='simultaneous',simultaneous_method='scheffe')))
  if(!clustered) attempt('HC3','prediction_mid_oracle',z$future_y[5],function() limits(nl_predict(obj,newdata=z[5,'x',drop=FALSE],interval='prediction',method='delta',covariance='HC3',new_variance=z$future_variance[5])))
  if(prof) {
    attempt('model','prediction_mid',z$future_y[5],function() limits(nl_predict(obj,newdata=z[5,'x',drop=FALSE],interval='prediction',method='delta',error_model=if(weighted)'inverse_variance' else 'auto',prediction_weights=if(weighted)1/z$future_variance[5] else NULL)))
    attempt('model','profile_Km',3,function(){a<-nl_confint(obj,method='profile',profile_grid=list(Km=exp(seq(log(1e-4),log(1e5),length.out=101))));if(!identical(a$status,'interpolated_local_grid_interval'))stop(paste(a$status,collapse=';'));as.matrix(a[,c('lower','upper'),drop=FALSE])})
  }
}
D <- do.call(rbind,results); F <- do.call(rbind,fits)
write.csv(D,file.path(out,'native_interval_attempts.csv'),row.names=FALSE);write.csv(F,file.path(out,'native_fit_attempts.csv'),row.names=FALSE)
summary <- do.call(rbind,lapply(split(D,list(D$scenario,D$covariance,D$target),drop=TRUE),function(a){v<-a[a$status=='ok',,drop=FALSE];n<-nrow(a);k<-nrow(v);h<-sum(v$covered);p<-if(k)h/k else NA_real_;pa<-h/n;data.frame(scenario=a$scenario[1],covariance=a$covariance[1],target=a$target[1],attempted=n,valid=k,failed=n-k,covered=h,coverage_conditional=p,mcse_conditional=sqrt(p*(1-p)/k),coverage_all_attempts=pa,mcse_all_attempts=sqrt(pa*(1-pa)/n),mean_width=if(k)mean(v$width)else NA_real_,median_width=if(k)median(v$width)else NA_real_)}))
write.csv(summary,file.path(out,'native_coverage_summary.csv'),row.names=FALSE);writeLines(c(paste('engine',engine),paste('replicates',R),capture.output(sessionInfo())),file.path(out,'environment.txt'))
