# The historical 06B/06D tests remain unchanged. New regression cases.
.fixture_16b <- function() {
  d <- expand.grid(x=c(0,1,3,6,12),local=1:4,site=c('A','B','C'))
  d$id <- seq_len(nrow(d)); d$g <- (match(d$site,c('A','B','C'))-1L)*4L+d$local
  d$y <- 10*d$x/(3+d$x)+.11*sin(d$id)+.03*d$g
  d$w <- 1+d$x/10
  # Deliberately interleave blocks; labels local to each site are reused.
  d <- d[order(d$x,d$local,d$site),,drop=FALSE]
  ds <- list(type='DBC',experimental_unit='id',observational_unit='id',
             resampling_unit=c('local','site'),block=c('site','local'),treatment='x',
             independence='declared_resampling_units')
  nl_fit(data=d,model='michaelis_menten',response='y',predictor='x',engine='nls',
         start=list(Vmax=10,Km=3),weights=d$w,design=ds)
}
test_that('16B composite DBC partitions preserve full blocks and weighted deletion refits', {
  f <- .fixture_16b(); d <- f$data
  b <- nl_boot(f,R=99,type='cluster',design_confirmed=TRUE,seed=3,keep_resamples=TRUE)
  expect_equal(b$n_valid,99L)
  keys <- nlrFlow:::.nl_boot_jackknife_units(f,b)
  expect_equal(length(unique(keys)),12L)
  expect_null(f$design$row_keys$block)
  expect_equal(length(unique(f$design$row_keys$experimental_unit)),60L)
  for(plan in b$resamples) {
    ledger <- plan$unit_instances
    expect_equal(length(unique(ledger$unit_1)),12L)
    for(rows in split(plan$rows,ledger$unit_1)) {
      expect_identical(rows,which(d$site==d$site[rows[1]] & d$local==d$local[rows[1]]))
    }
  }
  j <- nlrFlow:::.nl_boot_jackknife(f,b)
  expect_identical(j$unit,'block'); expect_true(j$complete)
  expect_equal(j$attempts$n_deleted,rep(5L,12))
  expect_true(all(j$attempts$status=='accepted'))
  for(i in seq_along(unique(keys))) {
    rr <- which(keys!=unique(keys)[i]); z <- d[rr,,drop=FALSE]
    ref <- stats::nls(y~Vmax*x/(Km+x),data=z,start=list(Vmax=10,Km=3),weights=z$w)
    expect_equal(unname(j$estimates[i,]),unname(coef(ref)),tolerance=1e-6)
  }
  a <- suppressWarnings(nl_confint(f,method='bootstrap',boot=b,bootstrap_interval='bca'))
  expect_equal(a$n_jackknife,rep(12L,2));expect_equal(a$n_interval,rep(99L,2))
  expect_true(all(is.finite(a$lower)&is.finite(a$upper)&a$lower<=a$upper))
  expect_identical(attr(a,'scientific_validation'),'not_established')
})
test_that('16B jackknife rejects invalid partitions and preserves minimum draw policy', {
  f <- .fixture_16b(); d <- f$data
  b <- nl_boot(f,R=8,type='cluster',design_confirmed=TRUE,seed=3)
  guard <- nlrFlow:::.nl_boot_jackknife_units
  expect_equal(length(unique(guard(f,b))),12L)
  expect_error(nlrFlow:::.nl_boot_jackknife(f,b),'at least five independent units and ten valid draws')
  z <- b; z$sampling_spec$keys[[1]] <- as.character(seq_len(nrow(d)))
  expect_error(guard(f,z),'one independent unit per whole block')
  z <- b; z$sampling_spec$keys[[1]] <- d$site
  expect_error(guard(f,z),'one independent unit per whole block')
  z <- b; z$sampling_spec$keys[[1]][1] <- NA_character_
  expect_error(guard(f,z),'complete row-aligned sampling key')
  z <- b; z$sampling_spec$keys[[1]] <- z$sampling_spec$keys[[1]][-1]
  expect_error(guard(f,z),'complete row-aligned sampling key')
  z <- b; z$type <- 'hierarchical'
  expect_error(guard(f,z),'multistage acceleration')
  z <- b; z$sampling_spec$design_confirmed <- FALSE
  expect_error(guard(f,z),'one independent unit per whole block')
  z <- b; z$sampling_spec$keys[[1]] <- paste0('renamed-',z$sampling_spec$keys[[1]])
  expect_equal(length(unique(guard(f,z))),12L)
  expect_error(suppressWarnings(nl_confint(f,'bootstrap',boot=z,bootstrap_interval='bca')),'payload changed')
})
