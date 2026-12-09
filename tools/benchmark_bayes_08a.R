# Optional native Stan replay; requires installed nlrFlow, brms and working backend.
# Run Rscript tools/benchmark_bayes_08a.R OUTPUT_DIR [cmdstanr|rstan]
args <- commandArgs(trailingOnly=TRUE)
if(!length(args)) stop("Supply output directory")
out <- args[1]; dir.create(out,recursive=TRUE,showWarnings=FALSE)
backend <- if(length(args)>1) args[2] else "cmdstanr"
library(nlrFlow)
d <- utils::read.csv(system.file("metadata/bayes_08A/08A_conjugate_fixtures.csv",package="nlrFlow"))
rows <- list()
for(nm in unique(d$case)) {
  a <- d[d$case==nm,]; warn <- character()
  fit <- tryCatch(withCallingHandlers({
    p <- c(brms::set_prior(sprintf("normal(%s,%s)",a$prior_mean[1],a$prior_sd[1]),class="b",coef="Intercept"),
           brms::set_prior(sprintf("constant(%s)",a$sigma[1]),class="sigma"))
    nl_bayes(y~0+Intercept,a,p,backend=backend,chains=4,iter=2000,seed=801,refresh=0)
  },warning=function(w) warn <<- c(warn,conditionMessage(w))),error=function(e)e)
  saveRDS(fit,file.path(out,paste0(nm,"_fit.rds")))
  if(inherits(fit,"error")) {
    rows[[nm]] <- data.frame(case=nm,mean=NA_real_,variance=NA_real_,expected_mean=a$posterior_mean[1],expected_variance=a$posterior_variance[1],status="ERROR",detail=conditionMessage(fit))
  } else {
    z <- as.matrix(fit$fit)[,"b_Intercept"]
    rows[[nm]] <- data.frame(case=nm,mean=mean(z),variance=stats::var(z),expected_mean=a$posterior_mean[1],expected_variance=a$posterior_variance[1],status="RETURNED_NOT_CERTIFIED",detail=paste(warn,collapse="; "))
    saveRDS(fit$metadata$prior_audit,file.path(out,paste0(nm,"_audit.rds")))
  }
}
utils::write.csv(do.call(rbind,rows),file.path(out,"conjugate_replay.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(out,"sessionInfo.txt"))
if(any(vapply(rows,function(x) x$status=="ERROR",logical(1)))) quit(status=1)
