test_that("explicit prior declarations and inference identity are guarded", {
  guard <- nlrFlow:::.nl_bayes_prior_input
  expect_error(guard(NULL,TRUE,list()),"Explicit priors")
  expect_false(guard(NULL,FALSE,list())$explicit)
  expect_error(guard(NULL,NA,list()),"scalar logical")
  expect_error(guard(1,FALSE,list()),"brmsprior")
  expect_error(guard(NULL,FALSE,list(sample_prior="only")),"Prior-only")
  expect_error(guard(NULL,FALSE,list(sample_p="only")),"full names")
  expect_error(guard(NULL,FALSE,list(file="cached")),"Cached")
  expect_error(guard(NULL,FALSE,list(1)),"Name every")
  expect_identical(guard(NULL,FALSE,list(file_refit="always"))$sample_prior,"no")
})

test_that("prior audit preserves native rows without claiming propriety", {
  t <- data.frame(prior=c("normal(0,1)","(flat)",""),class="b",coef=c("x","y",""),nlpar="a",source=c("user","default","default"))
  a <- nlrFlow:::.nl_bayes_prior_table(t)
  expect_equal(a$table,t)
  expect_equal(a$flat_label_rows,2L)
  expect_equal(a$blank_rows,3L)
  expect_identical(a$proper_joint_prior,"not established")
  expect_error(nlrFlow:::.nl_bayes_prior_table(data.frame(x=1)),"unavailable")
})

test_that("scalar coordinate transformations match independent fixtures", {
  d <- utils::read.csv(system.file("metadata/bayes_08A/08A_transform_fixtures.csv",package="nlrFlow"))
  expect_equal(nrow(d),27L)
  for(i in seq_len(nrow(d))) {
    r <- d[i,]; m <- nlrFlow:::.nl_bayes_map(r$z,r$type,r$lower,r$upper)
    expect_equal(m$theta,r$theta,tolerance=1e-9)
    expect_equal(m$log_jacobian,r$log_jacobian,tolerance=1e-9)
    den <- switch(r$type,identity=function(x) stats::dnorm(x,log=TRUE),positive=function(x) stats::dlnorm(x,.4,1.3,log=TRUE),bounded=function(x) stats::dbeta((x+2)/7,2,3,log=TRUE)-log(7))
    expect_equal(nlrFlow:::.nl_bayes_pullback(r$z,den,r$type,r$lower,r$upper),r$log_density,tolerance=1e-8)
  }
  expect_error(nlrFlow:::.nl_bayes_map(1000,"positive"),"representable")
  expect_error(nlrFlow:::.nl_bayes_map(1000,"bounded"),"representable")
  expect_error(nlrFlow:::.nl_bayes_map(0,"bounded",1,0),"bounds")
  expect_error(nlrFlow:::.nl_bayes_pullback(0,function(x) NaN),"Invalid")
})

test_that("conjugate reference agrees with base R formulas", {
  d <- utils::read.csv(system.file("metadata/bayes_08A/08A_conjugate_fixtures.csv",package="nlrFlow"))
  for(a in split(d,d$case)) {
    v <- 1/(1/a$prior_sd[1]^2+nrow(a)/a$sigma[1]^2)
    m <- v*(a$prior_mean[1]/a$prior_sd[1]^2+sum(a$y)/a$sigma[1]^2)
    expect_equal(m,a$posterior_mean[1],tolerance=1e-10)
    expect_equal(v,a$posterior_variance[1],tolerance=1e-10)
  }
})

test_that("native brms resolves nonlinear priors without compiling Stan", {
  skip_if_not_installed("brms")
  d <- data.frame(x=0:4,y=c(1,2,3,4,5))
  f <- brms::bf(y~exp(la)*(1-exp(-exp(lk)*x)),la+lk~1,nl=TRUE)
  p <- c(brms::set_prior("normal(1,1)",nlpar="la"),brms::set_prior("normal(-1,1)",nlpar="lk"),brms::set_prior("exponential(1)",class="sigma"))
  a <- nlrFlow:::.nl_bayes_prior_table(brms::validate_prior(p,f,d))
  expect_true(all(c("la","lk") %in% a$table$nlpar))
  expect_true(any(a$table$source=="user"))
  expect_error(nl_bayes(f,d,p,sample_prior="only"),"Prior-only")
})
