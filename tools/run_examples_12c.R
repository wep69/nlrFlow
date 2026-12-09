# Native example runner. Start from the package source root in a clean R session.
# Rscript --vanilla tools/run_examples_12c.R [--all] [--function=nl_name] [--scenario=1]
# Default excludes dontrun/donttest; --all explicitly opts into native optional backends.
args <- commandArgs(TRUE)
version <- "0.12.0.9003"
if (!requireNamespace("nlrFlow", quietly=TRUE) || as.character(utils::packageVersion("nlrFlow")) != version)
  stop("Install the exact nlrFlow snapshot first: ",version)
root <- normalizePath(".", mustWork=TRUE)
audit_dir <- file.path(root,"inst","metadata","editorial_12C")
output <- file.path(root,"example-validation-12C")
dir.create(output,showWarnings=FALSE)
manifest <- read.csv(file.path(audit_dir,"function_example_audit.csv"), check.names=FALSE, stringsAsFactors=FALSE)
opt <- function(name) {z <- grep(paste0("^--",name,"="),args,value=TRUE); if(length(z)>1L)stop("Duplicate option: ",name); if(length(z))sub(paste0("^--",name,"="),"",z) else NULL}
fn <- opt("function"); scenario <- opt("scenario")
if(!is.null(fn) && !fn %in% manifest[["function"]])stop("Unknown scientific function")
if(!is.null(scenario) && (is.null(fn)||!grepl("^[1-9][0-9]*$",scenario)))stop("--scenario requires --function and a positive integer")
if(!is.null(fn))manifest <- manifest[manifest[["function"]]==fn,,drop=FALSE]
if(!is.null(scenario) && as.numeric(scenario)>manifest$actual_calls[1])stop("Scenario exceeds audited call count")
if(any(!grepl("^--(all$|function=|scenario=)",args)))stop("Unknown argument")
# Child process uses fresh installed package and separate temporary working directory.
child <- tempfile(fileext=".R")
writeLines(c(
  'a <- commandArgs(TRUE); library(nlrFlow); set.seed(20261207)',
  'setwd(tempdir()); path <- a[1]; fn <- a[2]; ix <- as.integer(a[3])',
  'expr <- parse(file=path,keep.source=TRUE)',
  'if(ix>0L) {',
  '  pd <- utils::getParseData(expr); hit <- pd[pd$token=="SYMBOL_FUNCTION_CALL" & pd$text==fn,,drop=FALSE]',
  '  hit <- hit[order(hit$line1,hit$col1),,drop=FALSE]; if(ix>nrow(hit))stop("Native call count differs from lexical inventory")',
  '  l <- hit$line1[ix]; c0 <- hit$col1[ix]; sr <- attr(expr,"srcref")',
  '  at <- which(vapply(sr,function(s) (l>s[1] || (l==s[1] && c0>=s[5])) && (l<s[3] || (l==s[3] && c0<=s[6])),logical(1)))',
  '  if(length(at)!=1L)stop("Cannot locate target expression")',
  '  # Keep preceding prerequisites. They can include earlier target calls; record this explicitly.',
  '  last <- at[1]; if(fn=="nl_lrt" && ix==3L && last<length(expr))last <- last+1L',
  '  expr <- expr[seq_len(last)]',
  '}',
  'e <- new.env(parent=globalenv()); for(i in seq_along(expr)) {',
  '  cat("EXPRESSION ",i,"\\n",sep=""); print(eval(expr[[i]],envir=e))',
  '}',
  'cat("NATIVE_EXECUTION_COMPLETED; scientific diagnostics require separate review\\n")',
  'print(sessionInfo())'), child)
exe <- file.path(R.home("bin"), if(.Platform$OS.type=="windows") "Rscript.exe" else "Rscript")
rows <- vector("list",nrow(manifest))
for(i in seq_len(nrow(manifest))) {
  name <- manifest[["function"]][i]; guarded <- tolower(as.character(manifest$guarded[i]))=="true"
  label <- if(is.null(scenario))"all" else scenario
  log <- file.path(output,paste0(name,"-",label,".log"))
  if(guarded && !"--all" %in% args) {
    status <- "SKIPPED_GUARDED"; code <- NA_integer_; writeLines("Guarded example: opt in with --all; never scored as a pass.",log)
  } else {
    path <- normalizePath(file.path(audit_dir,"example_scripts",paste0(name,".R")),mustWork=TRUE)
    code <- tryCatch(system2(exe,c("--vanilla",shQuote(child),shQuote(path),name,if(is.null(scenario))"0" else scenario),stdout=log,stderr=log,timeout=7200),error=function(e){writeLines(conditionMessage(e),log); 1L})
    status <- if(identical(as.integer(code),0L))"COMPLETED_REVIEW_REQUIRED" else if(identical(as.integer(code),124L))"TIMEOUT" else "FAILED"
  }
  rows[[i]] <- data.frame(function_name=name,scenario=label,guarded=guarded,exit_code=code,status=status,log=log,scientific_acceptance="PENDING")
  cat(name, status,"\n")
}
ledger <- do.call(rbind,rows); utils::write.csv(ledger,file.path(output,paste0("ledger-",if(is.null(fn))"all" else fn,"-",if(is.null(scenario))"all" else scenario,".csv")),row.names=FALSE)
unlink(child)
if(any(ledger$status %in% c("FAILED","TIMEOUT"))) quit(status=1L)
