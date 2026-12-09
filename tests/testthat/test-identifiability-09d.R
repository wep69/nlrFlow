test_that("conditional Gaussian information uses weights and supplied SD", {
  J <- cbind(a=c(1,2,3),b=c(1,0,1))*sqrt(c(1,2,3))
  z <- nlrFlow:::.nl_information_screen(J,.2)
  expect_equal(z$matrix,crossprod(J)/.04,tolerance=1e-12)
  expect_equal(z$rank,2L)
  expect_error(nlrFlow:::.nl_information_screen(J,0),"positive")
  expect_equal(nlrFlow:::.nl_information_screen(J)$matrix,crossprod(J))
})
test_that("step refinement retains aliases and detects an unstable column", {
  d <- data.frame(x=1:6,y=0)
  z <- nl_structural_identify(y~(a+b)*x,d,c(a=1,b=2),rel_step=1e-5)
  expect_equal(z$rank,1L); expect_true(z$step_check$stable)
  J <- cbind(a=1:3,b=3:1); K <- J; K[,2] <- J[,2]*2
  expect_false(nlrFlow:::.nl_step_screen(J,K,1e-8)$stable)
})
test_that("Morris Monte Carlo resampling preserves whole trajectories and RNG", {
  set.seed(94); saved <- .Random.seed
  R <- rbind(a=c(0,2),b=c(0,3))
  z <- nl_sensitivity(function(p) 2*p[1]+3*p[2],R,"morris",n=30,B=20)
  expect_equal(z$indices$mu,c(4,9),tolerance=1e-10)
  expect_equal(z$monte_carlo$valid,20L); expect_lt(max(z$monte_carlo$mcse),1e-10)
  expect_identical(.Random.seed,saved)
})
test_that("Sobol paired resampling retains an inactive parameter", {
  z <- nl_sensitivity(function(p) p[1],rbind(a=c(0,1),b=c(0,1)),"sobol",n=3000,B=30,seed=41)
  expect_equal(z$indices$S1[2],0); expect_equal(z$indices$ST[2],0)
  expect_true(all(is.finite(z$monte_carlo$mcse))); expect_equal(z$monte_carlo$valid,30L)
  expect_lt(abs(z$indices$ST[1]-1),.1)
})
test_that("local step evidence is not a Monte Carlo error", {
  z <- nl_sensitivity(function(p) p[1]^3,rbind(a=c(0,2)),"local",delta=.05)
  expect_equal(z$indices$sensitivity,3.01,tolerance=1e-12)
  expect_equal(z$step_check$refined,3.0025,tolerance=1e-12)
  expect_error(nl_sensitivity(sum,rbind(a=c(0,1)),"local",B=10),"Morris/Sobol")
})
test_that("optimal design rank uses sensitivity rows before squaring", {
  z <- nl_design(y~a+b*x,data.frame(x=0,y=0),c(a=1,b=1),"x",0:4,2)
  expect_equal(z$information_rank,2L); expect_true(z$full_rank)
  expect_equal(sort(z$selected),c(0,4))
  expect_equal(z$information,crossprod(cbind(a=1,b=z$selected)),tolerance=1e-6)
})
