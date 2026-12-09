# Native replay: keep warnings/errors and compare same estimands only.
args <- commandArgs(trailingOnly=TRUE)
if(length(args)!=1L||file.exists(args[1])) stop("Supply a new output directory.")
dir.create(args[1],recursive=TRUE)
if(!requireNamespace("nlrFlow",quietly=TRUE)) stop("Install this snapshot first.")
library(nlrFlow)
set.seed(20261207)
x <- rep(seq(1,30,length.out=30),3)
d <- data.frame(x=x,y=10*x/(5+x)+rnorm(length(x),sd=.1+.03*x))
d$y[seq(1,nrow(d),by=19)] <- d$y[seq(1,nrow(d),by=19)]+5
rows <- list()
for (tau in c(.1,.5,.9)) for (kind in c("native","wrapper")) {
  w <- character(); error <- ""
  fit <- tryCatch(withCallingHandlers(if(kind=="native") quantreg::nlrq(y~a*x/(b+x),d,start=c(a=9,b=4),tau=tau) else nl_quantile(y~a*x/(b+x),d,c(a=9,b=4),tau=tau),warning=function(e) {w<<-c(w,conditionMessage(e));invokeRestart("muffleWarning")}),error=function(e){error<<-conditionMessage(e);NULL})
  pred <- if(is.null(fit)) NULL else tryCatch(as.numeric(predict(fit,newdata=d)),error=function(e){error<<-conditionMessage(e);NULL})
  ok <- !is.null(pred)&&length(pred)==nrow(d)&&all(is.finite(pred))
  u <- if(ok) d$y-pred else NA_real_
  rows[[length(rows)+1L]] <- data.frame(tau=tau,kind=kind,returned=ok,loss=if(ok) sum(pmax(tau*u,(tau-1)*u)) else NA_real_,warning=paste(w,collapse=" | "),error=error,convergence=if(kind=="wrapper"&&!is.null(fit)) fit$fit_status$state else "unknown")
}
a <- do.call(rbind,rows); write.csv(a,file.path(args[1],"attempts.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(args[1],"environment.txt"))
if(!all(a$returned)||any(nzchar(a$warning))||any(nzchar(a$error))) quit(status=1L)
if(any(abs(a$loss[a$kind=="native"]-a$loss[a$kind=="wrapper"])>1e-7)) quit(status=1L)
