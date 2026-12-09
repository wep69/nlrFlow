a<-commandArgs(TRUE);stopifnot(length(a)==1L,!file.exists(a[1]));dir.create(a[1],recursive=TRUE)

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
stopifnot(identical(as.character(utils::packageVersion("nlrFlow")), .nl_expected_version()));library(nlrFlow)
stopifnot(isTRUE(as.logical(nl_sciml_available(check_packages=TRUE))))
# Zero-scale reproduces the original mechanistic fixture; nonzero is a distinct active network smoke, not a learning certificate.
d<-data.frame(t=0:7,y=10/(1+9*exp(-.3*(0:7))),soil_water_rel=1)
result<-list()
for (s in c(0,.1)) {
 err<-''; pass<-tryCatch({f<-nl_ude(d,'t','y','soil_water_rel',template='fruit_growth',known_parameters=c(r=.3,K=10),neural_scale=s,hidden=2,maxiters=10,refine=FALSE,validation_after=4,future_covariates_known=TRUE,seed=17,output_dir=a[1]);stopifnot(all(is.finite(f$predictions$y_predicted))); if(s==0)stopifnot(max(abs(f$predictions$y_predicted-d$y))<1e-4,all(f$decomposition$neural==0),identical(f$optimizer_status$interpretation[1],'mechanistic_reference_only'));saveRDS(f,file.path(a[1],paste0('ude_',s,'.rds')));TRUE},error=function(e){err<<-conditionMessage(e);FALSE})
 result[[length(result)+1L]]<-data.frame(scale=s,pass=pass,message=err)
}
tab<-do.call(rbind,result);write.csv(tab,file.path(a[1],'smoke.csv'),row.names=FALSE);print(tab);if(!all(tab$pass))quit(status=1L)
