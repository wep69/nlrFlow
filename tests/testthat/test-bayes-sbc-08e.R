test_that("SBC fixes replicate and draw counts, and restores the random stream", {
  p <- function() c(A=rnorm(1)); sim <- function(t) rnorm(1,t[1],1)
  f <- function(data,n_draws,seed) list(draws=cbind(A=rnorm(n_draws,data/2,sqrt(.5))),status="ok",dependence="iid")
  set.seed(91); saved <- .Random.seed
  z <- nl_sbc(p,sim,list(exact=f,other=f),n_sim=20,n_draws=18,bins=7,seed=9)
  expect_identical(.Random.seed,saved)
  expect_equal(nrow(z$attempts),40); expect_equal(nrow(z$ranks),40)
  expect_equal(z$ranks$truth[z$ranks$method=="exact"],z$ranks$truth[z$ranks$method=="other"])
  expect_equal(sum(z$histogram$observed),40)
  expect_equal(z$histogram$null_probability[1:7],tabulate(1+floor((0:18)*7/19),7)/19)
  expect_equal(z,nl_sbc(p,sim,list(exact=f,other=f),n_sim=20,n_draws=18,bins=7,seed=9))
})

test_that("Randomized ties stay within the tie interval", {
  z <- nl_sbc(function() c(x=0),function(t) 1,list(exact=function(data,n_draws,seed)
    list(draws=cbind(x=rep(0,n_draws)),status="ok",dependence="iid")),n_sim=100,n_draws=9)
  expect_true(all(z$ranks$less==0 & z$ranks$ties==9))
  expect_true(all(z$ranks$rank>=0 & z$ranks$rank<=9)); expect_gt(length(unique(z$ranks$rank)),1)
  expect_equal(z$coverage$null_mass,1)
})

test_that("Failures, warnings, and dependence prevent reference envelopes", {
  p <- function() c(x=0); s <- function(t) 1
  bad <- function(data,n_draws,seed) stop("failure")
  dep <- function(data,n_draws,seed) list(draws=cbind(x=rep(1,n_draws)),status="ok",dependence="dependent")
  warn <- function(data,n_draws,seed) {warning("review"); list(draws=cbind(x=rep(1,n_draws)),status="ok",dependence="iid")}
  diag <- function(data,n_draws,seed) list(draws=cbind(x=rep(1,n_draws)),status="divergence",dependence="iid")
  z <- nl_sbc(p,s,list(bad=bad,dep=dep,warn=warn,diag=diag),n_sim=4,n_draws=9)
  expect_equal(nrow(z$attempts),16); expect_true(all(is.na(z$histogram$upper)))
  expect_true(all(z$screen$status=="incomplete_or_dependent")); expect_equal(z$screen$failed,c(4,0,0,4))
  expect_equal(z$screen$warning_attempts,c(0,0,4,0)); expect_equal(nrow(z$ranks),12)
  fail <- nl_sbc(function() stop("prior error"),s,list(bad=bad),n_sim=4,n_draws=9)
  expect_equal(nrow(fail$ranks),0); expect_equal(fail$screen$failed,4)
})

test_that("Callback names and dimensions are validated; data-dependent quantities work", {
  p <- function() c(a=0,b=1); s <- function(t) 2
  f <- function(data,n_draws,seed) list(draws=cbind(b=rep(1,n_draws),a=rep(0,n_draws)),status="ok",dependence="iid")
  q <- function(t,d) c(sum=sum(t),loglik=unname(-(d-t["a"])^2))
  z <- nl_sbc(p,s,list(f=f),n_sim=4,n_draws=9,quantity=q)
  expect_equal(nrow(z$ranks),8); expect_true(all(z$ranks$ties==9))
  bad <- function(data,n_draws,seed) list(draws=cbind(c=rep(1,n_draws)),status="ok",dependence="iid")
  zz <- nl_sbc(p,s,list(bad=bad),n_sim=4,n_draws=9)
  expect_equal(zz$screen$failed,4)
  expect_error(nl_sbc(p,s,list(f=f),n_sim=4,n_draws=9,bins=11),"rank resolution")
})

test_that("A strong systematic rank deviation is flagged", {
  z <- nl_sbc(function() c(x=0),function(t) 0,list(biased=function(data,n_draws,seed)
    list(draws=cbind(x=rep(1,n_draws)),status="ok",dependence="iid")),n_sim=100,n_draws=99)
  expect_equal(z$screen$status,"rank_deviation"); expect_equal(z$coverage$rank_coverage,0)
  expect_equal(z$histogram$observed[1],100); expect_equal(sum(z$histogram$expected),100)
})
