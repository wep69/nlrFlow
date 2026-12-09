test_that("dry runs reserve distinct paths without creating directories", {
  x <- nlrFlow:::.nl_sciml_spec("neural_ode",list(),dry_run=TRUE)
  y <- nlrFlow:::.nl_sciml_spec("neural_ode",list(),dry_run=TRUE)
  expect_false(identical(x$run_id,y$run_id))
  expect_false(dir.exists(x$output_dir))
})
test_that("manifest rejects foreign identity and tampered files", {
  spec <- nlrFlow:::.nl_sciml_spec("symbolic",list(),dry_run=TRUE)
  dir.create(spec$output_dir); on.exit(unlink(spec$output_dir,recursive=TRUE))
  spec$runner <- tempfile(); writeLines("runner",spec$runner)
  on.exit(unlink(spec$runner),add=TRUE)
  h <- nlrFlow:::.nl_bridge_hash
  req <- nlrFlow:::.nl_bridge_required("symbolic",list())
  for(nm in req) writeLines("test",file.path(spec$output_dir,nm))
  m <- list(schema="nlrflow-bridge-1",run_id=spec$run_id,mode="symbolic",status="completed",config_sha256="cfg",input_sha256="NONE",runner_sha256=h(spec$runner),files=as.list(setNames(vapply(file.path(spec$output_dir,req),h,character(1)),req)))
  expect_true(nlrFlow:::.nl_bridge_verify(spec,m,"cfg","NONE"))
  bad <- m; bad$run_id <- "other"
  expect_error(nlrFlow:::.nl_bridge_verify(spec,bad,"cfg","NONE"),"identity")
  bad <- m; bad$files[[req[1]]] <- NULL
  expect_error(nlrFlow:::.nl_bridge_verify(spec,bad,"cfg","NONE"),"required")
  writeLines("changed",file.path(spec$output_dir,req[1]))
  expect_error(nlrFlow:::.nl_bridge_verify(spec,m,"cfg","NONE"),"integrity")
})
test_that("nonfinite and incomplete output tables are rejected", {
  expect_error(nlrFlow:::.nl_bridge_table(data.frame(time=1,y=Inf),c("time","y")),"Nonfinite")
  expect_error(nlrFlow:::.nl_bridge_table(data.frame(time=1),c("time","y")),"Invalid")
})
test_that("Richards input grid is unique and complete", {
  d <- nl_data("sciml_soil_water"); d <- rbind(d,d[1,])
  expect_error(nl_pinn(d,"richards_1d","day","theta_cm3_cm3",depth="depth_cm",parameters=c(theta_r=.06,theta_s=.46,alpha=.035,n=1.55,Ks=8),dry_run=TRUE),"unique complete")
})
test_that("PySR portable candidates contain no native Python references", {
  x <- data.frame(complexity=c(1,2),loss=c(1,.1),equation=c("1","x"),sympy_format=c("1","x"))
  y <- nlrFlow:::.nl_symbolic_portable(x)
  expect_identical(names(y),c("complexity","loss","equation"))
  expect_error(nlrFlow:::.nl_symbolic_portable(transform(x,loss=Inf)),"Nonfinite")
})
test_that("symbolic result schema excludes empty equations", {
  x <- list(candidates=data.frame(complexity=1,loss=.1,equation=""),summary=data.frame(metric="n_candidates",value=1))
  expect_error(nlrFlow:::.nl_bridge_validate_outputs(list(mode="symbolic",config=list()),x),"Invalid symbolic")
})
test_that("UDE templates reject overriding the known mechanism", {
  d <- data.frame(t=1:3,y=2:4,soil_water_rel=c(.5,.6,.7))
  expect_error(nl_ude(d,"t","y","soil_water_rel",template="fruit_growth",known_parameters=c(r=.2,K=5),known_rhs="u[1]",dry_run=TRUE),"Custom RHS")
})
