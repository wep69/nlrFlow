# From the extracted package root after installing the exact snapshot.
# Default rendering executes enabled chunks only; --contrast runs all V45 code
# sequentially in an isolated process, including the disabled fitting examples.
# --sciml extracts V47 including the disabled rejection exercise (synthetic fixture only).
args <- commandArgs(trailingOnly=TRUE)
stopifnot(as.character(utils::packageVersion("nlrFlow"))=="0.12.0.9014")
if(length(args)>0L && identical(args[1],"--child")) {
  rmarkdown::render(args[2],output_dir=args[3],envir=new.env(parent=globalenv()),quiet=FALSE)
} else if(length(args)>0L && args[1] %in% c("--contrast","--sciml")) {
  code <- tempfile(fileext=".R")
  input <- if (args[1]=="--contrast") "vignettes/v45-scientific-contrasts.Rmd" else "vignettes/v47-sciml-interpretation.Rmd"
  knitr::purl(input,output=code,documentation=0,quiet=TRUE)
  source(code,local=new.env(parent=globalenv()),echo=TRUE)
} else {
  root <- normalizePath(".",mustWork=TRUE)
  out <- file.path(root,"vignette-validation-12H-R2")
  dir.create(out,showWarnings=FALSE,recursive=TRUE)
  files <- list.files(file.path(root,"vignettes"),pattern="^v(14|15|43|44|45|46|47)-.*\\.Rmd$",full.names=TRUE)
  if(length(args)) files <- files[basename(files) %in% args]
  if(!length(files))stop("No matching vignettes")
  tab <- do.call(rbind,lapply(files,function(f){
    log <- file.path(out,paste0(basename(f),".log"))
    rc <- system2(file.path(R.home("bin"),"Rscript"),c("--vanilla",shQuote(file.path(root,"tools/render_vignettes_12h_r2.R")),"--child",shQuote(f),shQuote(out)),stdout=log,stderr=log)
    data.frame(file=basename(f),exit_code=rc,status=if(rc==0L)"RENDERED" else "FAILED",log=log)
  }))
  write.csv(tab,file.path(out,"render_status.csv"),row.names=FALSE)
  capture.output(sessionInfo(),file=file.path(out,"sessionInfo.txt"))
  print(tab)
  if(any(tab$exit_code!=0L))quit(status=1L)
}
