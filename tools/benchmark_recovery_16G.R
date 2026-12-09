# Run after isolated installation; all starts and failures retained. Not an acceptance certificate.
a <- commandArgs(TRUE); stopifnot(length(a)==1L,!file.exists(a[1]))
stopifnot(as.character(utils::packageVersion("nlrFlow"))=="0.12.0.9037")
dir.create(a[1],recursive=TRUE)
root <- system.file("benchmarks/15L",package="nlrFlow"); stopifnot(nzchar(root))
read <- function(f) read.csv(file.path(root,f),stringsAsFactors=FALSE)
cases <- read("nist_cases.csv"); data <- read("nist_observations.csv"); pars <- read("nist_parameters.csv")
starts <- read.csv(system.file("benchmarks/16G/data_starts.csv",package="nlrFlow"),stringsAsFactors=FALSE)
res <- list(); details <- list()
for (i in seq_len(nrow(cases))) {
  c0 <- cases[i,]; id <- c0$case; d <- subset(data,case==id)[,c("x","y")]; p <- subset(pars,case==id)
  for (engine in c("nls","nlsLM")) for (k in sort(unique(starts$start[starts$case==id]))) {
    warn <- character(); msg <- ""; status <- "ERROR"; b <- se <- rep(NA_real_,nrow(p)); rss <- NA_real_; convergence <- FALSE; rank <- NA_integer_
    tryCatch(withCallingHandlers({
      if(engine=="nlsLM"&&!requireNamespace("minpack.lm",quietly=TRUE)) {status <- "MISSING_OPTIONAL"; stop("minpack.lm unavailable")}
      q <- starts[starts$case==id & starts$start==k,];stopifnot(identical(q$parameter,p$parameter),all(is.finite(q$value)))
      start <- as.list(setNames(q$value,q$parameter))
      ctrl <- if(engine=="nls") stats::nls.control(maxiter=500,minFactor=2^-20,tol=1e-8) else minpack.lm::nls.lm.control(maxiter=500,maxfev=10000,ftol=1e-12,ptol=1e-12,gtol=0)
      f <- nlrFlow::nl_fit(stats::as.formula(paste("y~",c0$rhs)),d,start=start,engine=engine,control=ctrl)
      convergence <- identical(f$fit_status$state,"converged")
      cf <- stats::coef(f); b <- as.numeric(cf[p$parameter]); rss <- sum((d$y-as.numeric(stats::predict(f,newdata=d)))^2)
      J <- nlrFlow:::.nl_local_jacobian(f$formula,d,cf,1e-6); rank <- nlrFlow:::.nl_jacobian_geometry(J)$rank
      V <- tryCatch(stats::vcov(f),error=function(e) {msg <<- conditionMessage(e); NULL})
      if(!is.null(V)) se <- sqrt(diag(V))[p$parameter]
      if(id=="Lanczos3") {ord <- order(b[c(2,4,6)]); ix <- as.vector(rbind(2*ord-1,2*ord));b <- b[ix];se <- se[ix]}
      rel <- function(x,y) all(is.finite(x))&&max(abs(x/y-1))<=1e-4
      status <- if(convergence&&rank==nrow(p)&&is.finite(rss)&&abs(rss/c0$rss-1)<=1e-6&&rel(b,p$certified)&&rel(se,p$se)) "MATCH" else "NO_MATCH"
    },warning=function(w) {warn <<- c(warn,conditionMessage(w));invokeRestart("muffleWarning")}),error=function(e) {msg <<- paste(msg,conditionMessage(e))})
    res[[length(res)+1L]] <- data.frame(case=id,engine=engine,start=k,status=status,converged=convergence,rank=rank,rss=rss,message=msg,warnings=paste(warn,collapse=" | "))
    details[[length(details)+1L]] <- data.frame(case=id,engine=engine,start=k,parameter=p$parameter,estimate=b,certified=p$certified,se=se,certified_se=p$se)
  }
}
utils::write.csv(do.call(rbind,res),file.path(a[1],"attempts.csv"),row.names=FALSE)
utils::write.csv(do.call(rbind,details),file.path(a[1],"parameters.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(a[1],"sessionInfo.txt"))
tab<-do.call(rbind,res); selected<-list()
# Select by RSS among converged, full-rank candidates, not by known reference.
for(i in seq_len(nrow(cases))) for(engine in c("nls","nlsLM")) {
  id<-cases$case[i]; z<-tab[tab$case==id & tab$engine==engine & tab$converged & !is.na(tab$rank) & tab$rank==cases$p[i] & is.finite(tab$rss),,drop=FALSE]
  if(nrow(z)) selected[[length(selected)+1L]]<-z[which.min(z$rss),,drop=FALSE]
}
sel<-if(length(selected)) do.call(rbind,selected) else tab[FALSE,]
write.csv(sel,file.path(a[1],"selected.csv"),row.names=FALSE);print(tab);print(sel)
if(nrow(sel)!=2*nrow(cases)||any(sel$status!="MATCH"))quit(status=1L)
