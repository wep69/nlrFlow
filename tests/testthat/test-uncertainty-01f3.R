# Deterministic fixtures and regression tests, pending execution in R.
.fixture_01f3 <- function(weighted=FALSE) {
  x <- rep(seq(1,12,length.out=10),6)
  d <- data.frame(x=x,y=8*x/(2+x)+.08*sin(seq_along(x)),g=rep(letters[1:6],each=10),w=rep(seq(1,3,length.out=10),6))
  if(weighted) {
    nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",weights=d$w)
  } else {
    nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls")
  }
}
test_that("weighted residual scale and centered standardized residuals are correct", {
  f <- .fixture_01f3(TRUE); e <- nlrFlow:::.nl_error_model(f,"inverse_variance")
  raw <- f$data$y-as.numeric(fitted(f))
  expect_equal(e$sigma,sqrt(sum(f$data$w*raw^2)/stats::df.residual(f)))
  expect_equal(mean(e$centered),0,tolerance=1e-12)
  expect_error(nl_boot(f,R=2,type="parametric"),"model-specific error adapter")
})
test_that("weighted bootstrap requires explicit error model and preserves accepted draws", {
  f <- .fixture_01f3(TRUE)
  for(t in c("residual","parametric","wild")) {
    b <- nl_boot(f,R=12,type=t,error_model="inverse_variance",seed=42)
    expect_equal(nrow(b$coefficients),12L)
    expect_equal(b$n_valid,sum(b$converged))
    expect_true(b$n_valid>=2)
    expect_true(all(is.finite(b$coefficients[b$converged,,drop=FALSE])))
  }
})
test_that("cluster column and aligned vector produce the same resamples", {
  f <- .fixture_01f3()
  b <- nl_boot(f,R=12,type="cluster",cluster="g",seed=7)
  c <- nl_boot(f,R=12,type="cluster",cluster=f$data$g,seed=7)
  expect_equal(b$coefficients,c$coefficients)
  expect_identical(b$cluster_ids,f$data$g)
  expect_error(nl_boot(f,R=2,type="cluster",cluster=rep(1,nrow(f$data))),"at least two")
})
test_that("bootstrap identity and zero valid draws are enforced", {
  f <- .fixture_01f3(); b <- nl_boot(f,R=12)
  g <- f; g$data$y[1] <- g$data$y[1]+.1
  expect_error(nl_confint(g,"bootstrap",boot=b),"does not match|provenance or input data changed")
  b$converged[] <- FALSE
  expect_error(nl_confint(f,"bootstrap",boot=b),"Bootstrap payload changed")
})
test_that("Wald uses residual t critical values", {
  f <- .fixture_01f3(); ci <- nl_confint(f)
  expect_equal(ci$upper-ci$estimate,unname(stats::qt(.975,stats::df.residual(f))*sqrt(diag(vcov(f)))))
  expect_error(nl_confint(f,level=1),"strictly between")
})
test_that("BCa uses complete independent cluster jackknife", {
  f <- .fixture_01f3(); b <- nl_boot(f,R=199,type="cluster",cluster="g",seed=3)
  ci <- suppressWarnings(nl_confint(f,"bootstrap",boot=b,bootstrap_interval="bca"))
  expect_equal(ci$n_jackknife,rep(6L,nrow(ci)))
  expect_true(all(ci$lower<=ci$upper))
  b$type <- "wild"
  expect_error(suppressWarnings(nl_confint(f,"bootstrap",boot=b,bootstrap_interval="bca")),"Bootstrap payload changed")
})
test_that("BCa symmetric reference and degenerate acceleration", {
  b <- seq(-2,2,length.out=101); j <- c(-2,-1,0,1,2)
  expect_equal(nlrFlow:::.nl_bca_limits(b,0,j,.95),as.numeric(stats::quantile(b,c(.025,.975))),tolerance=1e-12)
  expect_error(nlrFlow:::.nl_bca_limits(b,0,rep(1,5),.95),"acceleration undefined")
})
test_that("simultaneous finite-grid bands use a common maximum statistic", {
  d <- rbind(c(-2,0,2),c(1,-1,0)); center <- c(0,0)
  lim <- nlrFlow:::.nl_curve_limits(d,center,.95,"simultaneous")
  expect_equal(lim[,1],-lim[,2])
  expect_equal(lim[,2]/sqrt(rowMeans(d^2)),rep(1.224744871391589,2),tolerance=1e-12)
  f <- .fixture_01f3(); z <- nl_predict(f,newdata=data.frame(x=c(2,4,6)),interval="confidence",nsim=199,band="simultaneous")
  expect_identical(attr(z,"uncertainty")$band,"simultaneous")
  expect_error(nl_predict(f,interval="prediction",band="simultaneous"),"only for mean")
})
test_that("weighted prediction requires new-observation weights", {
  f <- .fixture_01f3(TRUE); d <- data.frame(x=c(4,4))
  expect_error(nl_predict(f,d,interval="prediction",nsim=199,error_model="inverse_variance"),"Supply prediction_weights")
  z <- nl_predict(f,d,interval="prediction",nsim=3000,error_model="inverse_variance",prediction_weights=c(1,4))
  expect_gt(z$.upper[1]-z$.lower[1],z$.upper[2]-z$.lower[2])
  expect_equal(nrow(z),2L)
})
test_that("a single prediction row retains dimensions and invalid domains fail", {
  f <- .fixture_01f3(); z <- nl_predict(f,data.frame(x=4),interval="confidence",nsim=199)
  expect_equal(nrow(z),1L); expect_true(is.finite(z$.lower))
  expect_error(nl_boot(f,R=1.5),"integer")
  expect_error(nl_predict(f,interval="confidence",nsim=1),"integer")
})
