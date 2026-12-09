# Execute from the extracted package root in R >= 4.2.
# This script checks Rd parsing only; it does not run examples or certify codoc.
paths <- list.files("man", pattern = "[.]Rd$", full.names = TRUE)
stopifnot(length(paths) > 0L)
results <- lapply(paths, function(path) {
  warns <- character()
  err <- tryCatch({
    withCallingHandlers(tools::parse_Rd(path), warning = function(w) {
      warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning")
    }); NA_character_
  }, error = function(e) conditionMessage(e))
  data.frame(file=path, status=if (!is.na(err)) "FAIL" else if(length(warns)) "WARNING" else "PASS",
             warning=paste(warns, collapse=" | "), error=err)
})
res <- do.call(rbind, results)
write.csv(res, "manual_parse_12b.csv", row.names=FALSE)
print(table(res$status)); print(sessionInfo())
if(any(res$status != "PASS")) quit(status=1L)
