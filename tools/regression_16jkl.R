# Native diagnostic, not executed in the authoring environment.
a <- commandArgs(TRUE)

# Identity of the active round. The expected version is supplied by the frozen
# external validation kit (validate_local.py pins version and SHA-256 of the
# source tarball). There is deliberately no local default: a driver can never
# certify itself.
.nl_expected_version <- function() {
  v <- Sys.getenv("NLRFLOW_EXPECTED_VERSION", "")
  if (!nzchar(v)) stop("NLRFLOW_EXPECTED_VERSION is not set: identity must come from the frozen external record.", call. = FALSE)
  v
}
stopifnot(identical(as.character(utils::packageVersion("nlrFlow")), .nl_expected_version()))
stopifnot(length(a)==1L, !file.exists(a[1]))
stopifnot(identical(as.character(utils::packageVersion("nlrFlow")), .nl_expected_version()))
dir.create(a[1],recursive=TRUE)
m <- getFromNamespace('.nl_legacy_error_metrics','nlrFlow')
cases <- list(
  list(id='integer_overflow',obs=c(2147483647L,0L),pred=c(-2147483647L,0L),target=c(RMSE=4294967294/sqrt(2),MAE=2147483647)),
  list(id='ordinary_integer',obs=c(3L,4L),pred=c(0L,0L),target=c(RMSE=sqrt(12.5),MAE=3.5)),
  list(id='missing_pair',obs=c(NA_integer_,4L),pred=c(0L,0L),target=c(RMSE=4,MAE=4)),
  list(id='large_double',obs=c(1e200,-1e200),pred=c(0,0),target=c(RMSE=1e200,MAE=1e200)))
res <- lapply(cases,function(z){
  warnings <- character(); err <- ''
  ans <- tryCatch(withCallingHandlers(m(z$obs,z$pred),warning=function(w){warnings <<- c(warnings,conditionMessage(w));invokeRestart('muffleWarning')}),error=function(e){err <<- conditionMessage(e);c(RMSE=NA_real_,MAE=NA_real_)})
  data.frame(case=z$id,RMSE=ans[['RMSE']],MAE=ans[['MAE']],expected_RMSE=z$target[['RMSE']],expected_MAE=z$target[['MAE']],pass=isTRUE(all.equal(ans,z$target,tolerance=1e-12))&&!length(warnings)&&!nzchar(err),warnings=paste(warnings,collapse=' | '),error=err)
})
r <- do.call(rbind,res); utils::write.csv(r,file.path(a[1],'metrics_regression.csv'),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(a[1],'sessionInfo.txt'))
print(r);quit(save='no',status=if(all(r$pass))0L else 1L)
