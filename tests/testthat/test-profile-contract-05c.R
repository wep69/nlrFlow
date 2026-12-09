# Prepared, not executed: Gaussian profiles and local RMS curvature.
.fixture_05c <- function(weighted=FALSE) {
  x <- seq(1,12,length.out=50); d <- data.frame(x=x,y=8*x/(2+x)+.07*sin(x*3))
  nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1.5),engine='nls',weights=if(weighted) seq_along(x)/50+1 else NULL)
}
test_that('one dimensional profile optimizes nuisance coefficient', {
  f <- .fixture_05c(); b <- coef(f); s <- sqrt(diag(vcov(f))); x <- f$data$x; y <- f$data$y
  z <- nl_identify(f,profile_grid=list(b=b['b']+c(-3,0,3)*s['b']))$profile
  expect_equal(z$df_interest,1L); expect_true(all(z$points$status=='local_ok'))
  r <- vapply(z$points$b,function(k) {v <- x/(k+x); a <- sum(v*y)/sum(v^2); sum((y-a*v)^2)/deviance(f$fit)},numeric(1))
  expect_equal(z$points$rss_ratio,r,tolerance=1e-6)
})
test_that('two dimensional profile uses chi squared threshold and exact fixed values', {
  f <- .fixture_05c(); b <- coef(f); s <- sqrt(diag(vcov(f)))
  z <- nl_identify(f,profile_grid=list(a=b['a']+c(-1,1)*s['a'],b=b['b']+c(-1,1)*s['b']))$profile
  expect_equal(z$df_interest,2L); expect_equal(z$critical,qchisq(.95,2)); expect_equal(nrow(z$points),9L)
  expect_true(all(z$points$status=='local_ok'))
})
test_that('grid interval retains brackets and no invented endpoint', {
  f <- .fixture_05c(); b <- coef(f); s <- sqrt(diag(vcov(f)))
  z <- nl_confint(f,'profile',profile_grid=list(b=b['b']+seq(-4,4,length.out=25)*s['b']))
  expect_equal(z$status,'interpolated_local_grid_interval'); expect_true(z$lower<b['b']&&z$upper>b['b'])
  z <- nl_confint(f,'profile',profile_grid=list(b=b['b']+c(-.1,.1)*s['b']))
  expect_true(is.na(z$lower)&&is.na(z$upper)); expect_equal(z$status,'grid_limit_not_interval_endpoint')
})
test_that('profile interval rejects failed or disconnected grids', {
  z <- list(df_interest=1L,status='incomplete'); expect_true(is.na(nlrFlow:::.nl_profile_interval(z)$lower))
  z <- list(df_interest=1L,status='complete_grid_local',grid=list(a=1:5),points=data.frame(a=1:5,LR=c(5,0,5,0,5),inside=c(FALSE,TRUE,FALSE,TRUE,FALSE)),estimate=c(a=2),critical=3.84)
  expect_equal(nlrFlow:::.nl_profile_interval(z)$status,'disconnected_or_missing_component')
})
test_that('profile controls reject unknown axes and wrong inference method', {
  f <- .fixture_05c(); expect_error(nl_identify(f,profile_grid=list(foo=1:2)),'named list')
  expect_error(nl_confint(f,'wald',profile_grid=list(b=1:2)),'requires method')
})
test_that('weighted conditional objective matches explicit weighted least squares', {
  f <- .fixture_05c(TRUE); b <- coef(f); s <- sqrt(diag(vcov(f))); z <- nl_identify(f,profile_grid=list(b=b['b']+c(-2,2)*s['b']))$profile
  x <- f$data$x; y <- f$data$y; w <- f$fit_spec$args$weights
  r <- vapply(z$points$b,function(k) {v <- x/(k+x); a <- sum(w*v*y)/sum(w*v^2); sum(w*(y-a*v)^2)/deviance(f$fit)},numeric(1))
  expect_equal(z$points$rss_ratio,r,tolerance=1e-6)
})
test_that('linear mean has zero intrinsic and parameter-effects curvature', {
  J <- cbind(1,1:6); H <- array(0,c(6,2,2)); z <- nlrFlow:::.nl_curvature_geometry(J,H,1)
  expect_equal(unname(z),c(0,0))
})
test_that('scalar nonlinear coordinate change has parameter-effects curvature only', {
  J <- matrix(rep(4,6),6,1); H <- array(2,c(6,1,1)); z <- nlrFlow:::.nl_curvature_geometry(J,H,1)
  expect_equal(unname(z[1]),0,tolerance=1e-10); expect_equal(unname(z[2]),2/(16*sqrt(6)),tolerance=1e-10)
})
test_that('local curvature returns finite values on a smooth weighted model', {
  f <- .fixture_05c(TRUE); z <- nl_curvature(f,curvature_engine='local')
  expect_s3_class(z,'nlr_curvature'); expect_true(all(is.finite(c(z$rms_intrinsic,z$rms_parameter_effects))))
  expect_equal(z$critical_curvature,1/sqrt(qf(.95,2,48)))
})
test_that('local curvature refuses rank deficient geometry and invalid options', {
  J <- cbind(1:6,1:6); expect_error(nlrFlow:::.nl_curvature_geometry(J,array(0,c(6,2,2)),1),'full rank')
  f <- .fixture_05c(); expect_error(nl_curvature(f,curvature_engine='local',curvature_step=1),'curvature_step')
})
