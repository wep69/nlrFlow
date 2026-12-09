# Run from an extracted 12J source root after installing the exact package.
stopifnot(as.character(utils::packageVersion("nlrFlow")) == "0.12.0.9016")
if(!requireNamespace("rmarkdown",quietly=TRUE)) stop("Install rmarkdown")
if(!requireNamespace("knitr",quietly=TRUE)) stop("Install knitr")
if(!rmarkdown::pandoc_available()) stop("Pandoc unavailable")
out <- file.path(normalizePath(".",mustWork=TRUE),"vignette-validation-12J")
dir.create(out,showWarnings=FALSE,recursive=TRUE)
inputs <- c(EN="vignettes/v42-getting-started-tutorial.Rmd",
            PT="vignettes/v42-getting-started-tutorial-pt.Rmd")
results <- lapply(names(inputs),function(lang){
  tryCatch({
    path <- rmarkdown::render(inputs[[lang]],output_dir=out,
                    envir=new.env(parent=globalenv()),quiet=FALSE)
    data.frame(language=lang,status="RENDERED",file=path,error="")
  },error=function(e) data.frame(language=lang,status="FAILED",file="",error=conditionMessage(e)))
})
res <- do.call(rbind,results)
write.csv(res,file.path(out,"render_status.csv"),row.names=FALSE)
capture.output(sessionInfo(),file=file.path(out,"sessionInfo.txt"))
print(res)
if(any(res$status!="RENDERED")) quit(status=1L)
# This does not execute eval=FALSE chunks or render the remaining 46 vignettes.
