args <- commandArgs(trailingOnly=TRUE)
if(length(args)!=1L||file.exists(args[1])) stop("Supply a new output directory.")
dir.create(args[1],recursive=TRUE)
library(nlrFlow)
set.seed(20261207)
rows <- list()
for (seed in 1:3) {
  set.seed(20261207+seed)
  x <- seq(1,30,length.out=100); y <- 10*x/(5+x)+rnorm(length(x),sd=.4)
  d <- data.frame(x=x,y=y,st=ifelse(y<3,"left",ifelse(y>8.5,"right","none")),lo=8.5,up=3)
  d$y[d$st!="none"] <- NA_real_
  for (kind in c("censored","truncated","eiv")) {
    w <- character(); err <- ""
    fit <- tryCatch(withCallingHandlers(switch(kind,
      censored=nl_censored(y~a*x/(b+x),d,c(a=9,b=4),"st","lo","up",.4),
      truncated=nl_truncated(y~a*x/(b+x),subset(data.frame(x=x,y=y),y>3&y<8.5),c(a=9,b=4),3,8.5,.4),
      eiv=nl_measurement_error(y~a*x/(b+x),data.frame(x=x+rnorm(length(x),sd=.15),y=y),c(a=9,b=4),"x",.15,.4,lower=c(a=.01,b=.01))),
      warning=function(e){w<<-c(w,conditionMessage(e));invokeRestart("muffleWarning")}),error=function(e){err<<-conditionMessage(e);NULL})
    ok <- !is.null(fit) && isTRUE(fit$optimization$convergence==0L) && isTRUE(all.equal(sum(fit$log_likelihood_rows),-fit$optimization$value,tolerance=1e-8))
    rows[[length(rows)+1L]] <- data.frame(seed=seed,method=kind,returned=ok,a=if(ok) fit$coefficients[["a"]] else NA_real_,b=if(ok) fit$coefficients[["b"]] else NA_real_,loglik=if(ok) fit$log_likelihood else NA_real_,warning=paste(w,collapse=" | "),error=err)
    if(!is.null(fit)) saveRDS(fit,file.path(args[1],paste0(kind,"-",seed,".rds")))
  }
}
z <- do.call(rbind,rows); write.csv(z,file.path(args[1],"attempts.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(args[1],"environment.txt"))
if(!all(z$returned)||any(nzchar(z$warning))||any(nzchar(z$error))) quit(status=1L)
