.fixture_06a <- function(weighted=FALSE) {
  x <- seq(.2,20,length.out=40); d <- data.frame(x=x,y=10*x/(3+x)+.08*sin(x),w=seq(.5,3,length.out=40))
  if(weighted) nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2),weights=d$w)
  else nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2))
}
test_that("case plans preserve duplicate rows and aligned weights", {
  f <- .fixture_06a(TRUE); b <- nl_boot(f,R=10,seed=12,keep_resamples=TRUE)
  expect_equal(b$contract_version,5L); expect_true(any(b$converged))
  for(i in seq_len(b$R)) {
    z <- b$resamples[[i]]; expect_length(z$rows,nrow(f$data)); expect_null(z$noise)
    expect_identical(z$root_row_id,f$provenance$lineage$root_row_id[z$rows])
    expect_identical(b$attempts$weights_sha256[i],nlrFlow:::.nl_boot_hash(f$provenance$sample$rows$weight[z$rows]))
    expect_identical(b$attempts$response_sha256[i],nlrFlow:::.nl_boot_hash(f$data$y[z$rows]))
  }
})
test_that("residual bootstrap resamples centered standardized residuals", {
  f <- .fixture_06a(TRUE); err <- nlrFlow:::.nl_error_model(f,"inverse_variance")
  b <- nl_boot(f,R=6,type="residual",error_model="inverse_variance",seed=42,keep_resamples=TRUE)
  expect_true(any(b$converged))
  for(z in b$resamples) {
    expect_identical(z$rows,seq_len(nrow(f$data)))
    expect_equal(z$noise,err$centered[z$draw]/sqrt(err$weights))
  }
})
test_that("parametric errors use plug-in Gaussian precision scale", {
  f <- .fixture_06a(TRUE); err <- nlrFlow:::.nl_error_model(f,"inverse_variance")
  b <- nl_boot(f,R=5,type="parametric",error_model="inverse_variance",seed=77,keep_resamples=TRUE)
  ref <- nlrFlow:::.nl_with_seed(77,stats::rnorm(nrow(f$data),sd=err$sigma/sqrt(err$weights)))
  expect_equal(b$resamples[[1]]$noise,ref)
  expect_true(any(b$converged)); expect_equal(b$error_scale,err$sigma)
  expect_error(nl_boot(f,R=2,type="parametric"),"model-specific error adapter")
})
test_that("seeded plans are repeatable and caller seed is preserved", {
  f <- .fixture_06a(); set.seed(4321); before <- .Random.seed
  a <- nl_boot(f,R=5,seed=42,keep_resamples=TRUE); expect_identical(.Random.seed,before)
  b <- nl_boot(f,R=5,seed=42,keep_resamples=TRUE)
  expect_identical(a$resamples,b$resamples); expect_equal(a$coefficients,b$coefficients)
  expect_identical(a$attempts$rows_sha256,b$attempts$rows_sha256)
})
test_that("minimal audit is retained without full resampling plans", {
  f <- .fixture_06a(); b <- nl_boot(f,R=5,seed=12)
  expect_null(b$resamples); expect_equal(nrow(b$attempts),5)
  expect_equal(b$n_valid,sum(b$converged)); expect_identical(b$attempts$status=="accepted",b$converged)
  expect_true(all(is.na(b$coefficients[!b$converged,,drop=FALSE])))
  expect_true(all(nchar(b$attempts$rows_sha256)==64))
  expect_identical(b$scientific_validation,"not_established")
})
test_that("tampered draw payload is rejected by uncertainty consumers", {
  f <- .fixture_06a(); b <- nl_boot(f,R=8,seed=42)
  expect_true(any(b$converged)); j <- which(b$converged)[1]; b$coefficients[j,1] <- b$coefficients[j,1]+1
  expect_error(nl_confint(f,method="bootstrap",boot=b),"Bootstrap payload changed")
})
test_that("old bootstrap objects and malformed storage flags are rejected", {
  f <- .fixture_06a(); b <- nl_boot(f,R=5); b$contract_version <- 2L
  expect_error(nl_confint(f,method="bootstrap",boot=b),"does not match")
  expect_error(nl_boot(f,R=2,keep_resamples=NA),"scalar logical")
})
test_that("rank deficient resamples remain recorded failures", {
  x <- c(rep(1,5),2)
  d <- data.frame(x=x,y=10*x/(3+x)+c(.05,-.05,.1,-.1,.03,0))
  f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2))
  expect_warning(b <- nl_boot(f,R=30,seed=2,keep_resamples=TRUE),"failure rate")
  degenerate <- vapply(b$resamples,function(z) length(unique(d$x[z$rows]))<2L,logical(1))
  expect_true(any(degenerate)); expect_false(any(b$converged[degenerate]))
  expect_true(all(!is.na(b$failure_reason[degenerate])))
  expect_true(all(is.na(b$coefficients[degenerate,,drop=FALSE])))
})
test_that("boot payload survives a trusted RDS round trip", {
  f <- .fixture_06a(); b <- nl_boot(f,R=8,seed=8,keep_resamples=TRUE)
  p <- tempfile(fileext=".rds"); saveRDS(list(f=f,b=b),p); z <- readRDS(p); unlink(p)
  expect_silent(nlrFlow:::.nl_boot_integrity(z$f,z$b))
  expect_equal(suppressWarnings(nlrFlow:::.nl_boot_draws(z$f,z$b)),b$coefficients[b$converged,,drop=FALSE])
})
test_that("case, residual and parametric output support percentile uncertainty", {
  f <- .fixture_06a(); for(t in c("case","residual","parametric")) {
    b <- nl_boot(f,R=20,type=t,seed=123)
    ci <- suppressWarnings(nl_confint(f,method="bootstrap",boot=b))
    expect_equal(ci$n_attempted,rep(20L,nrow(ci))); expect_true(all(ci$lower<=ci$upper))
  }
})
