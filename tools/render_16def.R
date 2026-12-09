# Execute only from a reviewed disposable source copy. Not run here.
a <- commandArgs(TRUE)
stopifnot(length(a)==2L,a[1]%in%c('html','pdf'),!file.exists(a[2]))
stopifnot(as.character(utils::packageVersion('nlrFlow'))=='0.12.0.9034')
stopifnot(read.dcf('DESCRIPTION')[1,'Version']=='0.12.0.9034',requireNamespace('rmarkdown',quietly=TRUE),requireNamespace('knitr',quietly=TRUE),rmarkdown::pandoc_available())
paths <- sort(list.files('vignettes',pattern='\\.Rmd$',full.names=TRUE));stopifnot(length(paths)==48L)
dir.create(a[2],recursive=TRUE);out <- normalizePath(a[2],mustWork=TRUE)
res <- lapply(paths,function(p){
  warns<-character();err<-''
  ans<-tryCatch(withCallingHandlers({fmt<-if(a[1]=='pdf')rmarkdown::pdf_document(toc=TRUE) else rmarkdown::html_vignette();rmarkdown::render(p,output_format=fmt,output_dir=out,envir=new.env(parent=globalenv()),quiet=TRUE)},warning=function(w){warns<<-c(warns,conditionMessage(w));invokeRestart('muffleWarning')}),error=function(e){err<<-conditionMessage(e);NA_character_})
  data.frame(vignette=basename(p),artifact=as.character(ans),status=if(length(ans)==1L&&!is.na(ans)&&file.exists(ans))'RENDERED_REVIEW_REQUIRED' else 'FAILED',warnings=paste(warns,collapse=' | '),error=err)
})
r<-do.call(rbind,res);utils::write.csv(r,file.path(out,'render_results.csv'),row.names=FALSE);writeLines(capture.output(sessionInfo()),file.path(out,'sessionInfo.txt'))
print(r);quit(save='no',status=if(all(r$status=='RENDERED_REVIEW_REQUIRED'))0L else 1L)
