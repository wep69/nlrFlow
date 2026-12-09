# Native replay of two exact Gaussian pilot datasets. Run from package root.
# Usage: Rscript tools/benchmark_mixed_07b.R output_directory
args <- commandArgs(trailingOnly=TRUE)
if(length(args)!=1L) stop("Supply one separate output directory.")
path <- normalizePath(args[1],mustWork=FALSE)
if(dir.exists(path)&&length(list.files(path,all.files=TRUE,no..=TRUE))) stop("Output directory must be new or empty.")
dir.create(path,recursive=TRUE,showWarnings=FALSE)
if(!requireNamespace("nlrFlow",quietly=TRUE)||!requireNamespace("nlme",quietly=TRUE)) stop("Install nlrFlow and nlme first.")
if(as.character(utils::packageVersion("nlrFlow"))!="0.7.0.9002") stop("Install the matching snapshot.")
d <- read.csv("inst/metadata/mixed_07B/07B_reference_data.csv")
ref <- read.csv("inst/metadata/mixed_07B/07B_ml_attempts.csv")
rows <- list(); k <- 0L
for(s in unique(d$scenario)) {
  dat <- subset(d,scenario==s); dat$group <- factor(dat$group); target <- ref[ref$scenario==s&ref$replicate==1,]
  for(engine in c("nlme","nlrFlow")) {
    k <- k+1L; w <- character()
    row <- tryCatch(withCallingHandlers({
      f <- if(engine=="nlme") nlme::nlme(y~Vmax*x/(Km+x),data=dat,fixed=Vmax+Km~1,random=Vmax~1|group,start=c(7,2),method="ML") else nlrFlow::nl_mixed(y~Vmax*x/(Km+x),data=dat,fixed=Vmax+Km~1,random=Vmax~1|group,start=c(7,2),method="ML")
      native <- if(engine=="nlme") f else f$fit
      b <- nlme::fixef(native); tau <- sqrt(nlme::pdMatrix(native$modelStruct$reStruct[[1]])[1,1])*native$sigma
      status <- if(engine=="nlme") "native return; convergence unverified" else f$fit_status$state
      if(engine=="nlrFlow") {
        cv <- stats::vcov(f,details=TRUE)
        z <- nlrFlow::nl_predict(f,dat,mixed_target="zero")
        m <- nlrFlow::nl_predict(f,dat,mixed_target="marginal",mixed_confirmed=TRUE)
        stopifnot(isTRUE(all.equal(z$.fitted,m$.fitted,tolerance=1e-7)))
      }
      data.frame(scenario=s,engine=engine,status=status,Vmax=unname(b["Vmax"]),Km=unname(b["Km"]),tau=tau,sigma=native$sigma,
                 nll=-as.numeric(stats::logLik(native)),reference_Vmax=target$Vmax,reference_Km=target$Km,reference_tau=target$tau,reference_sigma=target$sigma,reference_nll=target$nll,message="")
    },warning=function(e) w <<- c(w,conditionMessage(e))),error=function(e) data.frame(scenario=s,engine=engine,status="failed",Vmax=NA_real_,Km=NA_real_,tau=NA_real_,sigma=NA_real_,nll=NA_real_,reference_Vmax=target$Vmax,reference_Km=target$Km,reference_tau=target$tau,reference_sigma=target$sigma,reference_nll=target$nll,message=conditionMessage(e)))
    row$warnings <- paste(w,collapse="; "); rows[[k]] <- row
  }
}
out <- do.call(rbind,rows); utils::write.csv(out,file.path(path,"native_mixed_replay.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(path,"sessionInfo.txt"))
print(out)
if(any(out$status=="failed")||any(nzchar(out$warnings))) quit(save="no",status=1L)
