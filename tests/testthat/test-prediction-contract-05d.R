make_05d <- function(weighted=FALSE) {
  x <- seq(1,20,length.out=80); d <- data.frame(x=x,y=10*x/(3+x)+.08*sin(x*2),g=rep(1:20,each=4))
  nl_fit(y~a*x/(b+x),data=d,start=list(a=9,b=2),engine='nls',weights=if(weighted) seq_len(nrow(d)) else NULL)
}
test_that('delta mean agrees with manual local covariance', {
  f <- make_05d(); nd <- data.frame(x=c(2,5,10)); b <- coef(f)
  J <- cbind(a=nd$x/(b['b']+nd$x),b=-b['a']*nd$x/(b['b']+nd$x)^2)
  p <- nl_predict(f,nd,'confidence',method='delta')
  expect_equal(p$.se_mean,sqrt(diag(J%*%vcov(f)%*%t(J))),tolerance=1e-5)
})
test_that('prediction adds future variance rather than changing mean variance', {
  f <- make_05d(); nd <- data.frame(x=c(2,5,10)); a <- nl_predict(f,nd,'confidence',method='delta'); b <- nl_predict(f,nd,'prediction',method='delta')
  expect_equal(b$.se_mean,a$.se_mean); expect_true(all(b$.se_target>a$.se_target))
})
test_that('Bonferroni and Scheffe bands have correct multipliers', {
  f <- make_05d(); nd <- data.frame(x=2:10); df <- nrow(f$data)-2
  a <- nl_predict(f,nd,'confidence',method='delta',band='simultaneous')
  b <- nl_predict(f,nd,'confidence',method='delta',band='simultaneous',simultaneous_method='scheffe')
  expect_equal(attr(a,'uncertainty')$critical,qt(1-.05/(2*nrow(nd)),df))
  expect_equal(attr(b,'uncertainty')$critical,sqrt(2*qf(.95,2,df)))
})
test_that('HC prediction requires a separate future variance', {
  f <- make_05d(); nd <- data.frame(x=2:5)
  expect_error(nl_predict(f,nd,'prediction',method='delta',covariance='HC3'),'new_variance')
  a <- nl_predict(f,nd,'prediction',method='delta',covariance='HC3',new_variance=.2)
  expect_equal(a$.se_target^2-a$.se_mean^2,rep(.2,4))
})
test_that('cluster mean uncertainty is distinct from future prediction', {
  f <- make_05d(); nd <- data.frame(x=2:5)
  a <- nl_predict(f,nd,'confidence',method='delta',covariance='CR1',cluster='g')
  expect_equal(attr(a,'uncertainty')$reference_df,19)
  expect_error(nl_predict(f,nd,'prediction',method='delta',covariance='CR1',cluster='g',new_variance=.2),'dependence')
})
test_that('weighted future observations require explicit weights and assumptions', {
  f <- make_05d(TRUE); nd <- data.frame(x=2:5)
  expect_error(nl_predict(f,nd,'prediction',method='delta'),'inverse_variance')
  expect_error(nl_predict(f,nd,'prediction',method='delta',error_model='inverse_variance'),'prediction_weights')
  a <- nl_predict(f,nd,'prediction',method='delta',error_model='inverse_variance',prediction_weights=rep(2,4))
  expect_true(all(a$.se_target>a$.se_mean))
})
test_that('log mean intervals are positive and asymmetric', {
  f <- make_05d(); nd <- data.frame(x=2:5)
  a <- nl_predict(f,nd,'confidence',method='delta',transform='log')
  expect_true(all(a$.lower>0)); expect_equal(sqrt(a$.lower*a$.upper),a$.fitted)
})
test_that('support warning and rejection are explicit', {
  f <- make_05d(); nd <- data.frame(x=c(2,21))
  expect_warning(a <- nl_predict(f,nd,'confidence',method='delta'),'marginal')
  expect_equal(attr(a,'uncertainty')$extrapolated_rows,2L)
  expect_error(nl_predict(f,nd,'confidence',method='delta',allow_extrapolation=FALSE),'support')
})
test_that('simulations preserve caller RNG and record covariance', {
  f <- make_05d(); set.seed(55); before <- .Random.seed
  a <- nl_predict(f,data.frame(x=2:5),'confidence',covariance='HC1',nsim=500,seed=3)
  expect_identical(.Random.seed,before); expect_equal(attr(a,'uncertainty')$covariance,'HC1')
})
test_that('smooth registered derived AUC delta has a finite standard error', {
  x <- seq(1,20,length.out=80); d <- data.frame(x=x,y=10*x/(3+x)+.08*sin(x*2))
  f <- nl_fit(data=d,response='y',predictor='x',model='michaelis_menten',start=list(Vmax=9,Km=2),engine='nls')
  a <- nl_derive(f,quantities='AUC_integral',uncertainty='delta')
  expect_true(is.finite(a$summary$se)&&a$summary$se>0)
  expect_error(nl_derive(f,quantities='economic',uncertainty='delta'),'economic requires')
  expect_error(nl_derive(f,quantities='economic',uncertainty='delta',
    derive_control=list(product_price=2,input_cost=1)),'smooth')
})
