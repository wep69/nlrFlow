#!/usr/bin/env Rscript
# Run against installed nlrFlow 0.5.0; results are written to a fresh directory.
# Usage: Rscript benchmark_04e.R <new_output_directory>
args <- commandArgs(TRUE)
if(length(args)!=1L || file.exists(args[1])) stop('Supply a fresh output directory.')
dir.create(args[1],recursive=TRUE); out <- normalizePath(args[1],mustWork=TRUE)
if(!requireNamespace('nlrFlow',quietly=TRUE)) stop('Install nlrFlow 0.5.0 first.')
if(as.character(utils::packageVersion('nlrFlow'))!='0.5.0') stop('Expected nlrFlow 0.5.0.')
root <- system.file('benchmarks','04E',package='nlrFlow',mustWork=TRUE)
read <- function(x) utils::read.csv(file.path(root,x),stringsAsFactors=FALSE,na.strings=c('','NA'))
cases <- read('nist_cases.csv'); obs <- read('nist_observations.csv'); params <- read('nist_parameters.csv')
syn <- read('synthetic_observations.csv'); sr <- read('04E_synthetic_reference.csv')
stopifnot(nrow(cases)==6,nrow(obs)==93,all(cases$n-cases$p==cases$df))
writeLines(c(capture.output(sessionInfo()),sapply(c('nlrFlow','minpack.lm','nlraa','drc','soiltestcorr'),function(p) paste(p,if(requireNamespace(p,quietly=TRUE)) as.character(utils::packageVersion(p)) else 'NOT INSTALLED'))),file.path(out,'environment.txt'))
records <- list(); coefficients <- list(); estimates <- list(); searches <- list()
rel <- function(a,b) if(length(a)!=length(b)||any(!is.finite(c(a,b)))) NA_real_ else max(abs(a-b)/pmax(abs(b),1e-300))
# Conversions from original NIST to registry parameterization and back.
forward <- function(id,b) switch(id,Misra1d=c(Vmax=b[1],Km=1/b[2]),Rat42=c(Asym=b[1],xmid=b[2]/b[3],scal=1/b[3]),Rat43=c(Asym=b[1],xmid=b[2]/b[3],scal=1/b[3],nu=b[4]))
backward <- function(id,p) switch(id,Misra1d=c(p[1],1/p[2]),Rat42=c(p[1],p[2]/p[3],1/p[3]),Rat43=c(p[1],p[2]/p[3],1/p[3],p[4]))
backjac <- function(id,p) {
 if(id=='Misra1d') return(diag(c(1,-1/p[2]^2)))
 J<-diag(length(p)); J[2,2]<-1/p[3];J[2,3]<- -p[2]/p[3]^2; J[3,3]<- -1/p[3]^2;J
}
extract <- function(f,d,id=NULL,registered=FALSE) {
 native <- if(inherits(f,'nlrfit')) f$fit else f
 state <- if(inherits(f,'nlrfit')) f$fit_status$state else if(isTRUE(native$convInfo$isConv)) 'converged' else 'nonconverged'
 p <- stats::coef(f); V <- tryCatch(stats::vcov(f),error=function(e) matrix(NA_real_,length(p),length(p)))
 yh <- as.numeric(stats::predict(f,newdata=d)); stopifnot(length(yh)==nrow(d),all(is.finite(yh)))
 if(registered) { J<-backjac(id,p);V<-J%*%V%*%t(J); p<-backward(id,p) }
 list(p=unname(p),se=suppressWarnings(sqrt(diag(V))),rss=sum((d$y-yh)^2),state=state,object=f)
}
record <- function(id,method,start,dependency,run,cert,rss,se=NULL,estimand=NULL) {
 w<-character(); t<-proc.time()[3];state<-'ERROR'; z<-NULL;message<-''
 if(!is.null(dependency)&&!requireNamespace(dependency,quietly=TRUE)) {state<-'SKIP_DEPENDENCY';message<-dependency}
 else {z<-tryCatch(withCallingHandlers(run(),warning=function(e){w<<-c(w,conditionMessage(e));invokeRestart('muffleWarning')}),error=function(e){message<<-conditionMessage(e);NULL})}
 ce<-re<-see<-ee<-NA_real_; ss<-NA_real_;conv<-'unknown'
 if(!is.null(z)) {
  ss<-z$rss;ce<-rel(z$p,cert);re<-rel(ss,rss);if(!is.null(se)) see<-rel(z$se,se)
  if(!is.null(estimand)) ee<-rel(z$estimand,estimand)
  conv<-z$state
  match<-isTRUE(re<=1e-6&&ce<=1e-4&&(is.null(se)||see<=1e-4)&&(is.null(estimand)||ee<=1e-4))
  state<-if(match&&identical(conv,'converged')) 'MATCH' else if(match&&identical(conv,'unknown')) 'AGREEMENT_CONVERGENCE_UNKNOWN' else 'MISMATCH'
  for(i in seq_along(cert)) coefficients[[length(coefficients)+1L]]<<-data.frame(case=id,method=method,start=start,parameter=i,estimate=z$p[i],reference=cert[i],se=if(length(z$se)==length(cert)) z$se[i] else NA_real_,reference_se=if(is.null(se)) NA_real_ else se[i])
  if(!is.null(estimand)) estimates[[length(estimates)+1L]]<<-data.frame(case=id,method=method,start=start,estimate=z$estimand,reference=estimand)
 }
 records[[length(records)+1L]]<<-data.frame(case=id,method=method,start=start,status=state,convergence=conv,rss=ss,rss_relative_error=re,coefficient_relative_error=ce,se_relative_error=see,estimand_relative_error=ee,elapsed_seconds=unname(proc.time()[3]-t),warnings=paste(w,collapse=' | '),message=message)
 invisible(z)
}
fit_registered <- function(d,model,st,engine) nlrFlow::nl_fit(data=d,model=model,response='y',predictor='x',start=as.list(st),engine=engine)
for(i in seq_len(nrow(cases))) {
 c0<-cases[i,];id<-c0$case;d<-obs[obs$case==id,c('x','y')];rownames(d)<-NULL
 p0<-params[params$case==id,];b<-p0$certified;se<-p0$certified_se
 f<-stats::as.formula(paste('y ~',c0$rhs),env=baseenv())
 for(s in c('start1','start2')) {
  st<-as.list(stats::setNames(p0[[s]],p0$parameter))
  for(engine in c('nls','nlsLM')) {
   dep<-if(engine=='nlsLM') 'minpack.lm' else NULL
   record(id,paste0('direct_',engine),s,dep,function(){
    m<-if(engine=='nls') stats::nls(f,d,start=st,control=stats::nls.control(maxiter=500,warnOnly=TRUE)) else minpack.lm::nlsLM(f,d,start=st,control=minpack.lm::nls.lm.control(maxiter=500))
    extract(m,d)
   },b,c0$rss,se)
   record(id,paste0('nlrFlow_formula_',engine),s,dep,function(){
    ctl<-if(engine=='nls') stats::nls.control(maxiter=500,warnOnly=TRUE) else minpack.lm::nls.lm.control(maxiter=500)
    m<-nlrFlow::nl_fit(formula=f,data=d,start=st,engine=engine,control=ctl);extract(m,d)
   },b,c0$rss,se)
   if(!is.na(c0$registered)) record(id,paste0('nlrFlow_registry_',engine),s,dep,function(){m<-fit_registered(d,c0$registered,forward(id,unlist(st,use.names=FALSE)),engine);extract(m,d,id,TRUE)},b,c0$rss,se)
  }
 }
 if(!is.na(c0$registered)) for(strategy in c('heuristic','adaptive','random','lhs','grid','varpro')) for(engine in c('nls','nlsLM')) {
  dep<-if(engine=='nlsLM') 'minpack.lm' else NULL
  record(id,paste0('nlrFlow_search_',engine),strategy,dep,function(){
   ctl<-if(strategy=='heuristic') list() else if(strategy=='grid') list(iter=3,seed=42) else list(iter=if(strategy=='adaptive') 1 else 24,seed=42)
   z<-nlrFlow::nl_start(d,'y','x',c0$registered,strategy=strategy,control=ctl,diagnostics=TRUE)
   searches[[length(searches)+1L]]<<-list(case=id,engine=engine,strategy=strategy,search=z)
   m<-fit_registered(d,c0$registered,z$start,engine);extract(m,d,id,TRUE)
  },b,c0$rss,se)
 }
}
# External comparators on equivalent unconstrained synthetic models. Reference estimates are numerical, not NIST certified.
d<-syn[syn$case=='plateau',c('x','y')];rownames(d)<-NULL;r<-sr[sr$case=='plateau',];b<-as.numeric(unlist(r[c('p1','p2','p3')],use.names=FALSE));st<-stats::setNames(c(49,1,30),c('intercept','slope','breakpoint'))
for(engine in c('nls','nlsLM')) record('plateau',paste0('nlrFlow_',engine),'fixed',if(engine=='nlsLM') 'minpack.lm' else NULL,function(){m<-fit_registered(d,'linear_plateau',st,engine);z<-extract(m,d);a<-nlrFlow::nl_derive(m,quantities='plateau');z$estimand<-a$summary$estimate[match('plateau_x',a$summary$quantity)];z},b,r$rss,estimand=r$estimand)
record('plateau','nlraa_SSlinp','self_start','nlraa',function(){m<-stats::nls(y~nlraa::SSlinp(x,a,b,xs),data=d,control=stats::nls.control(maxiter=500));z<-extract(m,d);z$estimand<-z$p[3];z},b,r$rss,estimand=r$estimand)
record('plateau','soiltestcorr_linear_plateau','self_start','soiltestcorr',function(){a<-soiltestcorr::linear_plateau(stv=d$x,ry=d$y,tidy=TRUE);p<-as.numeric(unlist(a[1,c('intercept','slope','CSTV')],use.names=FALSE));list(p=p,se=NULL,rss=sum((d$y-p[1]-p[2]*pmin(d$x,p[3]))^2),state='unknown',estimand=p[3])},b,r$rss,estimand=r$estimand)
d<-syn[syn$case=='dose_response',c('x','y')];rownames(d)<-NULL;r<-sr[sr$case=='dose_response',];b<-as.numeric(unlist(r[c('p1','p2','p3','p4')],use.names=FALSE));st<-stats::setNames(c(10,90,3,1.7),c('bottom','top','EC50','slope'))
for(engine in c('nls','nlsLM')) record('dose_response',paste0('nlrFlow_',engine),'fixed',if(engine=='nlsLM') 'minpack.lm' else NULL,function(){m<-fit_registered(d,'log_logistic4',st,engine);z<-extract(m,d);a<-nlrFlow::nl_derive(m,quantities='ED50');z$estimand<-a$summary$estimate[match('ED50',a$summary$quantity)];z},b,r$rss,estimand=r$estimand)
record('dose_response','drc_LL4','fixed','drc',function(){m<-drc::drm(y~x,data=d,fct=drc::LL.4(),start=c(1.7,10,90,3));p<-unname(stats::coef(m))[c(2,3,4,1)];ed<-as.numeric(drc::ED(m,50,interval='none',display=FALSE)[1,1]);list(p=p,se=NULL,rss=sum((d$y-as.numeric(stats::predict(m,newdata=d)))^2),state='unknown',estimand=ed)},b,r$rss,estimand=r$estimand)
write <- function(x,n) if(length(x)) utils::write.csv(do.call(rbind,x),file.path(out,n),row.names=FALSE)
write(records,'attempts.csv');write(coefficients,'coefficients.csv');write(estimates,'estimands.csv');saveRDS(searches,file.path(out,'search_reports.rds'))
res<-do.call(rbind,records);print(with(res,table(method,status)));writeLines(c('RUN COMPLETED; inspect MATCH, MISMATCH, ERROR, SKIP_DEPENDENCY and AGREEMENT_CONVERGENCE_UNKNOWN individually.','No overall scientific certification is implied.','Near-start gate: each NIST explicit formula / engine must match in both wrapper and direct calls.','Search attempts and external comparators are exploratory.'),file.path(out,'interpretation.txt'))
required<-res[res$start=='start2' & grepl('^(direct_|nlrFlow_formula_)',res$method),]
stopifnot(nrow(required)==24L,all(required$status=='MATCH'))
