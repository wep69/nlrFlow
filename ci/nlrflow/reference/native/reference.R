# Independent R reference only; not an nlrFlow adapter. Run from 15F root.
args <- commandArgs(TRUE)
if(length(args)!=1L) stop('Usage: Rscript native/reference.R NEW_output_directory')
out <- args[1]; if(dir.exists(out)||file.exists(out))stop('Output already exists')
dir.create(out,recursive=TRUE); options(digits=17)
d <- read.csv('fixtures/points.csv',stringsAsFactors=FALSE)
model <- function(n,b,x){
 if(n=='Lanczos3') {a<-b[c(1,3,5)]; e<-exp(-x*b[c(2,4,6)]); j<-as.vector(rbind(e,-x*a*e)); return(c(sum(a*e),j))}
 if(n=='BoxBOD'){u<--expm1(-b[2]*x);return(c(b[1]*u,u,b[1]*x*exp(-b[2]*x)))}
 if(n=='Rat43'){z<-b[2]-b[3]*x;l<-max(0,z)+log1p(exp(-abs(z)));u<-exp(-l/b[4]);v<-b[1]*u;s<-plogis(z);return(c(v,u,-v*s/b[4],v*s*x/b[4],v*l/b[4]^2))}
 if(n=='Misra1b'){a<-b[2]*x/2;u<--expm1(-2*log1p(a));return(c(b[1]*u,u,b[1]*x/(1+a)^3))}
 stop('Unknown model')
}
rr<-lapply(seq_len(nrow(d)),function(i){r<-d[i,];p<-r$p;b<-as.numeric(unlist(r[paste0('b',seq_len(p))]));v<-model(r$dataset,b,r$x);data.frame(dataset=r$dataset,point=r$point,observation=r$observation,quantity=c('prediction',rep('jacobian',p)),parameter=0:p,actual=v)})
write.csv(do.call(rbind,rr),file.path(out,'actual.csv'),row.names=FALSE)
e<-read.csv('fixtures/ode_checks.csv');g<-abs(e$b-e$a);u<-exp(-e$a*e$t);v<-numeric(nrow(e));k<-g==0;v[k]<-e$a[k]*e$t[k]*u[k];v[!k]<--e$a[!k]*exp(-pmin(e$a[!k],e$b[!k])*e$t[!k])*expm1(-g[!k]*e$t[!k])/g[!k]
write.csv(data.frame(a=e$a,b=e$b,t=e$t,actual_1=u,actual_2=v),file.path(out,'ode.csv'),row.names=FALSE)
z<-read.csv('fixtures/tail_checks.csv')$z;write.csv(data.frame(z=z,actual=pnorm(z,log.p=TRUE)),file.path(out,'tails.csv'),row.names=FALSE)
writeLines(c('Independent R reference; no package test',capture.output(sessionInfo())),file.path(out,'sessionInfo.txt'))
