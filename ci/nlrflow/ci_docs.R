# Only execute in an authorized, disposable CI checkout.
a <- commandArgs(TRUE); stopifnot(length(a)==1L)
stopifnot(read.dcf('DESCRIPTION')[1,'Package']=='nlrFlow')
if (file.exists(a[1])) stop('Output already exists')
# Use a clean destination inside the checkout; no site publication.
pkgdown::build_site(pkg='.', override=list(destination=a[1],development=list(mode="unreleased")), examples=TRUE,
                    run_dont_run=FALSE, lazy=FALSE, preview=FALSE, devel=FALSE, new_process=TRUE)
for (f in c('index.html','reference/index.html','articles/index.html'))
  stopifnot(file.exists(file.path(a[1],f)))
writeLines(capture.output(sessionInfo()),file.path(a[1],'build_session.txt'))
