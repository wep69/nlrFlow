#!/usr/bin/env Rscript
# Fail-closed source validation. Does not modify documentation or source.
# Rscript tools/validate_release.R [source_dir] [core|full] [output_dir]
main <- function() {
  args <- commandArgs(trailingOnly = TRUE)
  pkg <- normalizePath(if (length(args) >= 1L) args[1] else getwd(), mustWork = TRUE)
  profile <- if (length(args) >= 2L) match.arg(args[2], c("core", "full")) else "core"
  out <- if (length(args) >= 3L) args[3] else tempfile("nlrflow-validation-", tmpdir=dirname(pkg))
  if (file.exists(out)) stop("Use a new output directory to avoid stale check results.")
  if (!dir.create(out, recursive=TRUE)) stop("Cannot create output directory.")
  out <- normalizePath(out, mustWork=TRUE)
  desc <- read.dcf(file.path(pkg, "DESCRIPTION"))
  stopifnot(desc[1,"Package"] == "nlrFlow")
  version <- desc[1,"Version"]
  writeLines(c(paste("profile:",profile),paste("version:",version),capture.output(sessionInfo())),file.path(out,"environment.txt"))
  statusfile <- file.path(out,"steps.tsv")
  writeLines("step\tstatus\texit_code",statusfile)
  record <- function(step,state,code) cat(step,state,code,sep="\t",file=statusfile,append=TRUE)
  mark <- function(step,state,code) {record(step,state,code);cat("\n",file=statusfile,append=TRUE)}
  run <- function(step,args) {
    logfile <- file.path(out,paste0(step,".log"))
    code <- system2(file.path(R.home("bin"),if (.Platform$OS.type=="windows") "R.exe" else "R"),args,stdout=logfile,stderr=logfile)
    if (!is.numeric(code) || length(code)!=1L || is.na(code)) code <- 1L
    mark(step,if(code==0L) "PROCESS_OK" else "FAILED",code)
    if(code!=0L) stop(step," failed; see ",logfile)
  }
  # Core tests include minpack.lm. Missing optional dependencies may cause
  # explicit skips, which are not certification. Full requires all Suggests.
  req <- c("testthat","minpack.lm","magrittr","digest")
  if(profile=="full") {
    suggests <- if("Suggests" %in% colnames(desc)) desc[1,"Suggests"] else ""
    req <- unique(c(req,trimws(gsub("\\s*\\([^)]*\\)","",strsplit(suggests,",",fixed=TRUE)[[1]]))))
  }
  req <- req[nzchar(req)]
  absent <- req[!vapply(req,requireNamespace,quietly=TRUE,FUN.VALUE=logical(1))]
  if(length(absent)) {mark("dependencies","FAILED",1L);stop("Missing packages: ",paste(absent,collapse=", "))}
  mark("dependencies","PASS",0L)
  files <- c(list.files(file.path(pkg,"R"),pattern="\\.R$",full.names=TRUE),list.files(file.path(pkg,"tests"),pattern="\\.R$",full.names=TRUE,recursive=TRUE))
  for(f in files) tryCatch(parse(file=f),error=function(e) {mark("parse","FAILED",1L);stop(f,": ",conditionMessage(e))})
  mark("parse","PASS",0L)
  old <- getwd(); on.exit(setwd(old),add=TRUE);setwd(out)
  Sys.setenv(`_R_CHECK_FORCE_SUGGESTS_`=if(profile=="full") "true" else "false")
  run("build",c("CMD","build",if(profile=="core") "--no-build-vignettes",shQuote(pkg)))
  tarball <- file.path(out,paste0("nlrFlow_",version,".tar.gz"))
  if(!file.exists(tarball)) stop("Build returned without the expected tarball.")
  run("check",c("CMD","check","--as-cran",if(profile=="core") c("--no-manual","--ignore-vignettes"),shQuote(tarball)))
  checklog <- file.path(out,"nlrFlow.Rcheck","00check.log")
  if(!file.exists(checklog)) stop("Missing check log.")
  lines <- readLines(checklog,warn=FALSE)
  if(any(grepl("^Status: OK\\s*$",lines))) {
    mark("check_log","PASS",0L)
  } else {
    mark("check_log","REVIEW_OR_FAIL",1L)
    stop("Check did not end with Status: OK; review errors, warnings and notes.")
  }
  cat("Profile passed the configured build/check gate: ",profile,"\n",sep="")
  cat("Inspect test logs for skips; optional backends, scientific coverage and full vignette examples require separate evidence.\n")
  cat("Logs: ",out,"\n",sep="")
  0L
}
status <- tryCatch(main(),error=function(e) {message(conditionMessage(e));1L})
quit(save = "no", status = status)
