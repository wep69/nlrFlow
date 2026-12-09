test_that('16D smooth cancellation and stationary points have stable derivatives', {
  b <- c(a=8,c1=2,b=2); x <- c(2,5)
  fun <- function(p) unname((p['a']+p['c1'])*x/(p['b']+x)-p['a']*x/(p['b']+x))
  J <- cbind(a=c(0,0),c1=x/(b['b']+x),b=-b['c1']*x/(b['b']+x)^2)
  g <- nlrFlow:::.nl_contrast_function(fun,b)
  expect_equal(unname(g$J),unname(J),tolerance=1e-7)
  expect_equal(nlrFlow:::.nl_contrast_function(fun,b,function(p) J)$J,J)
  expect_equal(as.numeric(nlrFlow:::.nl_contrast_function(function(p) (p['a']-8)^2,b)$J),rep(0,3),tolerance=1e-8)
  expect_error(nlrFlow:::.nl_contrast_function(fun,b,function(p) J+1),'gradient disagrees')
})
test_that('16D keeps nonsmooth and inconsistent functionals rejected', {
  b <- c(a=2)
  expect_error(nlrFlow:::.nl_contrast_function(function(p) abs(p[1]-2),b),'nonsmooth')
  expect_error(nlrFlow:::.nl_contrast_function(function(p) max(0,p[1]-2),b),'nonsmooth')
  expect_error(nlrFlow:::.nl_contrast_function(function(p) if(p[1]>2) c(1,2) else 1,b),'shape')
  expect_error(nlrFlow:::.nl_contrast_function(function(p) if(p[1]>2) Inf else 1,b),'finite')
})
test_that('16E exact two-candidate segment solves both endpoints and interior', {
  p <- cbind(rep(0,4),rep(1,4)); u <- c(1,1,1,2)
  for (v in c(0,0.2,1)) {
    z <- nlrFlow:::.nl_stack_weights(rep(v,4),p,u)
    expect_equal(z$weights,c(1-v,v),tolerance=1e-12)
    expect_true(z$converged); expect_lte(z$gap,1e-9)
  }
  z <- nlrFlow:::.nl_stack_weights(c(0,0,0,1),p,u,TRUE)
  expect_equal(z$weights,c(.5,.5),tolerance=1e-12)
  z <- nlrFlow:::.nl_stack_weights(rep(2,4),cbind(p[,2],p[,2]),u)
  expect_equal(z$weights,c(.5,.5)); expect_true(z$converged)
})
test_that('16E multi-candidate solutions satisfy simplex and dual certificate', {
  p <- diag(3); u <- seq_len(3)
  for (y in list(c(0,1,0),c(.3,.7,0),c(.2,.3,.5))) {
    z <- nlrFlow:::.nl_stack_weights(y,p,u)
    expect_true(z$converged); expect_lte(z$gap,1e-9)
    expect_true(all(z$weights>=0)); expect_equal(sum(z$weights),1)
    expect_equal(drop(p%*%z$weights),y,tolerance=5e-5)
  }
  z <- nlrFlow:::.nl_stack_weights(c(.3,.7,0),cbind(p,p[,2]),u)
  expect_true(z$converged); expect_equal(drop(cbind(p,p[,2])%*%z$weights),c(.3,.7,0),tolerance=5e-5)
})
