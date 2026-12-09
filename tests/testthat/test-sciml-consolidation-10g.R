test_that("native Julia provenance must contain all direct dependency versions", {
  req <- nlrFlow:::.nl_sciml_packages()
  m <- list(julia_version="1.11.0",threads=1L,packages=as.list(setNames(rep("1.0.0",length(req)),req)))
  expect_true(nlrFlow:::.nl_julia_runtime_evidence(m))
  for (v in list(NULL,0,NA_real_,1.5)) {
    bad <- m; bad$threads <- v
    expect_error(nlrFlow:::.nl_julia_runtime_evidence(bad),"runtime provenance")
  }
  bad <- m; bad$packages[[req[1]]] <- NULL
  expect_error(nlrFlow:::.nl_julia_runtime_evidence(bad),"package version")
  bad <- m; bad$packages[[req[1]]] <- ""
  expect_error(nlrFlow:::.nl_julia_runtime_evidence(bad),"package version")
})
test_that("setup defaults to the configured project without installing", {
  old <- Sys.getenv("NLRFLOW_JULIA_PROJECT",unset=NA_character_)
  on.exit(if(is.na(old)) Sys.unsetenv("NLRFLOW_JULIA_PROJECT") else Sys.setenv(NLRFLOW_JULIA_PROJECT=old))
  path <- tempfile("configured-project-")
  Sys.setenv(NLRFLOW_JULIA_PROJECT=path)
  z <- nl_sciml_setup(FALSE)
  expect_identical(z$environment,normalizePath(path,mustWork=FALSE))
  expect_false(dir.exists(path))
})
test_that("package probe respects a busy environment without spawning Julia", {
  path <- tempfile(); dir.create(path); on.exit(unlink(path,recursive=TRUE))
  writeLines("[deps]",file.path(path,"Project.toml")); writeLines("# manifest",file.path(path,"Manifest.toml"))
  lock <- nlrFlow:::.nl_julia_lock(path)
  expect_error(nlrFlow:::.nl_julia_probe("nonexistent",path,"error()"),"locked")
  expect_true(dir.exists(lock))
})
