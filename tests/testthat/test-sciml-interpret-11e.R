.make_11e <- function(t=c(0,1,4),known=rep(2,length(t)),neural=rep(-1,length(t)),n=length(t),seed=1) {
  p <- data.frame(time=t,y_observed=seq_along(t),y_predicted=seq_along(t))
  d <- data.frame(time=t,state="y",observed=p$y_observed,fitted=p$y_predicted,
    known=known,neural=neural,total=known+neural)
  structure(list(states="y",predictions=p,decomposition=d,data=p[c("time","y_observed")],
    spec=list(config=list(training_n=n,seed=seed))),class="nlr_ude")
}
test_that("time-weighted signed and magnitude contributions expose cancellation", {
  a <- nl_sciml_interpret(.make_11e())$contributions
  expect_equal(a$known_integral,8); expect_equal(a$neural_integral,-4)
  expect_equal(a$total_integral,4); expect_equal(a$neural_fraction,1/3)
  expect_equal(a$cancellation_fraction,2/3)
  expect_equal(nl_sciml_interpret(.make_11e(neural=rep(-2,3)))$contributions$cancellation_fraction,1)
})
test_that("partitions exclude boundary interval and undefined fractions are explicit", {
  a <- nl_sciml_interpret(.make_11e(t=c(0,1,4,5),n=2))$contributions
  expect_equal(a$duration,c(1,1)); expect_equal(a$known_integral,c(2,2))
  b <- nl_sciml_interpret(.make_11e(n=2))$contributions
  expect_true(is.na(b$neural_fraction[b$partition=="holdout"]))
  c <- nl_sciml_interpret(.make_11e(known=rep(0,3),neural=rep(0,3)))$contributions
  expect_true(is.na(c$neural_fraction)); expect_true(is.na(c$cancellation_fraction))
})
test_that("decomposition identities and duplicate keys are checked", {
  z <- .make_11e(); z$decomposition$total[1] <- 3
  expect_error(nl_sciml_interpret(z),"closure")
  z <- .make_11e(); z$decomposition$fitted[1] <- 8
  expect_error(nl_sciml_interpret(z),"align")
  z <- .make_11e(); z$decomposition$time[2] <- 0
  expect_error(nl_sciml_interpret(z),"keys")
  z <- .make_11e(); z$decomposition$neural[1] <- Inf
  expect_error(nl_sciml_interpret(z),"nonfinite")
})
test_that("seed comparisons do not mistake identical predictions for identical mechanisms", {
  x <- .make_11e(); y <- .make_11e(known=rep(3,3),neural=rep(-2,3),seed=2)
  a <- nl_sciml_interpret(x,list(y))$seed_comparisons
  expect_equal(a$prediction_RMS_difference,0); expect_equal(a$neural_RMS_difference,1)
  expect_error(nl_sciml_interpret(x,list(x)),"distinct seeds")
  y$data$y_observed[1] <- 100
  expect_error(nl_sciml_interpret(x,list(y)),"identical")
})
test_that("PINN depths and baseline comparisons remain separate", {
  q <- data.frame(time=rep(0:2,2),depth=rep(c(10,30),each=3),observed=.25,
    predicted=c(.24,.25,.26,.21,.22,.23))
  a <- nl_sciml_interpret(structure(list(response="theta",predictions=q),class="nlr_pinn"))
  expect_equal(a$metrics$depth,c(10,30)); expect_equal(a$metrics$RMSE,c(sqrt(2/3)*.01,sqrt(.0029/3)))
  expect_null(a$contributions)
  z <- .make_11e(t=0:3,n=2); z$predictions$y_mechanistic <- z$predictions$y_observed+2
  z$predictions$y_predicted <- z$predictions$y_observed+1
  z$decomposition$fitted <- z$predictions$y_predicted
  expect_equal(nl_sciml_interpret(z)$metrics$RMSE_gain,c(1,1))
})
test_that("sampled contribution summaries match independent CSV fixtures", {
  root <- system.file("metadata","validation_11E",package="nlrFlow")
  f <- utils::read.csv(file.path(root,"11E_sampled_fixtures.csv"))
  ref <- utils::read.csv(file.path(root,"11E_contribution_reference.csv"),na.strings="nan")
  for(j in seq_len(nrow(ref))) {
    d <- f[f$case==ref$case[j],]
    a <- nl_sciml_interpret(.make_11e(d$time,d$known,d$neural))$contributions
    for(k in setdiff(names(ref),"case")) expect_equal(a[[k]],ref[[k]][j],tolerance=1e-12)
  }
})
