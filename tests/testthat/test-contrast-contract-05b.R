# Prepared, not run. Local fixed-effect NLS contrasts.
.fixture_05b <- function(design=NULL) {
  x <- rep(seq(1,10,length.out=10),24); g <- rep(1:24,each=10); tr <- rep(rep(c(0,1),each=5),24)
  d <- data.frame(x=x,g=g,tr=tr,id=seq_along(x),y=(8+2*tr)*x/(2+x)+.05*sin(seq_along(x)))
  nl_fit(y~(a+c1*tr)*x/(b+x),d,start=list(a=7,c1=1,b=1.5),engine='nls',design=design)
}
test_that('named linear contrast uses selected covariance and nonzero null', {
  f <- .fixture_05b(); z <- nl_contrast(f,c(c1=1),covariance='HC3',null=2)
  expect_equal(z$se,unname(sqrt(vcov(f,type='HC3')['c1','c1'])))
  expect_equal(z$statistic,(z$estimate-2)/z$se)
  expect_error(nl_contrast(f,c(no_such=1)),'names')
})
test_that('cluster contrast uses cluster reference degrees of freedom', {
  f <- .fixture_05b(); z <- nl_contrast(f,c(c1=1),covariance='CR1',cluster='g')
  expect_equal(z$df,23)
})
test_that('multiplicity uses full prespecified family and separate intervals', {
  f <- .fixture_05b(); L <- diag(3); colnames(L) <- names(coef(f))
  z <- nl_contrast(f,L,adjust='holm'); expect_equal(z$p_adjusted,p.adjust(z$p_value,'holm'))
  expect_true(all(z$bonferroni_upper>=z$upper))
})
test_that('joint F agrees with direct quadratic form', {
  f <- .fixture_05b(); L <- rbind(c(a=1,b=0),c(a=0,b=1)); z <- nl_contrast(f,L,joint=TRUE,null=c(8,2))
  u <- z$estimate-z$null; V <- attr(z,'contrast_covariance'); jt <- attr(z,'joint_test')
  expect_equal(jt$statistic,drop(crossprod(u,solve(V,u)))/2)
  expect_equal(jt$df1,2)
})
test_that('redundant contrasts cannot silently create a joint test', {
  f <- .fixture_05b(); L <- rbind(c(c1=1),c(c1=2)); expect_error(nl_contrast(f,L,joint=TRUE),'rank deficient')
  expect_true(is.na(nl_contrast(f,c(c1=0))$p_value))
})
test_that('smooth nonlinear functional matches analytic delta gradient', {
  f <- .fixture_05b(); b <- coef(f); z <- nl_contrast(f,functional=function(p) unname(p['a']/p['b']))
  J <- setNames(rep(0,length(b)),names(b)); J['a'] <- 1/b['b']; J['b'] <- -b['a']/b['b']^2
  expect_equal(z$se,sqrt(drop(J%*%vcov(f)%*%J)),tolerance=1e-5)
  expect_error(nl_contrast(f,functional=function(p) abs(p[1]-b[1])),'nonsmooth')
})
test_that('paired curves use the same parameter covariance and observed marginal support', {
  f <- .fixture_05b(); a <- data.frame(x=c(2,5),tr=c(1,1)); r <- data.frame(x=c(2,5),tr=c(0,0)); z <- nl_curve_test(f,newdata=a,reference=r)
  expect_equal(z$contrasts$estimate,unname(coef(f)['c1']*a$x/(coef(f)['b']+a$x)),tolerance=1e-6)
  expect_equal(nrow(attr(z$contrasts,'contrast_covariance')),2)
  a$x[1] <- 99; expect_error(nl_curve_test(f,newdata=a,reference=r),'support')
})
test_that('DIC contrasts require explicit confirmation, with other routes still blocked', {
  d <- list(type='DIC',experimental_unit='id',observational_unit='id',resampling_unit='id',treatment='tr',independence='declared_resampling_units')
  f <- .fixture_05b(d); expect_error(nl_contrast(f,c(c1=1)),'Declared design')
  z <- nl_contrast(f,c(c1=1),covariance='HC3',design_confirmed=TRUE)
  expect_equal(attr(z,'contrast_contract')$design_policy$type,'DIC')
  expect_error(vcov(f),'Declared design')
})
test_that('DBC groups are inferred only from the explicit declared block key', {
  d <- expand.grid(tr=0:2,g=1:24); d$id <- seq_len(nrow(d)); d$y <- 8*d$tr/(2+d$tr)+.01*d$g+.02*sin(d$id)
  des <- list(type='DBC',experimental_unit='id',observational_unit='id',resampling_unit='g',block='g',treatment='tr',independence='declared_resampling_units')
  f <- nl_fit(y~a*tr/(b+tr)+c1*g,d,start=list(a=7,b=1,c1=.01),engine='nls',design=des)
  z <- nl_contrast(f,c(a=1),covariance='CR1',design_confirmed=TRUE); expect_equal(z$df,23)
  expect_error(nl_contrast(f,c(a=1),design_confirmed=TRUE),'DBC requires')
})
test_that('factorial adapter requires one row per unit and declared independent units', {
  d <- expand.grid(t1=1:4,t2=0:1,rep=1:20); d$id <- seq_len(nrow(d)); d$y <- (8+2*d$t2)*d$t1/(2+d$t1)+.03*sin(d$id)
  des <- list(type='factorial',experimental_unit='id',observational_unit='id',resampling_unit='id',treatment=c('t1','t2'),independence='declared_resampling_units')
  f <- nl_fit(y~(a+c1*t2)*t1/(b+t1),d,start=list(a=7,c1=1,b=1.5),engine='nls',design=des)
  expect_equal(attr(nl_contrast(f,c(c1=1),covariance='HC3',design_confirmed=TRUE),'contrast_contract')$design_policy$type,'factorial')
})
test_that('unsupported design never silently receives row-wise covariance', {
  d <- list(type='custom',experimental_unit='id',observational_unit='id',resampling_unit='g',independence='declared_resampling_units')
  f <- .fixture_05b(d); expect_error(nl_contrast(f,c(c1=1),covariance='CR1',design_confirmed=TRUE),'complete simple')
})
