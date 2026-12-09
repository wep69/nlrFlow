.fixture_06b <- function(design=NULL) {
  d <- expand.grid(x=c(1,3,6,10),g=seq_len(12)); d$id <- seq_len(nrow(d)); d$site <- (d$g-1L)%/%3L+1L
  d$y <- 10*d$x/(3+d$x)+.1*sin(d$id)+.03*d$g
  d$w <- 1+d$x/10
  nl_fit(data=d,model='michaelis_menten',response='y',predictor='x',engine='nls',start=list(Vmax=10,Km=3),weights=d$w,design=design)
}
test_that('whole cluster plan preserves unequal-size clusters and occurrence keys', {
  d <- data.frame(g=rep(1:3,c(2,3,4)),x=1:9)
  o <- list(data=d,formula=y~a*x)
  s <- nlrFlow:::.nl_sampling_spec(o,'cluster','g',NULL,NULL,FALSE)
  set.seed(3); z <- nlrFlow:::.nl_structured_plan(d,s)
  expect_equal(length(unique(z$unit_instances$unit_1)),3)
  for(r in split(z$rows,z$unit_instances$unit_1)) expect_identical(r,which(d$g==d$g[r[1]]))
  expect_identical(z$data,d[z$rows,,drop=FALSE]); expect_false(anyDuplicated(z$unit_instances$observation_instance)>0)
})
test_that('stratified plans preserve counts in fixed strata', {
  d <- data.frame(s=rep(c('a','b'),c(4,5)),x=1:9)
  s <- nlrFlow:::.nl_sampling_spec(list(data=d,formula=y~a*x),'stratified',NULL,'s',NULL,FALSE)
  z <- nlrFlow:::.nl_structured_plan(d,s); expect_equal(table(z$data$s),table(d$s))
})
test_that('hierarchical plans preserve intact leaf rows and parent occurrence', {
  d <- expand.grid(t=1:3,plot=1:2,site=1:4)
  s <- nlrFlow:::.nl_sampling_spec(list(data=d,formula=y~a*t),'hierarchical',NULL,NULL,list('site','plot'),FALSE)
  z <- nlrFlow:::.nl_structured_plan(d,s); a <- z$unit_instances
  expect_equal(length(unique(a$unit_1)),4); expect_equal(length(unique(a$unit_2)),8)
  for(r in split(z$rows,a$unit_2)) {expect_equal(d$t[r],1:3); expect_equal(length(unique(d$site[r])),1); expect_equal(length(unique(d$plot[r])),1)}
})
test_that('invalid sampling structures fail closed', {
  d <- data.frame(g=rep(1:3,each=2),s=rep(1:2,3),x=1:6); o <- list(data=d,formula=y~a*x)
  expect_error(nlrFlow:::.nl_sampling_spec(o,'stratified','g','s',NULL,FALSE),'crosses strata')
  expect_error(nlrFlow:::.nl_sampling_spec(o,'hierarchical',NULL,NULL,list('g','g'),FALSE),'refine')
  expect_error(nlrFlow:::.nl_sampling_spec(o,'hierarchical',NULL,NULL,list('g','bad'),FALSE),'Invalid design columns')
})
test_that('weighted hierarchy retains parent row identity and repeatability', {
  f <- .fixture_06b(); b <- suppressWarnings(nl_boot(f,R=8,type='hierarchical',hierarchy=list('site','g'),seed=4,keep_resamples=TRUE))
  c <- suppressWarnings(nl_boot(f,R=8,type='hierarchical',hierarchy=list('site','g'),seed=4,keep_resamples=TRUE))
  expect_identical(b$resamples,c$resamples); expect_true(b$n_valid>=2)
  for(i in seq_len(b$R)) expect_identical(b$attempts$weights_sha256[i],nlrFlow:::.nl_boot_hash(f$provenance$sample$rows$weight[b$resamples[[i]]$rows]))
  expect_error(nl_confint(f,method='bootstrap',boot=b,bootstrap_interval='bca'),'BCa')
})
test_that('declared DBC supports whole blocks only and percentile inference', {
  ds <- list(type='DBC',experimental_unit='id',observational_unit='id',resampling_unit='g',block='g',treatment='x',independence='declared_resampling_units')
  f <- .fixture_06b(ds)
  expect_error(nl_boot(f,R=3,type='cluster'),'confirmation')
  b <- nl_boot(f,R=8,type='cluster',design_confirmed=TRUE,keep_resamples=TRUE)
  expect_true(b$n_valid>=2); expect_equal(b$sampling_spec$design_type,'DBC')
  ci <- suppressWarnings(nl_confint(f,method='bootstrap',boot=b)); expect_equal(ci$n_attempted,rep(8L,2))
  expect_error(nl_confint(f,method='bootstrap',boot=b,bootstrap_interval='bca'),'jackknife')
  expect_error(nl_predict(f,newdata=f$data,interval='prediction',boot=b),'structured bootstrap')
})
test_that('declared DIC preserves number of units within treatment', {
  ds <- list(type='DIC',experimental_unit='id',observational_unit='id',resampling_unit='id',treatment='x',independence='declared_resampling_units')
  f <- .fixture_06b(ds); b <- nl_boot(f,R=6,type='stratified',design_confirmed=TRUE,keep_resamples=TRUE)
  for(z in b$resamples) expect_equal(table(f$data$x[z$rows]),table(f$data$x))
  expect_error(nl_boot(f,R=3,type='cluster',design_confirmed=TRUE),'treatment-stratified')
})
test_that('tampered occurrence ledger and old contracts are rejected', {
  f <- .fixture_06b(); b <- nl_boot(f,R=6,type='cluster',cluster='g',keep_resamples=TRUE)
  a <- b; a$resamples[[1]]$unit_instances$unit_1[1] <- 'changed'
  expect_error(nl_confint(f,method='bootstrap',boot=a),'payload changed')
  b$contract_version <- 3L; expect_error(nl_confint(f,method='bootstrap',boot=b),'does not match')
})
