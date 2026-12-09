test_that('wild multiplier supports match the specified distributions', {
  set.seed(12)
  for(t in c('rademacher','mammen','webb')) {
    z <- nlrFlow:::.nl_wild_weights(20000,t)
    expect_lt(abs(mean(z)),.04); expect_lt(abs(mean(z^2)-1),.04)
  }
})
.fixture_06c <- function() {
  x <- seq(.2,20,length.out=60)
  d <- data.frame(x=x,y=10*x/(3+x)+.12*sin(x),time=seq_along(x),g=rep(1:12,each=5))
  nl_fit(data=d,model='michaelis_menten',response='y',predictor='x',engine='nls',start=list(Vmax=9,Km=2))
}
test_that('HC2 and HC3 correct raw errors using weighted Jacobian leverage', {
  f <- .fixture_06c(); e <- nlrFlow:::.nl_error_model(f,'auto')
  for(k in c('HC2','HC3')) {
    b <- nl_boot(f,R=5,type='wild',wild_distribution='mammen',leverage=k,seed=21,keep_resamples=TRUE)
    expect_equal(b$contract_version,5L); expect_true(any(b$converged))
    for(z in b$resamples) expect_equal(z$noise,e$residuals*z$draw/(1-b$dependent_spec$h)^(if(k=='HC2') .5 else 1))
  }
})
test_that('wild cluster draws one multiplier per independent cluster', {
  f <- .fixture_06c()
  expect_error(nl_boot(f,R=2,type='wild_cluster',cluster='g'),'confirm independent')
  b <- suppressWarnings(nl_boot(f,R=8,type='wild_cluster',cluster='g',wild_distribution='webb',dependence_confirmed=TRUE,keep_resamples=TRUE))
  for(z in b$resamples) expect_true(all(vapply(split(z$draw,f$data$g),function(x) length(unique(x))==1L,logical(1))))
  expect_true(any(b$converged))
  expect_error(nl_predict(f,interval='prediction',boot=b),'structured bootstrap')
})
test_that('fixed and circular block indices preserve within-block adjacency', {
  for(t in c('moving_block','circular_block','stationary')) {
    z <- nlrFlow:::.nl_block_indices(31L,5L,t); expect_length(z,31L); expect_true(all(z %in% 1:31))
    if(t!='stationary') expect_true(all(diff(z)[(1:30)%%5!=0] %% 31==1L))
  }
})
test_that('temporal bootstrap retains predictors, response lineage and plans', {
  f <- .fixture_06c(); set.seed(12); before <- .Random.seed
  for(t in c('moving_block','circular_block','stationary')) {
    b <- nl_boot(f,R=5,type=t,time='time',block_length=4,dependence_confirmed=TRUE,seed=19,keep_resamples=TRUE)
    expect_identical(.Random.seed,before); expect_true(any(b$converged))
    for(z in b$resamples) expect_identical(z$rows,seq_len(nrow(f$data)))
    expect_error(nl_predict(f,interval='prediction',boot=b),'structured bootstrap')
  }
})
test_that('temporal declarations and irrelevant options fail closed', {
  f <- .fixture_06c()
  expect_error(nl_boot(f,R=2,type='moving_block',time='time'),'confirm')
  expect_error(nl_boot(f,R=2,type='stationary',time='g',dependence_confirmed=TRUE),'strictly increasing')
  expect_error(nl_boot(f,R=2,type='stationary',time='time',block_length=60,dependence_confirmed=TRUE),'smaller than n')
  expect_error(nl_boot(f,R=2,type='case',leverage='HC3'),'Wild options')
})
test_that('moving block position centering matches the finite source pool', {
  f <- .fixture_06c(); e <- nlrFlow:::.nl_error_model(f,'auto')
  b <- nl_boot(f,R=3,type='moving_block',time='time',block_length=4,dependence_confirmed=TRUE,keep_resamples=TRUE)
  c0 <- vapply(1:4,function(j) mean(e$centered[j:(j+56)]),numeric(1))
  for(z in b$resamples) expect_equal(z$noise,(e$centered[z$draw]-rep(c0,15))/sqrt(e$weights))
})
test_that('dependent specifications are included in the integrity hash', {
  f <- .fixture_06c(); b <- nl_boot(f,R=5,type='wild',seed=21)
  b$dependent_spec$distribution <- 'webb'
  expect_error(nl_confint(f,method='bootstrap',boot=b),'Bootstrap payload changed')
  b$contract_version <- 4L
  expect_error(nl_confint(f,method='bootstrap',boot=b),'does not match')
})
