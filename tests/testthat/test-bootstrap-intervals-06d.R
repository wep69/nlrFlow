# These tests require native R execution; independent references do not replace them.
.fixture_06d <- function(design=NULL) {
  d <- expand.grid(x=c(0,1,3,6,12),g=seq_len(12)); d$id <- seq_len(nrow(d))
  d$y <- 10*d$x/(3+d$x)+.11*sin(d$id)+.03*d$g
  nl_fit(data=d,model='michaelis_menten',response='y',predictor='x',engine='nls',start=list(Vmax=10,Km=3),design=design)
}
test_that('percentile and basic intervals use explicit reflected type-7 quantiles', {
  b <- seq(-2,3,length.out=401); q <- as.numeric(quantile(b,c(.025,.975)))
  a <- nlrFlow:::.nl_boot_interval(b,.4,.95,'percentile')
  c <- nlrFlow:::.nl_boot_interval(b,.4,.95,'basic')
  expect_equal(c(a$lower,a$upper),q);expect_equal(c(c$lower,c$upper),.8-rev(q))
  expect_false(a$tail_resolution_low)
})
test_that('studentized pivot reverses the empirical quantiles', {
  b <- seq(1,3,length.out=401); s <- seq(.2,.6,length.out=401)
  a <- nlrFlow:::.nl_boot_interval(b,2,.95,'studentized',se0=.4,se=s)
  expect_equal(c(a$lower,a$upper),2-.4*rev(as.numeric(quantile((b-2)/s,c(.025,.975)))))
  expect_error(nlrFlow:::.nl_boot_interval(b,2,.95,'studentized',se0=0,se=s),'positive parent')
})
test_that('undefined estimates and tail resolution are reported without fallback', {
  a <- nlrFlow:::.nl_boot_interval(c(1,2,NA),NA_real_,.95)
  expect_identical(a$reason,'undefined_parent');expect_true(is.na(a$lower));expect_equal(a$n_valid,2)
  b <- nlrFlow:::.nl_boot_interval(c(1,2,NA),1,.95)
  expect_identical(b$status,'conditional_on_defined');expect_true(b$tail_resolution_low)
  c <- nlrFlow:::.nl_boot_interval(rep(2,30),2,.95)
  expect_identical(c$status,'degenerate_draws')
})
test_that('BCa reports bias and acceleration and refuses degeneracy', {
  a <- nlrFlow:::.nl_boot_interval(seq(-2,2,length.out=401),0,.95,'bca',j=-2:2)
  expect_equal(a$bias_correction,0,tolerance=1e-12);expect_equal(a$acceleration,0,tolerance=1e-12)
  b <- nlrFlow:::.nl_boot_interval(seq(-2,2,length.out=401),0,.95,'bca',j=rep(1,5))
  expect_identical(b$status,'unavailable');expect_match(b$reason,'acceleration undefined')
})
test_that('basic parameter interval preserves attempt denominators', {
  f <- .fixture_06d(); b <- nl_boot(f,R=30,seed=2)
  a <- suppressWarnings(nl_confint(f,'bootstrap',boot=b,bootstrap_interval='basic'))
  expect_equal(a$n_attempted,rep(30L,2));expect_equal(a$n_interval,rep(b$n_valid,2))
  expect_true(all(a$lower<=a$upper))
})
test_that('studentized parameter replay checks retained plans and returns ledger', {
  f <- .fixture_06d(); b <- nl_boot(f,R=30,seed=2)
  expect_error(suppressWarnings(nl_confint(f,'bootstrap',boot=b,bootstrap_interval='studentized')),'keep_resamples')
  b <- nl_boot(f,R=30,seed=2,keep_resamples=TRUE)
  a <- suppressWarnings(nl_confint(f,'bootstrap',boot=b,bootstrap_interval='studentized'))
  expect_equal(nrow(attr(a,'studentization')$attempts),b$n_valid)
  expect_true(all(a$n_interval<=a$n_valid));expect_true(all(is.finite(a$lower)))
})
test_that('DBC BCa jackknife removes exactly one complete block per refit', {
  ds <- list(type='DBC',experimental_unit='id',observational_unit='id',resampling_unit='g',block='g',treatment='x',independence='declared_resampling_units')
  f <- .fixture_06d(ds); b <- nl_boot(f,R=99,type='cluster',design_confirmed=TRUE,seed=3)
  a <- suppressWarnings(nl_confint(f,'bootstrap',boot=b,bootstrap_interval='bca'))
  j <- attr(a,'jackknife');expect_identical(j$unit,'block');expect_equal(j$attempts$n_deleted,rep(5L,12));expect_true(j$complete)
  expect_equal(a$n_jackknife,rep(12L,2))
})
test_that('derived optimum ledger includes every attempt and maximizing intervals', {
  f <- .fixture_06d(); b <- nl_boot(f,R=24,seed=4)
  z <- suppressWarnings(nl_derive(f,quantities=c('agronomic','economic'),boot=b,derive_control=list(product_price=2,input_cost=1)))
  a <- z$bootstrap_details$attempts;expect_equal(nrow(a),24*5);expect_equal(z$summary$n_attempted,rep(24L,5))
  expect_true(all(z$summary$n_defined<=z$summary$n_draws));expect_equal(sum(a$status=='boundary'&a$quantity=='AONR'),b$n_valid)
  expect_true(all(a$maximizer_lower[a$quantity=='AONR'&a$status=='boundary']==12))
})
test_that('undefined critical level and curve-only request remain explicit', {
  f <- .fixture_06d(); b <- nl_boot(f,R=12,seed=6)
  z <- suppressWarnings(nl_derive(f,quantities='critical',boot=b,derive_control=list(target=100)))
  expect_true(is.na(z$summary$lower));expect_identical(z$summary$reason,'undefined_parent')
  expect_equal(z$summary$n_defined,0);expect_true(any(z$bootstrap_details$attempts$status=='outside_support'))
  a <- suppressWarnings(nl_derive(f,quantities='AGR',boot=b));expect_equal(nrow(a$summary),0)
})
test_that('multiple roots and flat maximizing intervals are not collapsed in diagnostics', {
  z <- list(summary=c(critical=NA_real_,EONR=2),estimand_details=list(critical=list(status='multiple'),economic=list(status='interval_earliest',maximizers=c(lower=2,upper=4))))
  a <- nlrFlow:::.nl_derived_draw_status(z,'critical');expect_identical(a$status,'multiple');expect_true(is.na(a$value))
  b <- nlrFlow:::.nl_derived_draw_status(z,'EONR');expect_identical(b$status,'interval_earliest');expect_equal(b$maximizer_upper,4)
})
