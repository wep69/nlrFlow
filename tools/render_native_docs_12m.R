# Native acceptance driver, intentionally not executed during static conversion.
a <- commandArgs(trailingOnly=TRUE)
stopifnot(length(a) >= 1L, a[1] %in% c("html", "pdf"))
stopifnot(as.character(utils::packageVersion("nlrFlow")) == "0.12.0.9024")
stopifnot(requireNamespace("rmarkdown", quietly=TRUE),
          requireNamespace("knitr", quietly=TRUE), rmarkdown::pandoc_available())
paths <- sort(list.files("vignettes", pattern="\\.Rmd$", full.names=TRUE))
if (length(a)>1L) paths <- paths[basename(paths) %in% a[-1L]]
stopifnot(length(paths)>0L)
out <- file.path(getwd(), paste0("vignette-validation-12M-", a[1]))
dir.create(out, recursive=TRUE, showWarnings=FALSE)
res <- lapply(paths, function(p) {
  result <- tryCatch({
    fmt <- if (a[1]=="pdf") rmarkdown::pdf_document(toc=TRUE) else rmarkdown::html_vignette()
    rmarkdown::render(p, output_format=fmt, output_dir=out,
                      envir=new.env(parent=globalenv()), quiet=TRUE)
    "PASS"
  }, error=function(e) paste("FAIL",conditionMessage(e)))
  data.frame(vignette=basename(p), result=result)
})
res <- do.call(rbind,res)
write.csv(res,file.path(out,"render_results.csv"),row.names=FALSE)
capture.output(sessionInfo(),file=file.path(out,"sessionInfo.txt"))
print(res)
if(any(res$result!="PASS")) quit(status=1L)
