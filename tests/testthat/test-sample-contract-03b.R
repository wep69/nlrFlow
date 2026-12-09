# Prepared runtime tests for the 03B sample contract; execute on local R.
.fixture_03b <- function() {
  x <- seq(.5,12,length.out=30)
  data.frame(x=x,y=8*x/(2+x)+.07*sin(x*3),w=seq(1,3,length.out=30),row.names=paste0("r",seq_along(x)))
}
.fit_03b <- function(d=.fixture_03b(),...) nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",...)
test_that("sample table retains raw and weighted residuals", {
  d <- .fixture_03b(); f <- .fit_03b(d,weights=d$w)
  s <- f$provenance$sample
  expect_identical(s$schema_version,2L); expect_identical(s$status,"full_input_nls")
  expect_identical(s$rows$row_id,rownames(d))
  expect_equal(s$rows$residual,d$y-s$rows$fitted)
  expect_equal(s$rows$weighted_residual,sqrt(d$w)*s$rows$residual)
  expect_equal(nl_diagnose(f)$residuals,s$rows$residual)
})
test_that("named omission metadata maps estimation rows without enabling resampling", {
  d <- .fixture_03b(); d$y[c(3,8)] <- NA_real_
  for(na in list(stats::na.omit,stats::na.exclude)) {
    f <- .fit_03b(d,weights=d$w,na.action=na)
    s <- f$provenance$sample
    expect_identical(s$status,"mapped_omission_nls")
    expect_equal(s$excluded_rows,c(3L,8L)); expect_equal(s$used_rows,setdiff(1:30,c(3,8)))
    expect_equal(stats::model.frame(f),d[-c(3,8),,drop=FALSE])
    expect_equal(nl_diagnose(f)$row_map$row_id,rownames(d)[-c(3,8)])
    expect_length(nl_diagnose(f)$acf,0)
    expect_error(nl_boot(f,R=3),"alignment of estimation rows")
  }
})
test_that("refit lineage preserves duplicated source rows but unique instances", {
  d <- .fixture_03b(); f <- .fit_03b(d,weights=d$w)
  ix <- c(30:5,8L,8L,2L); z <- nlrFlow:::.nl_refit(f,d[ix,,drop=FALSE],rows=ix)
  expect_identical(z$provenance$lineage$root_row_id,f$provenance$lineage$root_row_id[ix])
  expect_equal(anyDuplicated(z$provenance$lineage$instance_id),0L)
  expect_equal(z$provenance$sample$rows$weight,d$w[ix])
  expect_identical(z$provenance$lineage$parent_instance_id,f$provenance$lineage$instance_id[ix])
  zz <- nlrFlow:::.nl_refit(z,z$data[2:25,,drop=FALSE],rows=2:25)
  expect_identical(zz$provenance$lineage$root_row_id,f$provenance$lineage$root_row_id[ix[2:25]])
})
test_that("refit refuses incorrect source indices and unexpected response edits", {
  d <- .fixture_03b(); f <- .fit_03b(d)
  expect_error(nlrFlow:::.nl_refit(f,d[30:1,],rows=1:30),"declared source rows")
  a <- d; a$y <- a$y+.01*cos(a$x)
  expect_error(nlrFlow:::.nl_refit(f,a,rows=1:30),"declared source rows")
  z <- nlrFlow:::.nl_refit(f,a,rows=1:30,response_changed=TRUE)
  expect_equal(z$data$y,a$y)
})
test_that("sample and weight metadata tampering is rejected", {
  d <- .fixture_03b(); f <- .fit_03b(d,weights=d$w)
  z <- f; z$fit_spec$args$weights <- rev(d$w)
  expect_error(predict(z),"sample provenance")
  z <- f; z$provenance$lineage$root_row_id[1] <- "foreign"
  expect_error(predict(z),"Sample lineage changed")
  z <- f; z$provenance$sample$rows$residual[1] <- 99
  expect_error(predict(z),"sample provenance")
})
test_that("tracked scalar formula bindings cannot silently change", {
  d <- .fixture_03b(); shift <- .1
  f <- nl_fit(y~shift+a*x/(b+x),d,start=list(a=7,b=1),engine="nls")
  expect_identical(f$provenance$formula_bindings$shift$state,"scalar")
  shift <- .2
  expect_error(predict(f,newdata=d),"formula bindings changed")
})
test_that("comparison rejects reordered or changed source data", {
  d <- .fixture_03b(); f <- .fit_03b(d); g <- .fit_03b(d[30:1,])
  expect_error(nl_compare(list(f,g)),"same ordered response")
  h <- .fit_03b(d); expect_equal(nrow(nl_compare(list(f,h))),2L)
  d$w <- d$w+1; h <- .fit_03b(d)
  expect_error(nl_compare(list(f,h)),"same ordered response")
})
test_that("Bayesian comparison fails closed even with equal row counts", {
  a <- structure(list(engine="brms",data=data.frame(y=1:3)),class="nlrfit")
  b <- structure(list(engine="brms",data=data.frame(y=3:1)),class="nlrfit")
  expect_error(nl_bayes_compare(list(a,b)),"native brms likelihood-row identity")
})
test_that("declared design is retained and refit remains fail closed", {
  d <- .fixture_03b(); d$id <- 1:30
  f <- .fit_03b(d,design=list(type="custom",experimental_unit="id",observational_unit="id",resampling_unit="id"))
  expect_s3_class(f$design,"nlr_design_contract")
  expect_error(nlrFlow:::.nl_refit(f,d),"Declared design")
})
test_that("nlsLM retained sample matches native weighted fit", {
  skip_if_not_installed("minpack.lm")
  d <- .fixture_03b(); f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nlsLM",weights=d$w)
  expect_identical(f$provenance$sample$status,"full_input_nls")
  expect_equal(f$provenance$sample$rows$weight,d$w)
})
