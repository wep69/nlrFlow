# Runtime acceptance tests for the 01F.5 provenance and engine contracts.
.fixture_01f5 <- function() {
  x <- seq(0.5,12,length.out=30)
  data.frame(x=x,y=8*x/(2+x)+0.07*sin(x*3))
}
.fit_01f5 <- function(d=.fixture_01f5(),...) nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",...)
.mock_fit_01f5 <- function(formula,data,start,lower,upper,weights,...) stats::lm(formula,data=data)
.mock_predict_01f5 <- function(object,newdata) as.numeric(stats::predict(object,newdata=newdata))+1
.new_engine_01f5 <- function() basename(tempfile("mock-"))

test_that("registration rejects reserved, invalid and duplicate names", {
  f <- .mock_fit_01f5; p <- .mock_predict_01f5
  expect_error(nl_register_engine("nls",f,p),"reserved or registered")
  expect_error(nl_register_engine("brms",f,p),"reserved or registered")
  expect_error(nl_register_engine(c("a","b"),f,p),"scalar")
  expect_error(nl_register_engine(NA_character_,f,p),"scalar")
  n <- .new_engine_01f5(); expect_true(nl_register_engine(n,f,p,version="1"))
  expect_error(nl_register_engine(n,f,p),"reserved or registered")
  expect_true(n %in% nl_list_engines()$custom)
  expect_equal(nl_list_engines()$builtin,c("nls","nlsLM","multistart","gnls","robust","quantile"))
})
test_that("captured callback is used without consulting live registry", {
  n <- .new_engine_01f5(); d <- .fixture_01f5();
  nl_register_engine(n,.mock_fit_01f5,.mock_predict_01f5,function(z) list(converged=TRUE,diagnostic="mock"),version="1.2")
  f <- nl_fit(y~x,d,engine=n)
  expect_equal(f$provenance$backend_version,"1.2")
  expect_equal(f$fit_status$state,"converged")
  expect_equal(f$metadata$adapter_diagnostics$diagnostic,"mock")
  expect_equal(predict(f,newdata=d),.mock_predict_01f5(f$fit,d))
  rm(list=n,envir=nlrFlow:::.nl_engine_registry)
  expect_equal(predict(f,newdata=d),.mock_predict_01f5(f$fit,d))
  expect_error(nlrFlow:::.nl_refit(f,d),"Custom-engine resampling")
})
test_that("callback failures and unverified convergence are explicit", {
  d <- .fixture_01f5(); n <- .new_engine_01f5()
  nl_register_engine(n,.mock_fit_01f5,function(object,newdata) 1)
  f <- nl_fit(y~x,d,engine=n)
  expect_identical(f$fit_status$state,"unknown")
  expect_error(predict(f,newdata=d),"one finite numeric value per row")
  n <- .new_engine_01f5(); nl_register_engine(n,.mock_fit_01f5,.mock_predict_01f5,function(z) list(converged=NA))
  expect_error(nl_fit(y~x,d,engine=n),"nonmissing scalar logical")
})
test_that("fit identity, native observation counts and full sample are retained", {
  f <- .fit_01f5(); g <- .fit_01f5()
  expect_false(identical(f$provenance$fit_id,g$provenance$fit_id))
  expect_identical(f$provenance$data_sha256,g$provenance$data_sha256)
  expect_equal(f$provenance$sample$used_rows,seq_len(nrow(f$data)))
  expect_equal(nlrFlow:::.nl_n(f),stats::nobs(f))
  expect_equal(stats::model.frame(f),f$data)
  expect_equal(nlrFlow:::.nl_refit(f,f$data)$provenance$sample$used_rows,seq_len(nrow(f$data)))
})
test_that("omitted observations produce a verified estimation model frame", {
  d <- .fixture_01f5(); d$y[3] <- NA_real_
  f <- .fit_01f5(d,na.action=stats::na.omit)
  expect_equal(stats::nobs(f),nrow(d)-1L)
  expect_identical(f$provenance$sample$status,"mapped_omission_nls")
  expect_equal(stats::model.frame(f),d[-3,,drop=FALSE])
})
test_that("provenance detects input mutation and malformed objects", {
  f <- .fit_01f5(); f$data$x[1] <- 99
  expect_error(predict(f),"provenance or input data changed")
  expect_error(nlrFlow:::.nl_validate_nlrfit(structure(list(),class="nlrfit")),"Malformed")
})
test_that("legacy fit inference is blocked instead of inventing provenance", {
  f <- .fit_01f5(); f$provenance <- NULL
  expect_error(stats::model.frame(f),"alignment is not established")
  expect_error(nlrFlow:::.nl_refit(f,f$data),"alignment of estimation rows")
})
test_that("parent identity survives RDS round trip and is required by bootstrap", {
  f <- .fit_01f5(); b <- nl_boot(f,R=12,seed=5)
  expect_identical(b$parent_fit_id,f$provenance$fit_id)
  path <- tempfile(fileext=".rds"); saveRDS(list(f=f,b=b),path); z <- readRDS(path); unlink(path)
  expect_identical(z$f$provenance$fit_id,f$provenance$fit_id)
  # Native fit environments are not claimed to be portable; test same object graph.
  expect_equal(coef(z$f),coef(f))
  b$parent_fit_id <- "foreign"; expect_error(nlrFlow:::.nl_boot_draws(f,b),"parent fit identity")
})
test_that("advanced table cannot silently substitute an explicitly requested type", {
  z <- structure(list(indices=data.frame(parameter="a",value=.5)),class="nlr_sensitivity")
  expect_equal(nl_table(z),z$indices)
  expect_equal(nl_table(z,type="native"),z$indices)
  expect_error(nl_table(z,type="parameters"),"Requested table type")
  expect_error(nl_table(.fit_01f5(),type="native"),"No native advanced table")
})
