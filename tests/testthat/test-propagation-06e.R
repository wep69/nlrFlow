test_that("Halton starts with the specified radical inverses", {
  h <- nlrFlow:::.nl_halton(5,2)
  expect_equal(h[,1],c(.5,.25,.75,.125,.625))
  expect_equal(h[,2],c(1/3,2/3,1/9,4/9,7/9))
})
test_that("legacy cubature remains exact for affine functions", {
  V <- matrix(c(1,.2,.2,2),2)
  r <- nl_propagate(c(a=1,b=2),V,identity)
  expect_equal(unname(r$mean),c(1,2))
  expect_equal(unname(r$covariance),V,tolerance=1e-10)
})
test_that("Gaussian simulation is reproducible and restores RNG", {
  set.seed(8); old <- .Random.seed
  a <- nl_propagate(c(a=0),matrix(1,1),identity,method="mc",n=128,batches=4)
  b <- nl_propagate(c(a=0),matrix(1,1),identity,method="mc",n=128,batches=4)
  expect_identical(a,b); expect_identical(.Random.seed,old)
  expect_equal(a$n_valid,512); expect_true(a$mean_mcse>=0)
})
test_that("random shifts give reproducible approximate lognormal moments", {
  r <- nl_propagate(c(logA=log(2)),matrix(.09,1),identity,method="qmc",n=1024,batches=8,
    transform=function(z)c(A=exp(unname(z[1]))),domain=function(z)z[1]>0)
  expect_equal(unname(r$mean),2*exp(.045),tolerance=.02)
  expect_true(all(r$transformed_points>0)); expect_true(r$interval[1,1]>0)
  expect_equal(dim(r$batch_means),c(8L,1L))
})
test_that("singular and zero Gaussian covariance are allowed", {
  r <- nl_propagate(c(a=2,b=3),matrix(0,2,2),identity,method="qmc",n=32,batches=4)
  expect_equal(unname(r$mean),c(2,3)); expect_equal(unname(r$covariance),matrix(0,2,2))
  expect_equal(r$covariance_rank,0)
})
test_that("domain violations are not silently resampled", {
  expect_error(nl_propagate(c(a=0),matrix(1,1),identity,domain=function(b)b[1]>=0),"domain rejected")
  expect_error(nl_propagate(c(a=0),matrix(1,1),identity,method="mc",n=64,batches=4,domain=function(b)b[1]>=0),"Propagation point")
})
test_that("result names must be invariant across points", {
  expect_error(nl_propagate(c(a=0),matrix(1,1),function(b) if(b[1]>0)c(x=1) else c(y=1)),"aligned")
})
test_that("simulation size and inputs are guarded", {
  expect_error(nl_propagate(c(a=0),matrix(1,1),identity,method="qmc",n=4),"integer")
  expect_error(nl_propagate(c(a=0),matrix(1,1),identity,method="mc",n=1000000,batches=4),"memory")
  expect_error(nl_propagate(c(a=0),matrix(-1,1),identity,method="mc"),"indefinite")
})
