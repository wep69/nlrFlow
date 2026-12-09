#!/usr/bin/env Rscript
# Run in separate processes, with independently installed versions.
# Rscript tools/validate_migration_03e.R create OLD_LIB TRUSTED_FIXTURE_DIR
# Rscript tools/validate_migration_03e.R check NEW_LIB TRUSTED_FIXTURE_DIR
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==3L, args[1] %in% c("create","check"))
lib <- normalizePath(args[2],mustWork=TRUE)
# Library path is set first; fail if a different version is loaded.
.libPaths(c(lib,.libPaths()))
library(nlrFlow,lib.loc=lib)
version <- as.character(utils::packageVersion("nlrFlow"))
path <- file.path(args[3],"legacy_fits.rds")
if(args[1]=="create") {
  stopifnot(version %in% c("0.3.2.9003","0.3.2.9004"), !file.exists(args[3]))
  stopifnot(dir.create(args[3],recursive=TRUE))
  d <- data.frame(x=seq(.2,5,length.out=24),id=1:24)
  d$y <- 4*(1-exp(-.7*d$x))+.01*cos(d$id)
  d$w <- seq(1,2,length.out=nrow(d))
  f <- nl_fit(y~a*(1-exp(-k*x)),d,start=list(a=3,k=.5),engine="nls",weights=d$w)
  g <- nl_fit(y~a*(1-exp(-k*x)),d,start=list(a=3,k=.5),engine="nls",design=list(type="custom",experimental_unit="id",observational_unit="id",resampling_unit="id"))
  dm <- d; dm$y[4] <- NA_real_
  h <- nl_fit(y~a*(1-exp(-k*x)),dm,start=list(a=3,k=.5),engine="nls",na.action=stats::na.omit)
  fits <- list(weighted=f,design=g,omission=h)
  reference <- lapply(fits,function(z) list(coef=coef(z),prediction=predict(z,newdata=d),
    fit_id=z$provenance$fit_id,source_version=z$provenance$package_version))
  saveRDS(list(fits=fits,reference=reference,newdata=d,source_version=version),path,version=3)
  writeLines(capture.output(sessionInfo()),file.path(args[3],"create_session.txt"))
} else {
  stopifnot(version=="0.4.0",file.exists(path))
  # Only read fixtures created locally in the preceding step.
  x <- readRDS(path)
  for(n in names(x$fits)) {
    z <- nl_migrate_fit(x$fits[[n]]); ref <- x$reference[[n]]
    stopifnot(identical(z$provenance$fit_id,ref$fit_id),
      identical(z$provenance$package_version,ref$source_version),
      identical(z$provenance$migration$from_package,x$source_version),
      identical(z$provenance$sample,x$fits[[n]]$provenance$sample),
      isTRUE(all.equal(coef(z),ref$coef)),
      isTRUE(all.equal(predict(z,newdata=x$newdata),ref$prediction)),
      identical(z$backend_record$scientific_validation,"not_established"))
    if(n=="design") stopifnot(inherits(try(summary(z),silent=TRUE),"try-error"))
    if(n=="omission") stopifnot(nrow(model.frame(z))==23L)
  }
  writeLines(capture.output(sessionInfo()),file.path(args[3],"check_session.txt"))
  cat("PASS: three real legacy fixtures, same R/backend versions; no scientific certification.\n")
}
