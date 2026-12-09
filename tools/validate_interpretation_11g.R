# Rscript tools/validate_interpretation_11g.R [new_output_dir]
# Run at the package source root. Native tests do not establish scientific acceptance.
args <- commandArgs(trailingOnly=TRUE)
out <- if(length(args)) args[1] else tempfile("nlrflow-11g-",tmpdir=dirname(getwd()))
if(file.exists(out)||!dir.create(out,recursive=TRUE)) stop("Use a new output directory.")
stopifnot(requireNamespace("pkgload",quietly=TRUE),requireNamespace("testthat",quietly=TRUE))
pkgload::load_all(".")
writeLines(capture.output(sessionInfo()),file.path(out,"session.txt"))
files <- c("parameter-interpretation-11a","curve-features-11b","curve-contrast-11c","practical-effect-11d","sciml-interpret-11e","interpret-report-11f","interpretation-consolidation-11g")
result <- list()
for (name in files) {
  f <- file.path("tests/testthat",paste0("test-",name,".R"))
  stopifnot(file.exists(f))
  z <- testthat::test_file(f, reporter="summary",stop_on_failure=FALSE,stop_on_warning=FALSE)
  result[[name]] <- as.data.frame(z)
  saveRDS(z,file.path(out,paste0(name,".rds")))
}
# Inspect individual skipped tests as well as failures. Do not call a partial run a pass.
summary <- do.call(rbind,lapply(names(result),function(nm) {
  d <- result[[nm]]
  stopifnot(nrow(d)>0L,all(c("failed","error","skipped","warning") %in% names(d)))
  data.frame(file=nm,tests=nrow(d),failed=sum(d$failed),errors=sum(d$error),skipped=sum(d$skipped),warnings=sum(d$warning))
}))
write.csv(summary,file.path(out,"test-summary.csv"),row.names=FALSE)
print(summary)
if(any(summary$failed+summary$errors+summary$skipped+summary$warnings>0)) stop("Review failures, errors, skips or warnings; native acceptance pending.")
cat("Selected tests returned no failures, errors, skips or warnings. Scientific acceptance and full R CMD check require separate evidence.\n")
