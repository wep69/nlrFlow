test_that("local Laplace agrees with conjugate conditional nonlinear amplitude", {
  x <- 1:6; y <- c(2,4,6,7,8,9); g <- 1-exp(-.3*x)
  v <- 1/(sum(g^2)+.01); m <- v*sum(g*y)
  f <- function(p) sum((y-p[1]*g)^2)/2+p[1]^2/200
  z <- nl_bayes_approx(f,start=c(A=8))$fit
  expect_equal(unname(z$mode),m,tolerance=1e-5)
  expect_equal(unname(z$covariance[1,1]),v,tolerance=1e-5)
  expect_lt(z$diagnostics$max_abs_quadratic_error,1e-4)
})
test_that("local Gaussian retains correlation and detects invalid geometry", {
  H <- matrix(c(4,1,1,3),2); m <- c(a=2,b=1)
  f <- function(p) drop(crossprod(p-m,H%*%(p-m)))/2
  z <- nl_bayes_approx(f,start=c(a=0,b=0),gradient=function(p) as.numeric(H%*%(p-m)))$fit
  expect_equal(unname(z$covariance),solve(H),tolerance=1e-5)
  expect_equal(z$mode,m,tolerance=1e-5)
  expect_error(nl_bayes_approx(function(p) 1,start=c(a=0)),"Hessian")
  expect_error(nl_bayes_approx(f,start=c(0,0)),"named")
  expect_error(nl_bayes_approx(f,"advi",start=c(a=0,b=0)),"ADVI requires")
})
test_that("log-coordinate density includes user Jacobian and reports nonquadratic probes", {
  z <- nl_bayes_approx(function(p) 2*exp(p[1])-2*p[1],start=c(log_theta=.1))$fit
  expect_equal(unname(z$mode),0,tolerance=1e-4)
  expect_equal(unname(z$covariance[1,1]),.5,tolerance=1e-4)
  expect_gt(z$diagnostics$max_abs_quadratic_error,.1)
})
test_that("native diagnostics remain uninterpreted or explicitly unavailable", {
  z <- nlrFlow:::.nl_approx_diagnostic(list(diagnose=function() {cat('native'); 7}))
  expect_identical(z$status,"returned_uninterpreted"); expect_equal(z$value,7)
  expect_identical(nlrFlow:::.nl_approx_diagnostic(list())$status,"unavailable")
  expect_identical(nlrFlow:::.nl_approx_diagnostic(list(diagnose=function() stop('failure')))$status,"failed")
  expect_error(nl_bayes_approx(list(),"laplace",laplace=FALSE),"controlled")
  expect_error(nl_bayes_approx(list(),"laplace",variational_family="fullrank"),"only for ADVI")
})
test_that("ABC fixed cutoff preserves ties, failures and RNG state", {
  prior <- function(n) cbind(a=seq_len(n)); sim <- function(p) unname(p[1])
  set.seed(101); old <- .Random.seed
  z <- nl_abc(50,sim,prior,identity,n_sim=100,scale=1,epsilon=2)
  expect_equal(sort(z$accepted_ids),48:52); expect_equal(z$diagnostics$n_cutoff_ties,2)
  expect_equal(z$acceptance_rate,.05); expect_identical(.Random.seed,old)
  bad <- function(p) if(p[1]==1) NA_real_ else unname(p[1])
  expect_error(nl_abc(50,bad,prior,identity,n_sim=100,scale=1,epsilon=2,strict=TRUE),"strict ABC")
  expect_match(nl_abc(50,bad,prior,identity,n_sim=100,scale=1,epsilon=2)$diagnostics$status,"incomplete")
  expect_error(nl_abc(0,sim,prior,identity,n_sim=100,scale=1,epsilon=0),"No simulations")
  expect_error(nl_abc(0,sim,prior,identity,n_sim=100,epsilon=-1),"epsilon")
})
test_that("ABC distance avoids spurious square overflow", {
  z <- nlrFlow:::.nl_abc_distance(rbind(c(1e200,1e200),c(0,0),c(Inf,0)))
  expect_equal(z[1]/1e200,sqrt(2)); expect_equal(z[2],0); expect_true(is.infinite(z[3]))
})
