test_that("ODE inputs require named finite states and monotone grids", {
  f <- nlrFlow:::.nl_ode_inputs_10a
  expect_true(f(c(B=1),c(0,.1,2)))
  expect_true(f(c(B=1),c(2,.1,0)))
  expect_error(f(1,0:2),"state")
  expect_error(f(c(time=1),0:2),"state")
  expect_error(f(c(B=Inf),0:2),"state")
  expect_error(f(c(B=1),c(0,1,1)),"times")
  expect_error(f(c(B=1),c(0,2,1)),"times")
})
test_that("ODE audit controls are explicit", {
  f <- nlrFlow:::.nl_ode_audit_config_10a
  cb <- function(t,y,p) list(-y)
  expect_error(f(list(refine=TRUE),"B","rk4",cb,list()),"LSODA")
  expect_error(f(list(refine=TRUE),"B","lsoda",cb,list(events=list())),"LSODA")
  expect_error(f(list(refine=TRUE),"B","lsoda",cb,list(rtol=0)),"positive")
  expect_error(f(list(nonnegative="C"),"B","lsoda",cb,list()),"Unknown")
  expect_error(f(list(invariants=matrix(1)),"B","lsoda",cb,list()),"matrix")
})
test_that("sampled-grid audit flags negative states and broken invariants", {
  st <- c(N=10,P=0)
  a <- matrix(c(1,1),1,dimnames=list("total",names(st)))
  cfg <- nlrFlow:::.nl_ode_audit_config_10a(list(nonnegative=names(st),invariants=a),names(st),"lsoda",identity,list())
  good <- cbind(time=0:2,N=c(10,9,8),P=0:2)
  expect_true(all(nlrFlow:::.nl_ode_grid_audit_10a(good,st,cfg)$checks$status=="pass"))
  bad <- good; bad[3,3] <- -1
  expect_equal(nlrFlow:::.nl_ode_grid_audit_10a(bad,st,cfg)$checks$status,c("pass","fail","fail"))
})
test_that("refinement metric does not claim exact integration error", {
  cfg <- list(atol=1e-5,rtol=1e-4,factor=100)
  x <- cbind(time=0:2,B=c(1,2,3)); y <- x
  expect_identical(nlrFlow:::.nl_ode_refinement_10a(x,y,"B",cfg)$status,"pass")
  y[2,2] <- 2.1
  expect_identical(nlrFlow:::.nl_ode_refinement_10a(x,y,"B",cfg)$status,"fail")
})
test_that("native LSODA reference: logistic and two pool conservation", {
  skip_if_not_installed("deSolve")
  tt <- c(0,.1,.3,1,2,5,10,20,30)
  f <- function(t,y,p) list(p[1]*y*(1-y/p[2]))
  z <- nl_ode_solve(c(B=1),tt,f,c(r=.3,K=20),audit=list(refine=TRUE,nonnegative="B"))
  expect_equal(as.numeric(z[,"B"]),20/(1+19*exp(-.3*tt)),tolerance=1e-4)
  expect_identical(z$audit$status,"pass")
  expect_identical(summary(z)$audit$status,"pass")
  g <- function(t,y,p) list(c(-p[1]*y[1],p[1]*y[1]))
  a <- matrix(c(1,1),1,dimnames=list("total",c("N","P")))
  z <- nl_ode_solve(c(N=100,P=0),tt,g,c(k=.2),audit=list(refine=TRUE,nonnegative=c("N","P"),invariants=a))
  expect_equal(as.numeric(z[,"N"]),100*exp(-.2*tt),tolerance=1e-4)
  expect_equal(as.numeric(z[,"N"]+z[,"P"]),rep(100,length(tt)),tolerance=1e-7)
  expect_identical(z$audit$status,"pass")
  expect_identical(z$backend_record$scientific_validation,"not_established")
})
test_that("native audit does not clip invalid trajectories", {
  skip_if_not_installed("deSolve")
  f <- function(t,y,p) list(-1)
  z <- nl_ode_solve(c(B=1),0:2,f,NULL,audit=list(nonnegative="B"))
  expect_identical(z$audit$status,"fail")
  expect_equal(as.numeric(z[,"B"]),c(1,0,-1),tolerance=1e-6)
})
