# Local cache fixture; no writes to the user's default cache.
cache_fixture_03d <- function() {
  root <- tempfile("nlr-cache-"); dir.create(root)
  old <- options(nlrFlow.cache_dir=root)
  list(root=root,restore=function(){options(old);unlink(root,recursive=TRUE)})
}
cache_key_03d <- function(data=1:3,seed=7,version="1",settings=list(tol=1e-8)) {
  nlrFlow:::.nl_cache_key(data=data,parameters=c(a=1),settings=settings,
                         backend=list(engine="mock",version=version),method="fit",seed=seed)
}
test_that("typed keys distinguish inputs, attributes, versions, settings and seed", {
  k <- cache_key_03d()
  expect_identical(k,cache_key_03d())
  for (other in list(cache_key_03d(as.numeric(1:3)),cache_key_03d(setNames(1:3,letters[1:3])),
                     cache_key_03d(seed=8),cache_key_03d(version="2"),cache_key_03d(settings=list(tol=1e-9))))
    expect_false(identical(k,other))
  expect_error(nlrFlow:::.nl_cache_key(data=1),"requires")
  expect_error(cache_key_03d(data=new.env()),"portable")
})
test_that("portable cache round trip preserves types and does not replace a valid entry", {
  f <- cache_fixture_03d(); on.exit(f$restore())
  k <- cache_key_03d(); v <- list(a=1L,table=data.frame(x=1:2,y=c(.1,.2)))
  expect_true(nlrFlow:::.nl_cache_set(k,v))
  expect_identical(nlrFlow:::.nl_cache_get(k),v)
  expect_true(nlrFlow:::.nl_cache_set(k,list(other=TRUE)))
  expect_identical(nlrFlow:::.nl_cache_get(k),v)
  expect_error(nlrFlow:::.nl_cache_set(k,function() 1),"portable")
  expect_error(nlrFlow:::.nl_cache_get("../foreign"),"Invalid cache key")
})
test_that("damaged cache payload and truncated file miss and can be rebuilt", {
  f <- cache_fixture_03d(); on.exit(f$restore())
  k <- cache_key_03d(); expect_true(nlrFlow:::.nl_cache_set(k,1L))
  path <- nlrFlow:::.nl_cache_path(k); e <- readRDS(path); e$payload[1] <- as.raw(0); saveRDS(e,path)
  expect_null(nlrFlow:::.nl_cache_get(k))
  writeBin(as.raw(1:4),path); expect_null(nlrFlow:::.nl_cache_get(k))
  expect_true(nlrFlow:::.nl_cache_set(k,2L)); expect_identical(nlrFlow:::.nl_cache_get(k),2L)
})
test_that("wrong key, stale context and legacy files are not accepted", {
  f <- cache_fixture_03d(); on.exit(f$restore())
  k <- cache_key_03d(); expect_true(nlrFlow:::.nl_cache_set(k,1L))
  p <- nlrFlow:::.nl_cache_path(k); e <- readRDS(p); e$context$package <- "old"; saveRDS(e,p)
  expect_null(nlrFlow:::.nl_cache_get(k))
  expect_true(nlrFlow:::.nl_cache_set(k,1L))
  k2 <- cache_key_03d(seed=8); file.copy(p,nlrFlow:::.nl_cache_path(k2))
  expect_null(nlrFlow:::.nl_cache_get(k2))
  unlink(p); saveRDS(1L,file.path(f$root,paste0(k,".rds")))
  expect_null(nlrFlow:::.nl_cache_get(k))
})
test_that("cooperative cache lock blocks writers and clear without deleting other files", {
  f <- cache_fixture_03d(); on.exit(f$restore())
  k <- cache_key_03d(); dir.create(file.path(f$root,".write-lock"))
  expect_false(nlrFlow:::.nl_cache_set(k,1))
  expect_error(nl_cache_clear(),"locked")
  unlink(file.path(f$root,".write-lock"),recursive=TRUE)
  expect_true(nlrFlow:::.nl_cache_set(k,1)); writeLines("keep",file.path(f$root,"notes.rds"))
  suppressMessages(nl_cache_clear()); expect_null(nlrFlow:::.nl_cache_get(k))
  expect_true(file.exists(file.path(f$root,"notes.rds")))
})
test_that("Julia environment fingerprint changes with project, manifest and preferences", {
  root <- tempfile(); dir.create(root); on.exit(unlink(root,recursive=TRUE))
  env <- nlrFlow:::.nl_julia_environment
  expect_false(env(root,FALSE)$complete); expect_error(env(root),"required")
  writeLines("[deps]",file.path(root,"Project.toml")); writeLines('julia_version = "1.11.0"',file.path(root,"Manifest.toml"))
  a <- env(root); expect_true(a$complete)
  writeLines("# different",file.path(root,"Project.toml")); b <- env(root)
  expect_false(identical(a$project_sha256,b$project_sha256))
  writeLines("# different",file.path(root,"Manifest.toml")); c <- env(root)
  expect_false(identical(b$manifest_sha256,c$manifest_sha256))
  writeLines("[prefs]",file.path(root,"LocalPreferences.toml")); expect_false(identical(c$preferences_sha256,env(root)$preferences_sha256))
  writeLines("# alternate",file.path(root,"Manifest-v1.11.toml")); expect_error(env(root),"Alternate")
})
test_that("Julia manifest must match all three environment hashes", {
  root <- tempfile(); dir.create(root); on.exit(unlink(root,recursive=TRUE))
  writeLines("[deps]",file.path(root,"Project.toml")); writeLines("# manifest",file.path(root,"Manifest.toml"))
  e <- nlrFlow:::.nl_julia_environment(root)
  m <- list(project=file.path(root,"Project.toml"),environment_project_sha256=e$project_sha256,
            environment_manifest_sha256=e$manifest_sha256,environment_preferences_sha256=e$preferences_sha256)
  expect_true(nlrFlow:::.nl_julia_manifest_check(e,m))
  for (key in names(m)[-1]) { bad <- m; bad[[key]] <- "wrong"; expect_error(nlrFlow:::.nl_julia_manifest_check(e,bad),"identity") }
})
test_that("Julia environment evidence copies preserve bytes and are independent", {
  root <- tempfile(); dir.create(root); on.exit(unlink(root,recursive=TRUE))
  writeLines("[deps]",file.path(root,"Project.toml")); writeLines("# manifest",file.path(root,"Manifest.toml"))
  e <- nlrFlow:::.nl_julia_environment(root)
  dst <- nlrFlow:::.nl_julia_archive_environment(e,root)
  expect_identical(nlrFlow:::.nl_julia_environment(dst)$manifest_sha256,e$manifest_sha256)
  writeLines("modified",file.path(root,"Manifest.toml"))
  expect_false(identical(nlrFlow:::.nl_julia_environment(root)$manifest_sha256,nlrFlow:::.nl_julia_environment(dst)$manifest_sha256))
})
test_that("Julia lock rejects second owner and timeout settings are checked", {
  root <- tempfile(); dir.create(root); on.exit(unlink(root,recursive=TRUE))
  lock <- nlrFlow:::.nl_julia_lock(root); expect_true(dir.exists(lock))
  expect_error(nlrFlow:::.nl_julia_lock(root),"locked")
  unlink(lock,recursive=TRUE); expect_true(dir.exists(nlrFlow:::.nl_julia_lock(root)))
  old <- options(nlrFlow.test_timeout=0); on.exit(options(old),add=TRUE)
  expect_error(nlrFlow:::.nl_timeout("nlrFlow.test_timeout",10),"Invalid")
  options(nlrFlow.test_timeout=12); expect_identical(nlrFlow:::.nl_timeout("nlrFlow.test_timeout",10),12L)
})
test_that("setup inspection does not install or create a project", {
  root <- tempfile(); e <- nl_sciml_setup(install=FALSE,env_dir=root)
  expect_false(e$installed); expect_false(e$environment_identity$complete); expect_false(dir.exists(root))
})
