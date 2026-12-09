# Native tests prepared; not executed in the authoring environment.
.fixture_11c <- function() {
  d <- expand.grid(x=1:12,tr=0:2,rep=1:5)
  d$y <- (8+2*d$tr)*d$x/(2+d$x)+.03*sin(seq_len(nrow(d)))
  f <- nl_fit(y~(a+c1*tr)*x/(b+x),d,start=list(a=7,c1=1,b=1.5),engine="nls")
  r <- data.frame(x=c(2L,5L,8L),tr=0L)
  list(f=f,r=r,a=transform(r,tr=1L),b=transform(r,tr=2L))
}
test_that("common fit estimates point, area and interval slopes in one family", {
  z <- .fixture_11c(); f <- z$f; x <- z$r$x; b <- coef(f)
  out <- nl_curve_contrast(f,"x",list(one=z$a,two=z$b),z$r,c("response","AUC","rate"))
  delta <- unname(b['c1']*x/(b['b']+x))
  expect_equal(out$contrasts$estimate,c(delta,sum(diff(x)*(head(delta,-1)+tail(delta,-1))/2),diff(delta)/diff(x),2*delta,2*sum(diff(x)*(head(delta,-1)+tail(delta,-1))/2),2*diff(delta)/diff(x)),tolerance=1e-6)
  expect_equal(nrow(out$contrasts),12L)
  expect_equal(out$contrasts$p_adjusted,p.adjust(out$contrasts$p_value,"holm"))
  expect_equal(out$wald$se,sqrt(diag(out$contrast_covariance)))
  expect_true(all(out$contrasts$bonferroni_upper>=out$contrasts$upper))
})
test_that("point contrast retains full shared-fit covariance", {
  z <- .fixture_11c(); f <- z$f; x <- z$r$x; b <- coef(f)
  J <- matrix(0,length(x),length(b),dimnames=list(NULL,names(b)))
  J[,"c1"] <- x/(b['b']+x); J[,"b"] <- -b['c1']*x/(b['b']+x)^2
  out <- nl_curve_contrast(f,"x",list(one=z$a),z$r,"response")
  expect_equal(unname(out$contrast_covariance),unname(J%*%vcov(f)%*%t(J)),tolerance=1e-6)
  expect_error(nl_curve_contrast(f,"x",list(one=z$a),z$r,c("response","AUC"),joint=TRUE),"rank deficient")
})
test_that("ratio uses log covariance and back-transformed limits", {
  z <- .fixture_11c(); b <- coef(z$f)
  out <- nl_curve_contrast(z$f,"x",list(one=z$a),z$r,c("response","AUC"),scale="ratio")
  expect_equal(out$contrasts$estimate,rep(unname((b['a']+b['c1'])/b['a']),4),tolerance=1e-6)
  expect_equal(out$contrasts$lower,exp(out$wald$lower))
  expect_equal(out$analysis_scale,"log_ratio")
  expect_equal(out$contrasts$null,rep(1,4))
  expect_error(nl_curve_contrast(z$f,"x",list(one=z$a),z$r,"rate",scale="ratio"),"Rate ratios")
})
test_that("support is conditional on observed fixed covariates and aligned grids", {
  d <- expand.grid(x=1:12,tr=0:1,rep=1:5); d <- d[d$tr==0|d$x>=5,]
  d$y <- (8+2*d$tr)*d$x/(2+d$x)+.03*sin(seq_len(nrow(d)))
  f <- nl_fit(y~(a+c1*tr)*x/(b+x),d,start=list(a=7,c1=1,b=1.5),engine="nls")
  r <- data.frame(x=c(2L,5L,8L),tr=0L); a <- transform(r,tr=1L)
  expect_error(nl_curve_contrast(f,"x",list(one=a),r),"within-stratum")
  a$x <- c(5L,6L,8L); expect_error(nl_curve_contrast(f,"x",list(one=a),r),"identical")
  r$x <- a$x; a$tr <- c(0L,1L,1L)
  expect_error(nl_curve_contrast(f,"x",list(one=a),r),"fixed")
})
test_that("nonpositive response ratios are rejected", {
  d <- expand.grid(x=1:12,tr=0:1,rep=1:5)
  d$y <- (-8+2*d$tr)*d$x/(2+d$x)+.03*sin(seq_len(nrow(d)))
  f <- nl_fit(y~(a+c1*tr)*x/(b+x),d,start=list(a=-7,c1=1,b=1.5),engine="nls")
  r <- data.frame(x=c(2L,5L,8L),tr=0L); a <- transform(r,tr=1L)
  expect_error(nl_curve_contrast(f,"x",list(one=a),r,"response",scale="ratio"),"positive")
})
