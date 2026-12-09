a <- commandArgs(TRUE); stopifnot(length(a)==2L)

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
lib <- normalizePath(a[1],winslash='/'); stopifnot(identical(normalizePath(find.package('nlrFlow'),winslash='/'),normalizePath(file.path(lib,'nlrFlow'),winslash='/')))
stopifnot(identical(as.character(utils::packageVersion("nlrFlow")), .nl_expected_version()))
# Real absence, not mocking. Refuse contaminated environments.
missing <- c('minpack.lm','robustbase','brms','quantreg','jsonlite','nls.multstart')
if(any(vapply(missing,requireNamespace,logical(1),quietly=TRUE))) stop('Minimal profile contaminated by optional dependencies')
stopifnot(setequal(rownames(utils::installed.packages(lib.loc=lib)),c('magrittr','digest','nlrFlow')))
library(nlrFlow)
d <- data.frame(x=1:12,y=2*(1:12)+sin(1:12)*0.01)
res <- list(); run <- function(name,expr,pattern=NULL){
 msg <- ''; ok <- tryCatch({force(expr);is.null(pattern)},error=function(e){msg<<-conditionMessage(e);!is.null(pattern)&&grepl(pattern,msg,fixed=TRUE)})
 res[[length(res)+1L]] <<- data.frame(case=name,pass=ok,message=msg)
}
run('core_nls',{f<-nl_fit(y~a*x,d,start=list(a=1),engine='nls');stopifnot(all(is.finite(coef(f))),identical(f$fit_status$state,'converged'))})
run('missing_nlsLM',nl_fit(y~a*x,d,start=list(a=1),engine='nlsLM'),'minpack.lm')
run('missing_robustbase',nl_robust(y~a*x,d,list(a=1)),'robustbase')
run('missing_multistart',nl_multistart(y~a*x,d,c(a=.5),c(a=3),iter=5),'nls.multstart')
run('missing_brms',nl_bayes(y~x,d,prior=1),'brms')
run('missing_quantreg',nl_quantile(y~a*x,d,list(a=1)),'quantreg')
run('missing_julia',{stopifnot(!isTRUE(as.logical(nl_sciml_available(julia=basename(tempfile('absent_julia'))))))})
run('dry_run',{z<-nl_ude(data.frame(t=0:7,y=1:8,soil_water_rel=1),'t','y','soil_water_rel',template='fruit_growth',known_parameters=c(r=.3,K=10),dry_run=TRUE);stopifnot(inherits(z,'nlr_sciml_spec'))})
tab<-do.call(rbind,res);write.csv(tab,a[2],row.names=FALSE); print(tab); if(!all(tab$pass))quit(status=1L)
