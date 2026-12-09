# Execute only from a reviewed disposable source copy. Not run here.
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
stopifnot(length(a)==2L,a[1]%in%c('html','pdf'),!file.exists(a[2]))
stopifnot(identical(as.character(utils::packageVersion("nlrFlow")), .nl_expected_version()))
stopifnot(identical(read.dcf('DESCRIPTION')[1,'Version'][[1]], .nl_expected_version()),requireNamespace('rmarkdown',quietly=TRUE),requireNamespace('knitr',quietly=TRUE),rmarkdown::pandoc_available())
paths <- sort(list.files('vignettes',pattern='\\.Rmd$',full.names=TRUE));stopifnot(length(paths)==48L)
dir.create(a[2],recursive=TRUE);out <- normalizePath(a[2],mustWork=TRUE)
# 16M-03: the vignettes embed 'figures/<name>.png' by a path relative to the
# vignette source.  LaTeX resolves graphics relative to the .tex file, which
# lives in the external output directory, so the same assets must exist there.
# Inside R CMD build the working directory is the vignettes directory and the
# relative path already resolves; this only repairs out-of-tree rendering.
figdir <- file.path('vignettes','figures')
if (dir.exists(figdir)) {
  dir.create(file.path(out,'figures'),showWarnings=FALSE)
  assets <- list.files(figdir,full.names=TRUE)
  stopifnot(length(assets)>0L,
            all(file.copy(assets,file.path(out,'figures',basename(assets)),overwrite=TRUE)))
}
res <- lapply(paths,function(p){
  warns<-character();err<-''
  ans<-tryCatch(withCallingHandlers({fmt<-if(a[1]=='pdf')rmarkdown::pdf_document(toc=TRUE) else rmarkdown::html_vignette();rmarkdown::render(p,output_format=fmt,output_dir=out,envir=new.env(parent=globalenv()),quiet=TRUE)},warning=function(w){warns<<-c(warns,conditionMessage(w));invokeRestart('muffleWarning')}),error=function(e){err<<-conditionMessage(e);NA_character_})
  data.frame(vignette=basename(p),artifact=as.character(ans),status=if(length(ans)==1L&&!is.na(ans)&&file.exists(ans))'RENDERED_REVIEW_REQUIRED' else 'FAILED',warnings=paste(warns,collapse=' | '),error=err)
})
r<-do.call(rbind,res);utils::write.csv(r,file.path(out,'render_results.csv'),row.names=FALSE);writeLines(capture.output(sessionInfo()),file.path(out,'sessionInfo.txt'))
print(r);quit(save='no',status=if(all(r$status=='RENDERED_REVIEW_REQUIRED'))0L else 1L)
