# Native acceptance driver. Run from the extracted source root after installing
# nlrFlow 0.12.0.9023. It records failures rather than hiding them.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(as.character(utils::packageVersion("nlrFlow")) == "0.12.0.9023")
stopifnot(requireNamespace("rmarkdown", quietly = TRUE),
          requireNamespace("knitr", quietly = TRUE),
          rmarkdown::pandoc_available())
root <- normalizePath(".", winslash = "/", mustWork = TRUE)
mapping <- read.csv(file.path(root, "inst", "metadata", "editorial_12L_6", "vignette_figure_mapping.csv"), stringsAsFactors = FALSE, fileEncoding = "UTF-8")
paths <- unique(mapping$vignette)
if (length(args)) paths <- paths[basename(paths) %in% args]
if (!length(paths)) stop("No mapped vignettes selected")
out <- file.path(root, "vignette-validation-12L6")
dir.create(out, showWarnings = FALSE)
results <- vector("list", length(paths))
for (i in seq_along(paths)) {
  p <- paths[[i]]
  status <- tryCatch({
    rmarkdown::render(file.path(root, p), output_dir = out,
                      envir = new.env(parent = globalenv()), quiet = TRUE)
    "PASS"
  }, error = function(e) paste("FAIL:", conditionMessage(e)))
  results[[i]] <- data.frame(vignette = p, result = status)
}
res <- do.call(rbind, results)
write.csv(res, file.path(out, "render_results.csv"), row.names = FALSE)
print(res)
if (any(res$result != "PASS")) quit(status = 1L)
