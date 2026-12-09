test_that("held-out indices are explicit and never enter symbolic training", {
  d <- data.frame(t=1:8,y=(1:8)^2)
  z <- nlrFlow:::.nl_symbolic_split(d,"y","t",c(8,6,7))
  expect_identical(z$train,1:5); expect_identical(z$validation,6:8)
  expect_error(nlrFlow:::.nl_symbolic_split(d,"y","t",c(1,1)),"unique integer")
  expect_error(nlrFlow:::.nl_symbolic_split(d,"y","t",1:6),"three training")
  expect_error(nlrFlow:::.nl_symbolic_split(d,"y","y"),"Invalid response")
})
test_that("candidate metrics preserve failures and do not score partial predictions", {
  z <- nlrFlow:::.nl_symbolic_metrics(c(2,4),function(i) switch(i,c(2,4),c(1,2),c(NA,4),stop("domain")),4)
  expect_equal(z$validation_rmse[1:2],c(0,sqrt(2.5)))
  expect_equal(z$validation_mae[1:2],c(0,1.5))
  expect_identical(z$validation_status,c("evaluated","evaluated","failed","failed"))
  expect_equal(z$n_valid,c(2,2,1,0));expect_true(all(is.na(z$validation_rmse[3:4])))
  expect_identical(nlrFlow:::.nl_symbolic_metrics(numeric(),function(i)stop("not called"),1)$validation_status,"not_requested")
})
test_that("UDE discovery inherits the upstream cutoff and separates states", {
  d <- expand.grid(time=1:6,state=c("a","b"));d$neural <- d$time*.1;d$fitted <- d$time;d$total <- d$neural+1;d$observed <- d$time
  u <- structure(list(decomposition=d,spec=list(config=list(time="t",training_n=4L),data=data.frame(t=1:6))),class="nlr_ude")
  expect_error(nl_ude_discover(u,"fitted",dry_run=TRUE),"Specify one state")
  s <- nl_ude_discover(u,"fitted",state="a",dry_run=TRUE)
  expect_equal(s$config$training_n,4);expect_equal(s$config$validation_after,4);expect_equal(nrow(s$data),6)
  expect_error(nl_ude_discover(u,"total",state="a",dry_run=TRUE),"Predictors cannot")
  expect_error(nl_ude_discover(u,"fitted",state="a",validation_after=5,dry_run=TRUE),"upstream holdout")
  expect_equal(nl_ude_discover(u,"fitted",state="a",validation_after=3,dry_run=TRUE)$config$training_n,3)
})
test_that("symbolic transport rejects inconsistent validation evidence", {
  s <- list(mode="symbolic",config=list(training_n=3),data=data.frame(x=1:5))
  z <- list(candidates=data.frame(complexity=1,loss=.1,equation="x",candidate_id=1,n_validation=2,n_valid=2,validation_rmse=.1,validation_mae=.1,validation_status="evaluated"),summary=data.frame(metric="n_candidates",value=1))
  expect_silent(nlrFlow:::.nl_bridge_validate_outputs(s,z))
  z$candidates$n_valid <- 1
  expect_error(nlrFlow:::.nl_bridge_validate_outputs(s,z),"Invalid symbolic validation evidence")
})
