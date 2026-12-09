# Frozen deterministic examples. R execution required; not run during static build.
.fit_fixture_01f1 <- function() {
  x <- seq(0.5, 12, length.out=30)
  data.frame(x=x,y=8*x/(2+x)+0.07*sin(x*3),w=seq(1,3,length.out=length(x)))
}

test_that("weighted NLS preserves arguments on same and duplicated rows", {
  d <- .fit_fixture_01f1()
  control <- stats::nls.control(maxiter=120,tol=1e-7)
  fit <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",weights=d$w,control=control)
  expect_identical(fit$fit_status$state,"converged")
  expect_equal(fit$fit_spec$args$control,control)
  same <- nlrFlow:::.nl_refit(fit,d)
  expect_equal(coef(same),coef(fit),tolerance=1e-9)
  ix <- c(2:28,2L,8L,8L)
  sub <- d[ix,,drop=FALSE]
  refit <- nlrFlow:::.nl_refit(fit,sub,rows=ix)
  ref <- stats::nls(y~a*x/(b+x),sub,start=list(a=7,b=1),weights=sub$w,control=control)
  expect_equal(refit$fit_spec$args$weights,d$w[ix])
  expect_equal(coef(refit),coef(ref),tolerance=1e-7)
  expect_error(nlrFlow:::.nl_refit(fit,sub),"Explicit source-row")
  expect_error(nlrFlow:::.nl_refit(fit,sub,rows=rep(0,nrow(sub))),"Invalid source-row")
})

test_that("parameter bounds preserve names and reject ignored limits", {
  d <- .fit_fixture_01f1()
  f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",
              lower=c(b=.1,a=1),upper=c(b=10,a=20))
  expect_equal(f$fit_spec$args$lower,c(a=1,b=.1))
  expect_identical(f$fit_spec$args$algorithm,"port")
  expect_error(nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",lower=c(c=1,b=.1)),"names must match")
  expect_error(nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",lower=0,algorithm="default"),"Finite bounds")
  expect_error(nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="quantile",weights=d$w),"Weights are not supported")
})

test_that("nonconverged and legacy fits cannot enter refits", {
  d <- .fit_fixture_01f1()
  f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls")
  f$fit$convInfo$isConv <- FALSE
  expect_identical(nlrFlow:::.nl_fit_status(f$fit,"nls")$state,"nonconverged")
  f$fit_status <- nlrFlow:::.nl_fit_status(f$fit,"nls")
  expect_error(nlrFlow:::.nl_refit(f,d),"Backend record is incomplete or inconsistent")
  expect_error(nl_boot(f,R=3),"Backend record is incomplete or inconsistent")
  f$fit_spec <- NULL
  expect_error(nlrFlow:::.nl_refit(f,d),"No recorded fit specification")
})

test_that("case bootstrap and restricted influence preserve row mapping", {
  d <- .fit_fixture_01f1()
  f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",weights=d$w)
  expect_error(nl_boot(f,R=3,type="parametric"),"model-specific error adapter")
  b <- nl_boot(f,R=12,seed=17)
  expect_true(any(b$converged))
  expect_true(all(is.finite(b$coefficients[b$converged,,drop=FALSE])))
  expect_true(all(is.na(b$failure_reason[b$converged])))
  expect_true(all(!is.na(b$failure_reason[!b$converged])))
  inf <- nl_influence(f,max_cases=3)
  expect_equal(nrow(inf),3L)
  expect_true(all(inf$converged))
})

test_that("subset or omitted observations are not silently resampled", {
  d <- .fit_fixture_01f1(); d$y[3] <- NA_real_
  f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nls",na.action=stats::na.omit)
  expect_error(nl_boot(f,R=3),"alignment of estimation rows")
})

test_that("LM adapter preserves weights and controls", {
  skip_if_not_installed("minpack.lm")
  d <- .fit_fixture_01f1()
  control <- minpack.lm::nls.lm.control(maxiter=80)
  f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine="nlsLM",weights=d$w,control=control)
  z <- nlrFlow:::.nl_refit(f,d)
  expect_equal(z$fit_spec$args$control,control)
  expect_equal(z$fit_spec$args$weights,d$w)
  expect_equal(coef(z),coef(f),tolerance=1e-7)
})
