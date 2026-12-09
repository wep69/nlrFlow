.gnls07_data <- function() {
  set.seed(712)
  x <- rep(seq(1,12,length.out=16),6)
  data.frame(x=x,time=rep(1:16,6),g=factor(rep(1:6,each=16)),
             y=9*x/(3+x)+rnorm(length(x),sd=.12*sqrt(x)))
}
.gnls07_fit <- function(d,...) {
  nl_fit(y~a*x/(b+x),d,start=list(a=8,b=2.5),engine="gnls",...)
}
test_that("GNLS constant variance plug-in covariance agrees with native", {
  skip_if_not_installed("nlme")
  d <- .gnls07_data(); f <- .gnls07_fit(d)
  expect_identical(f$provenance$sample$status,"full_input_gnls")
  expect_equal(vcov(f),stats::vcov(f$fit),tolerance=.005)
  expect_equal(nl_confint(f)$se,unname(sqrt(diag(vcov(f)))))
  expect_error(vcov(f,type="HC3"),"plug-in")
})
test_that("GNLS varFixed uses residual SD and not NLS case weights", {
  skip_if_not_installed("nlme")
  d <- .gnls07_data(); f <- .gnls07_fit(d,weights=nlme::varFixed(~x))
  z <- vcov(f,details=TRUE)
  expect_identical(z$variance_class,"varFixed")
  expect_equal(z$residual_sd,as.numeric(f$fit$sigma*sqrt(d$x)))
  expect_equal(vcov(f),stats::vcov(f$fit),tolerance=.005)
  expect_error(nl_boot(f,R=5),"convergence|alignment|NLS|refit")
})
test_that("GNLS grouped AR1 with fixed correlation is row aligned", {
  skip_if_not_installed("nlme")
  d <- .gnls07_data(); d <- d[order(d$time,d$g),]
  f <- .gnls07_fit(d,weights=nlme::varFixed(~x),correlation=nlme::corAR1(.25,form=~time|g,fixed=TRUE))
  z <- vcov(f,details=TRUE); dg <- nl_diagnose(f)
  expect_equal(z$correlation_parameter,.25)
  expect_identical(z$row_map$row_id,rownames(d))
  expect_length(dg$acf_by_group,6)
  expect_equal(sum(dg$normalized^2),nrow(d)-2,tolerance=.005)
  expect_equal(z$logLik_reconstructed,z$logLik_native,tolerance=.005)
})
test_that("GNLS CAR1 and compound symmetry geometry is explicit", {
  skip_if_not_installed("nlme")
  d <- .gnls07_data(); d$time <- d$time^1.2
  f <- .gnls07_fit(d,correlation=nlme::corCAR1(.35,form=~time|g,fixed=TRUE))
  expect_identical(vcov(f,details=TRUE)$correlation,"corCAR1")
  expect_true(all(lengths(nl_diagnose(f)$acf_by_group)==0))
  h <- .gnls07_fit(d,correlation=nlme::corCompSymm(.1,form=~1|g,fixed=TRUE))
  expect_identical(vcov(h,details=TRUE)$correlation,"corCompSymm")
})
test_that("GNLS mean prediction separates new observation uncertainty", {
  skip_if_not_installed("nlme")
  f <- .gnls07_fit(.gnls07_data(),weights=nlme::varFixed(~x))
  nd <- data.frame(x=c(2,4,8))
  a <- nl_predict(f,nd,interval="confidence",method="delta")
  b <- nl_predict(f,nd,interval="confidence",method="delta",band="simultaneous")
  expect_true(all(b$.upper-b$.lower>a$.upper-a$.lower))
  expect_error(nl_predict(f,nd,interval="prediction",method="delta"),"mean confidence")
  expect_error(nl_predict(f,data.frame(x=100),interval="confidence",method="delta",allow_extrapolation=FALSE),"outside")
})
test_that("GNLS provenance changes and unsupported grouping are refused", {
  skip_if_not_installed("nlme")
  f <- .gnls07_fit(.gnls07_data()); f$fit$varBeta[1,1] <- 1
  expect_error(vcov(f),"provenance")
  d <- .gnls07_data(); g <- .gnls07_fit(d,correlation=nlme::corAR1(.2,form=~1|g,fixed=TRUE))
  expect_error(vcov(g),"explicit time")
})

test_that("GNLS estimated variance and correlation are recorded separately", {
  skip_if_not_installed("nlme")
  d <- utils::read.csv(system.file("metadata","gnls_07A","07A_reference_data.csv",package="nlrFlow"))
  d <- subset(d,scenario=="varPower_AR1"); d$g <- factor(d$group)
  f <- .gnls07_fit(d,weights=nlme::varPower(form=~x),correlation=nlme::corAR1(form=~time|g))
  z <- vcov(f,details=TRUE)
  expect_identical(z$variance_class,"varPower")
  expect_true(all(is.finite(z$variance_parameters)))
  expect_true(is.finite(z$correlation_parameter))
  expect_equal(z$logLik_reconstructed,z$logLik_native,tolerance=.005)
})
