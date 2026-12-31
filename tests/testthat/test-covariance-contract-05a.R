# Runtime tests prepared; not executed in the authoring environment.
.fixture_05a <- function(weighted=FALSE, engine="nls", omit=FALSE) {
  x <- rep(seq(1,12,length.out=10),24)
  d <- data.frame(x=x,y=8*x/(2+x)+.08*sin(seq_along(x)),g=rep(1:24,each=10),w=rep(seq(1,3,length.out=10),24))
  if(omit) d$y[4] <- NA_real_
  nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine=engine,
    weights=if(weighted) d$w else NULL,na.action=stats::na.omit)
}
.test_cov05a_reference <- function(f,type) {
  s <- f$provenance$sample$rows; b <- coef(f); x <- f$data$x[s$input_row]
  J <- cbind(a=x/(b[['b']]+x),b=-b[['a']]*x/(b[['b']]+x)^2)*sqrt(s$weight)
  B <- solve(crossprod(J)); z <- s$weighted_residual; n <- nrow(J); p <- ncol(J)
  h <- rowSums((J%*%B)*J)
  if(type=='model') return(B*sum(z^2)/(n-p))
  if(type %in% c('CR0','CR1')) {
    group <- f$data$g[s$input_row]; G <- length(unique(group))
    S <- rowsum(J*z,group)
    V <- B%*%crossprod(S)%*%B
    if(type=='CR1') V <- V*(G/(G-1))*((n-1)/(n-p))
    return(V)
  }
  adj <- switch(type,HC0=z,HC1=z*sqrt(n/(n-p)),HC2=z/sqrt(1-h),HC3=z/(1-h))
  B%*%crossprod(J*adj)%*%B
}
test_that("model covariance agrees with native NLS and independent formula", {
  f <- .fixture_05a()
  expect_equal(vcov(f),vcov(f$fit),tolerance=1e-6)
  expect_equal(vcov(f),.test_cov05a_reference(f,'model'),tolerance=1e-6)
  z <- vcov(f,details=TRUE)
  expect_identical(z$scientific_validation,'not_established')
  expect_equal(z$residual_df,nrow(f$data)-2)
})
test_that("weighted covariance uses the native weighted gradient only once", {
  f <- .fixture_05a(TRUE)
  for(t in c('model','HC0','HC1','HC2','HC3'))
    expect_equal(vcov(f,type=t),.test_cov05a_reference(f,t),tolerance=1e-6)
})
test_that("cluster scores are aggregated by declared group and corrected", {
  f <- .fixture_05a(TRUE)
  for(t in c('CR0','CR1')) expect_equal(vcov(f,type=t,cluster='g'),.test_cov05a_reference(f,t),tolerance=1e-6)
  z <- vcov(f,type='CR1',cluster='g',details=TRUE)
  expect_equal(z$clusters,24); expect_equal(z$reference_df,23)
  expect_error(vcov(f,type='CR1'),'explicit column')
  expect_error(vcov(f,type='HC0',cluster='g'),'only used')
})
test_that("Wald intervals use method-specific covariance and df", {
  f <- .fixture_05a()
  for(t in c('HC3','CR1')) {
    g <- if(t=='CR1') 'g' else NULL
    ci <- nl_confint(f,covariance=t,cluster=g)
    z <- vcov(f,type=t,cluster=g,details=TRUE)
    expect_equal(ci$se,unname(sqrt(diag(z$matrix))))
    expect_equal(ci$upper-ci$estimate,unname(stats::qt(.975,z$reference_df)*sqrt(diag(z$matrix))))
    expect_true(all(ci$covariance==t))
  }
  expect_error(nl_confint(f,method='profile',covariance='HC3'),'only for Wald')
})
test_that("mapped omissions are used rather than recycling original rows", {
  f <- .fixture_05a(omit=TRUE)
  z <- vcov(f,type='CR1',cluster='g',details=TRUE)
  expect_identical(z$sample_status,'mapped_omission_nls')
  expect_false(4L %in% z$used_rows)
  expect_equal(z$matrix,.test_cov05a_reference(f,'CR1'),tolerance=1e-6)
})
test_that("rank deficiency and near-unit leverage fail explicitly", {
  geom <- nlrFlow:::.nl_covariance_geometry
  expect_error(geom(cbind(1:8,2*(1:8)),rep(1,8)),'rank deficient')
  J <- cbind(c(1,rep(0,7)),c(0,rep(1,7)))
  g <- geom(J,rep(1,8))
  expect_error(nlrFlow:::.nl_covariance_from_geometry(g,rep(1,8),'HC3'),'leverage')
  expect_error(nlrFlow:::.nl_covariance_from_geometry(g,rep(1,8),'CR1',rep(1:2,each=4)),'more independent clusters')
})
test_that("declared design and corrupted sample cannot bypass covariance gate", {
  f <- .fixture_05a(); g <- f; g$data$y[1] <- g$data$y[1]+1
  expect_error(vcov(g),'provenance or input data changed')
  d <- f$data; d$id <- seq_len(nrow(d))
  h <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine='nls',
    design=list(type='custom',experimental_unit='id',observational_unit='id',resampling_unit='g'))
  expect_error(vcov(h),'Declared design')
})
test_that("active optimizer boundaries are rejected", {
  f <- .fixture_05a(); b <- coef(f)
  f$fit_spec$args$lower <- b
  expect_error(nlrFlow:::.nl_covariance_bounds(f,b,f$data),'optimizer boundary')
})
test_that("optional nlsLM weighted adapter agrees with native covariance", {
  skip_if_not_installed('minpack.lm')
  f <- .fixture_05a(TRUE,engine='nlsLM')
  expect_equal(vcov(f),vcov(f$fit),tolerance=1e-6)
  expect_equal(vcov(f,type='HC3'),.test_cov05a_reference(f,'HC3'),tolerance=1e-6)
})
test_that("unsupported quantile covariance is not relabeled as mean covariance", {
  skip_if_not_installed('quantreg')
  d <- data.frame(x=1:40,y=8*(1:40)/(2+1:40)+.1*sin(1:40))
  f <- nl_fit(y~a*x/(b+x),d,start=list(a=7,b=1),engine='quantile')
  expect_error(vcov(f),'No verified converged fixed-effect NLS covariance adapter')
})

test_that("backend covariance policies separate distinct estimands", {
  p <- nlrFlow:::.nl_covariance_policy()
  # Phase G: gslnls/nlsr/drcte rows added; gslnls default-loss joins the
  # local NLS contract policy, nlsr/drcte do not.
  expect_equal(nrow(p),21L)
  expect_equal(sum(p$policy=="local_NLS_contract_conditional"),4L)
  expect_true(all(p$scientific_validation=="not_established"))
})
