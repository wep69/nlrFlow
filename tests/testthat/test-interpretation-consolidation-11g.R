# Native integration tests: prepared, not executed in the authoring environment.
.fixture_11g <- function(scale="ratio",quantities=c("response","AUC")) {
  d <- expand.grid(x=1:12,tr=0:1,rep=1:5)
  d$y <- (8+2*d$tr)*d$x/(2+d$x)+.03*sin(seq_len(nrow(d)))
  fit <- nl_fit(y~(a+c1*tr)*x/(b+x),d,start=list(a=7,c1=1,b=1.5),engine="nls")
  r <- data.frame(x=c(2L,5L,8L),tr=0L)
  nl_curve_contrast(fit,"x",list(treatment=transform(r,tr=1L)),r,quantities,scale=scale)
}
test_that("typed ratio contrasts inherit analysis scale and retain identities", {
  a <- .fixture_11g()
  z <- nl_practical_effect(a,log(.9),log(1.1),adjust="none")
  raw <- nl_practical_effect(a$wald,log(.9),log(1.1),scale="log_ratio",adjust="none")
  expect_identical(z$scale,"log_ratio")
  expect_equal(z$summary$estimate,raw$summary$estimate)
  expect_equal(z$summary$p_equivalence,raw$summary$p_equivalence)
  expect_identical(z$summary$target,a$contrasts$target)
  expect_identical(z$summary$quantity,a$contrasts$quantity)
  expect_identical(z$summary$x_from,a$contrasts$x_from)
  expect_error(nl_practical_effect(a,-.1,.1,scale="difference"),"disagrees")
  expect_error(nl_practical_effect(a,-.1,.1,method="posterior"),"require method")
})
test_that("mixed additive quantities require individual margins", {
  a <- .fixture_11g("difference")
  expect_error(nl_practical_effect(a,-.3,.3),"per-row")
  n <- nrow(a$wald); lo <- rep(-.3,n); hi <- rep(.3,n)
  lo[a$contrasts$quantity=="AUC"] <- -2; hi[a$contrasts$quantity=="AUC"] <- 2
  z <- nl_practical_effect(a,lo,hi)
  expect_equal(z$summary$lower_margin,lo)
  expect_equal(z$summary$upper_margin,hi)
  expect_equal(z$summary$estimate,a$wald$estimate)
})
test_that("typed contrast rejects altered estimates or missing analysis scale", {
  a <- .fixture_11g(); a$contrasts$estimate[1] <- 2*a$contrasts$estimate[1]
  expect_error(nl_practical_effect(a,log(.9),log(1.1)),"disagree")
  a <- .fixture_11g(); a$analysis_scale <- NULL
  expect_error(nl_practical_effect(a,-.1,.1),"Invalid stored")
})
test_that("parameter interpretation and curve geometry retain matching landmarks", {
  p <- c(Asym=20,xmid=12,scal=3)
  a <- nl_interpret_parameters("logistic",p,"day","g",c(0,30))
  b <- nl_curve_features("logistic",p,seq(0,30,length.out=101),10,"day","g")
  expect_identical(a$locations,b$landmarks)
  expect_identical(nl_table(b,section="landmarks"),a$locations)
})
test_that("typed relevance report and CSV preserve contrast labels", {
  z <- nl_practical_effect(.fixture_11g(),log(.9),log(1.1))
  p <- tempfile(fileext=".md"); csv <- tempfile(fileext=".csv"); on.exit(unlink(c(p,csv)))
  nl_report(z,p,include_session=FALSE)
  expect_true(any(grepl("log_ratio",readLines(p),fixed=TRUE)))
  expect_true(any(grepl("treatment",readLines(p),fixed=TRUE)))
  nl_table(z,render="csv",file=csv)
  expect_equal(read.csv(csv)$quantity,z$summary$quantity)
  expect_identical(nl_table(z),z$summary)
})
