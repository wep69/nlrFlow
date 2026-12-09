# Run from the extracted snapshot root, after installing the exact version.
stopifnot(as.character(utils::packageVersion("nlrFlow")) == "0.12.0.9015")
if(!requireNamespace("rmarkdown",quietly=TRUE)) stop("Install rmarkdown")
if(!requireNamespace("knitr",quietly=TRUE)) stop("Install knitr")
if(!rmarkdown::pandoc_available()) stop("Pandoc unavailable")
out <- normalizePath(".",mustWork=TRUE)
out <- file.path(out,"vignette-validation-12I")
dir.create(out,showWarnings=FALSE,recursive=TRUE)
# Disabled labs remain disabled. Do not source all purled chunks blindly.
res <- tryCatch({
  path <- rmarkdown::render("vignettes/v42-getting-started-tutorial.Rmd",output_dir=out,
                   envir=new.env(parent=globalenv()),quiet=FALSE)
  data.frame(status="RENDERED",file=path,error="")
}, error=function(e) data.frame(status="FAILED",file="",error=conditionMessage(e)))
write.csv(res,file.path(out,"render_status.csv"),row.names=FALSE)
capture.output(sessionInfo(),file=file.path(out,"sessionInfo.txt"))
print(res)
if(res$status!="RENDERED") quit(status=1L)
