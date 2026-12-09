test_that('energy reference matches independent fixtures', {
  d <- utils::read.csv(system.file('metadata/bayes_08B/08B_energy_fixtures.csv',package='nlrFlow'),na.strings=c('NA','nan'))
  for(x in split(d,d$case)) expect_equal(nlrFlow:::.nl_bayes_ebfmi(x$energy),x$ebfmi[1],tolerance=1e-10)
  expect_true(is.na(nlrFlow:::.nl_bayes_ebfmi(c(1,NA))))
})
test_that('sampler diagnostics retain chain identities and missing evidence', {
  n <- 4L
  d <- expand.grid(Iteration=seq_len(n),Chain=1:2,Parameter=c('divergent__','treedepth__','energy__'),stringsAsFactors=FALSE)
  d$Value <- ifelse(d$Parameter=='divergent__',as.numeric(d$Chain==2 & d$Iteration==1),ifelse(d$Parameter=='treedepth__',d$Iteration+1,d$Iteration^2))
  f <- nlrFlow:::.nl_bayes_sampler
  s <- f(d[nrow(d):1,],1:2,n,5)
  expect_equal(s$divergences,c(0,1)); expect_equal(s$depth_hits,c(1,1))
  expect_equal(s$ebfmi,rep(nlrFlow:::.nl_bayes_ebfmi((1:4)^2),2))
  expect_true(all(is.na(f(d,1:2,n)$depth_hits)))
  expect_true(is.na(f(d[-1,],1:2,n,5)$divergences[1]))
  expect_true(is.na(f(rbind(d,d[1,]),1:2,n,5)$divergences[1]))
  expect_true(all(is.na(f(d,3:4,n,5)$divergences)))
})
test_that('screen separates validity failures, efficiency and incompleteness', {
  p <- data.frame(rhat=1,ess_bulk=500,ess_tail=500,mcse_mean=.03)
  s <- data.frame(divergences=rep(0,4),max_treedepth=5,depth_hits=0,ebfmi=1)
  f <- function(p,s,n=4) nlrFlow:::.nl_bayes_screen(p,s,n,1.01,400,.3)$status
  expect_identical(f(p,s),'pass')
  expect_identical(f(p,transform(s,depth_hits=1)),'warning')
  expect_identical(f(p,s,2),'warning')
  expect_identical(f(p,transform(s,ebfmi=NA_real_)),'incomplete')
  expect_identical(f(transform(p,rhat=NA_real_),s),'incomplete')
  expect_identical(f(transform(p,ess_tail=399),s),'fail')
  expect_identical(f(transform(p,rhat=1.02),s),'fail')
  expect_identical(f(p,transform(s,divergences=1,ebfmi=NA_real_)),'fail')
  expect_identical(f(p,transform(s,ebfmi=.29)),'fail')
})
test_that('posterior rank diagnostics match independent even-length references', {
  skip_if_not_installed('posterior')
  a <- utils::read.csv(system.file('metadata/bayes_08B/08B_draw_fixtures.csv',package='nlrFlow'))
  b <- utils::read.csv(system.file('metadata/bayes_08B/08B_rhat_reference.csv',package='nlrFlow'),na.strings=c('NA','nan'))
  for(x in split(a,a$case)) {
    mat <- xtabs(value~iteration+chain,x); mat <- matrix(as.numeric(mat),nrow=nrow(mat))
    expect_equal(posterior::rhat(mat),b$rhat[match(x$case[1],b$case)],tolerance=1e-9)
    if(x$case[1]=='iid') {expect_gt(posterior::ess_bulk(mat),400);expect_gt(posterior::ess_tail(mat),400);expect_true(is.finite(posterior::mcse_mean(mat)))}
  }
})
test_that('PPC seed wrapper and legacy diagnostic summary are safe', {
  set.seed(7); old <- .Random.seed
  a <- nlrFlow:::.nl_with_seed(23,stats::rnorm(5)); b <- nlrFlow:::.nl_with_seed(23,stats::rnorm(5))
  expect_equal(a,b);expect_identical(.Random.seed,old)
  expect_error(nl_ppcheck(list()),'brms-backed')
  expect_error(nl_bayes_diagnose(structure(list(engine='brms'),class='nlrfit'),rhat_threshold=NA_real_),'thresholds')
  t <- nlrFlow:::.nl_bayes_diagnostic_table(list(max_rhat=1,min_neff_ratio=.8,divergences=0,max_treedepth_observed=5))
  expect_true('legacy: not assessed' %in% t$sampling_screen)
})
