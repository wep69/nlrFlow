test_that("15L conformal calibration rejects matrices and invalid identifiers", {
  q <- nlrFlow:::.nl_conformal_quantile
  g <- nlrFlow:::.nl_conformal_group_scores
  expect_error(q(matrix(1:4,2),.1),"Calibration scores")
  expect_equal(q(0:8,.1),8)
  expect_identical(q(0:3,.1),Inf)
  expect_equal(q(19:0,.1),18)
  expect_equal(unname(g(c(1,5,3,2),factor(c("a","a","b","b"),levels=c("a","b","unused")),"joint",1)$scores),c(5,3))
  for (id in list(c("a"," "),c(1,Inf),c("a",NA_character_),matrix(c("a","b"),2)))
    expect_error(g(c(1,2),id,"joint",1),"Invalid group")
  expect_error(g(matrix(1:2,2),c("a","b"),"joint",1),"Invalid group")
  expect_error(g(c(1,2),c("a","b"),"other",1),"target")
})
test_that("15L conformal interval preserves deliberate infinity and rejects recycling", {
  f <- nlrFlow:::.nl_conformal_interval
  expect_equal(f(c(1,2),1,c(1,2))$.lower,c(0,0))
  z <- f(c(1,2),Inf,c(1,2)); expect_true(all(z$.lower == -Inf & z$.upper == Inf))
  expect_error(f(c(1,2),1,1),"Invalid conformal")
  expect_error(f(c(1,2),c(1,2,3),c(1,1)),"Invalid conformal")
  expect_error(f(1,Inf,0),"Invalid conformal")
  expect_error(f(1,NA_real_,1),"Invalid conformal")
  expect_error(f(.Machine$double.xmax,2,.Machine$double.xmax),"overflow")
})
test_that("15L Wald rejects overflow and invalid standard errors", {
  f <- nlrFlow:::.nl_wald_endpoints
  expect_equal(f(c(a=2,b=4),c(.5,1),2),list(lower=c(1,2),upper=c(3,6)))
  expect_error(f(1,0,2),"Wald intervals unavailable")
  expect_error(f(1,Inf,2),"Wald intervals unavailable")
  expect_error(f(c(1,2),1,2),"Wald intervals unavailable")
  expect_error(f(.Machine$double.xmax,.Machine$double.xmax,2),"Nonfinite Wald")
})
test_that("15L error metrics avoid square overflow and underflow", {
  f <- nlrFlow:::.nl_error_metrics
  expect_equal(f(c(3,4)),c(RMSE=sqrt(12.5),MAE=3.5))
  expect_equal(f(c(1e200,-1e200)),c(RMSE=1e200,MAE=1e200))
  expect_equal(f(c(1e-200,-1e-200))/1e-200,c(RMSE=1,MAE=1))
  expect_equal(f(c(0,0)),c(RMSE=0,MAE=0))
  expect_error(f(matrix(1:4,2)),"numeric vector")
})

test_that("15L registered curve predictions match independent fixtures", {
  d <- read.csv(system.file("benchmarks/15L/curves.csv",package="nlrFlow"))
  expect_equal(nrow(d),24L)
  for(m in unique(d$model)) {
    z <- d[d$model==m,]; a <- z[1,]
    p <- switch(m,logistic=c(Asym=a$A,xmid=a$t0,scal=1/a$k),
      gompertz=c(Asym=a$A,k=a$k,xmid=a$t0),
      richards=c(Asym=a$A,xmid=a$t0+log(a$shape)/a$k,scal=1/a$k,nu=a$shape),
      michaelis_menten=c(Vmax=a$A,Km=a$k))
    ans <- nlrFlow:::.nl_rhs_eval(nlrFlow:::.nl_model_formula(m,"y","x"),data.frame(x=z$x),p)
    expect_equal(as.numeric(ans),z$expected,tolerance=1e-9,info=m)
  }
})
test_that("15L ODE wrapper matches two-state analytic fixtures", {
  skip_if_not_installed("deSolve")
  d <- read.csv(system.file("benchmarks/15L/ode.csv",package="nlrFlow"))
  expect_equal(nrow(d),24L)
  rhs <- function(t,state,parms) list(c(-parms[["a"]]*state[["u"]],parms[["a"]]*state[["u"]]-parms[["b"]]*state[["v"]]))
  for(id in unique(paste(d$a,d$b))) {
    z <- d[paste(d$a,d$b)==id,]; a <- z[1,]
    ans <- nl_ode_solve(c(u=1,v=0),z$t,rhs,c(a=a$a,b=a$b),rtol=1e-10,atol=1e-12)
    expect_equal(unname(ans$solution[,c("u","v"),drop=FALSE]),unname(as.matrix(z[c("u","v")])),tolerance=1e-7)
  }
})
