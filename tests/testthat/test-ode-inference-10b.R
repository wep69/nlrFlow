test_that("dynamic inputs reject invalid parameter vectors and observation alignment", {
  f <- function(t,y,p) list(-exp(p[[1]])*y)
  expect_error(nl_ode_sensitivity(c(N=100),0:2,f,1),"named")
  d <- data.frame(time=c(0,1,3),state="N",value=1:3,sd=1)
  expect_error(nl_ode_fit(c(N=100),0:2,f,c(logk=-2),d),"match")
  d$time <- 0:2; d$sd[1] <- 0
  expect_error(nl_ode_fit(c(N=100),0:2,f,c(logk=-2),d),"positive sd")
})
test_that("analytic and numerical RHS sensitivities match decay and trajectory differences", {
  skip_if_not_installed("deSolve")
  t <- c(0,.2,1,2,4,8,12,20); p <- c(logk=log(.1)); y <- c(N=100)
  f <- function(t,y,p) list(-exp(p[[1]])*y)
  a <- function(t,y,p) matrix(-exp(p[[1]]),1,dimnames=list("N","N"))
  b <- function(t,y,p) matrix(-exp(p[[1]])*y,1,dimnames=list("N","logk"))
  z <- nl_ode_sensitivity(y,t,f,p,jac_state=a,jac_parm=b)
  u <- 100*exp(-.1*t); s <- -.1*t*u
  expect_equal(as.numeric(z$solution[,"N"]),u,tolerance=1e-6)
  expect_equal(as.numeric(z$sensitivity[,1,1]),s,tolerance=1e-6)
  for(m in c("forward","finite_difference")) {
    q <- nl_ode_sensitivity(y,t,f,p,method=m)
    expect_equal(as.numeric(q$sensitivity[,1,1]),s,tolerance=1e-4)
  }
  expect_error(nl_ode_sensitivity(y,t,f,p,jac_state=function(t,y,p) matrix(1,1)),"dimnames")
})
test_that("two pool sensitivity conserves total mass", {
  skip_if_not_installed("deSolve")
  f <- function(t,y,p) {v <- exp(p[[1]])*y[[1]]; list(c(-v,v))}
  z <- nl_ode_sensitivity(c(N=100,P=0),0:10,f,c(logk=log(.2)))
  expect_equal(as.numeric(rowSums(z$solution[,c("N","P")])),rep(100,11),tolerance=1e-7)
  expect_equal(as.numeric(rowSums(z$sensitivity[,,1])),rep(0,11),tolerance=1e-7)
})
test_that("dynamic likelihood recovers logistic parameters with row identity", {
  skip_if_not_installed("deSolve")
  t <- c(0,.2,1,2,4,8,12,20)
  f <- function(t,y,p) list(exp(p[[1]])*y*(1-y/exp(p[[2]])))
  d <- data.frame(time=t,state="B",value=20/(1+19*exp(-.3*t)),sd=.5)
  d <- d[c(8,1,4,2,5,6,7,3,4),]
  z <- nl_ode_fit(c(B=1),t,f,log(c(r=.28,K=19)),d,control=list(reltol=1e-13,maxit=200))
  expect_equal(exp(z$coefficients),c(r=.3,K=20),tolerance=1e-4)
  expect_equal(z$observations$time,d$time)
  expect_equal(z$observations$predicted,d$value,tolerance=1e-4)
  expect_identical(z$gradient_check$status,"pass")
  expect_equal(z$rank,2)
  expect_equal(z$covariance,solve(z$information),tolerance=1e-5)
})
test_that("confounding and invalid supplied derivatives withhold local covariance", {
  skip_if_not_installed("deSolve")
  t <- 0:8; f <- function(t,y,p) list(-exp(sum(p))*y)
  d <- data.frame(time=t,state="N",value=100*exp(-.1*t),sd=1)
  z <- nl_ode_fit(c(N=100),t,f,log(c(a=.2,b=.5)),d)
  expect_equal(z$rank,1);expect_null(z$covariance)
  f <- function(t,y,p) list(-exp(p[[1]])*y)
  bad <- function(t,y,p) matrix(0,1,dimnames=list("N","logk"))
  z <- nl_ode_fit(c(N=100),t,f,c(logk=log(.1)),d,jac_parm=bad)
  expect_identical(z$gradient_check$status,"fail");expect_null(z$covariance)
})
