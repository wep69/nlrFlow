# Run from extracted package root after installing this exact development source.
# Every selected vignette runs in a separate process. Logs are retained even on failure.
args <- commandArgs(trailingOnly=TRUE)
if(length(args)>0L && identical(args[1],"--child")) {
  stopifnot(as.character(utils::packageVersion("nlrFlow"))=="0.12.0.9012")
  rmarkdown::render(args[2], output_dir=args[3], envir=new.env(parent=globalenv()), quiet=FALSE)
} else {
  root <- normalizePath(".",mustWork=TRUE)
  stopifnot(file.exists(file.path(root,"DESCRIPTION")),
            as.character(utils::packageVersion("nlrFlow"))=="0.12.0.9012")
  out <- file.path(root,"vignette-validation-12G-R3")
  dir.create(out,showWarnings=FALSE,recursive=TRUE)
  files <- list.files(file.path(root,"vignettes"),pattern="^v(20|31|32|33|34|35|36|37|38|39|40)-.*\\.Rmd$",full.names=TRUE)
  if(length(args)) files <- files[basename(files) %in% args]
  if(!length(files))stop("No matching vignettes")
  status <- lapply(files,function(f) {
    log <- file.path(out,paste0(basename(f),".log"))
    rc <- system2(file.path(R.home("bin"),"Rscript"),
      c("--vanilla",shQuote(file.path(root,"tools/render_vignettes_12g_r3.R")),"--child",shQuote(f),shQuote(out)),
      stdout=log,stderr=log)
    data.frame(file=basename(f),exit_code=rc,status=if(rc==0L)"RENDERED" else "FAILED",log=log)
  })
  tab <- do.call(rbind,status)
  write.csv(tab,file.path(out,"render_status.csv"),row.names=FALSE)
  capture.output(sessionInfo(),file=file.path(out,"sessionInfo.txt"))
  print(tab)
  if(any(tab$exit_code!=0L))quit(status=1L)
}
