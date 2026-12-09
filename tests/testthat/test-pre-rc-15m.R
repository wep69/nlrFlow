test_that("15M rejects malformed or unknown scientific constraints", {
  f <- nlrFlow:::.nl_check_constraint_names
  g <- nlrFlow:::.nl_candidate_constraints
  for (z in list(c(positive=TRUE),list(positive=TRUE,positive=FALSE),setNames(list(TRUE),NA_character_))) expect_error(f(z),"constraints")
  expect_error(g(list(positive=1)),"positive")
  expect_error(g(list(monotonic=c("increasing","decreasing"))),"monotonic")
  for(z in list(c(0,Inf),c(2,1),c(NA,1),c("0","1"))) expect_error(g(list(response_range=z)),"response_range")
  cf <- c(A=3,k=.5)
  expect_error(g(list(parameter_bounds=rbind(absent=c(0,1))),cf),"Unknown parameter")
  for(z in list(rbind(A=c(2,1)),rbind(A=c(0,Inf)),rbind(A=c(0,4),A=c(0,4)))) expect_error(g(list(parameter_bounds=z),cf),"parameter_bounds")
  expect_equal(g(list(parameter_bounds=rbind(k=c(.5,.5))),cf)$parameter_bounds,rbind(k=c(.5,.5)))
})
test_that("15M shape diagnostics never pass on missing or misaligned predictions", {
  f <- nlrFlow:::.nl_candidate_checks
  z <- list(positive=TRUE,monotonic="increasing",response_range=c(0,3))
  for(p in list(c(1,NA,3),numeric(),1,matrix(1:3,3))) expect_true(all(!f(p,3,z,NULL,1e-8)$pass))
  expect_true(all(f(1:3,3,z,NULL,1e-8)$pass))
  expect_false(all(f(c(1,3,2),3,z,NULL,1e-8)$pass))
  expect_false(all(f(c(1,2,4),3,z,NULL,1e-8)$pass))
  expect_false(all(f(1:3,3,list(parameter_bounds=rbind(A=c(0,2))),c(A=3),1e-8)$pass))
})
test_that("15M validation grid rejects vacuous or malformed requests", {
  f <- nlrFlow:::.nl_candidate_controls;d <- data.frame(x=1:5,y=2:6)
  expect_invisible(f(d,"x",5,0,NULL,1e-8,NULL))
  expect_error(f(d,"x",0,0,NULL,1e-8,NULL),"grid_n")
  expect_error(f(d,"x",2.5,0,NULL,1e-8,NULL),"grid_n")
  expect_error(f(d,"x",5,-1,NULL,1e-8,NULL),"extrapolation")
  expect_error(f(d,"x",5,0,NULL,NA_real_,NULL),"tolerance")
  expect_error(f(d,"x",5,0,d[1:2,],1e-8,NULL),"template")
  expect_error(f(d,"x",5,0,NULL,1e-8,1),"k")
})
test_that("15M shared metrics do not square extreme errors or recycle rows", {
  r <- nlrFlow:::.nl_rmse; a <- nlrFlow:::.nl_mae
  for(m in list(r,a)) {
    expect_equal(m(c(1e200,-1e200),c(0,0)),1e200)
    expect_equal(m(c(1e-200,-1e-200),c(0,0))/1e-200,1)
    expect_equal(m(c(1,NA),c(0,0)),1)
    expect_true(is.nan(m(c(NA_real_),0)))
    expect_identical(m(c(Inf,0),c(0,0)),Inf)
    expect_error(m(1:3,1),"aligned")
  }
  expect_equal(r(c(3,4),c(0,0)),sqrt(12.5))
  expect_equal(a(c(3,4),c(0,0)),3.5)
})
test_that("15M exported candidate validation checks actual coefficient names", {
  d <- data.frame(x=seq(0,5,length.out=40));d$y <- 10*(1-exp(-.5*d$x))+.02*sin(seq_len(nrow(d)))
  fit <- nl_fit(y~A*(1-exp(-k*x)),data=d,start=list(A=9,k=.4),engine="nls")
  expect_error(nl_validate_candidate(fit,"x",list(parameter_bounds=rbind(missing=c(0,1))),k=NULL),"Unknown parameter")
  expect_true(nl_validate_candidate(fit,"x",list(positive=TRUE,monotonic="increasing",parameter_bounds=rbind(A=c(9,11))),k=NULL,extrapolation=0)$pass)
  expect_false(nl_validate_candidate(fit,"x",list(parameter_bounds=rbind(A=c(0,1))),k=NULL)$pass)
})
