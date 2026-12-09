test_that("07E time alignment is explicit and NA is preserved", {
  d <- data.frame(t=c(0,.1,.4),y=c(1,NA,2))
  expect_true(nlrFlow:::.nl_ss_data(d))
  expect_error(nl_state_space(NULL,d[c(2,1,3),]),"strictly increasing")
  expect_error(nlrFlow:::.nl_ss_data(data.frame(t=c(0,0),y=1:2)),"strictly increasing")
  expect_error(nlrFlow:::.nl_ss_data(data.frame(t=1:2,y=c(1,Inf))),"Inf")
})
test_that("07E native status does not infer convergence from object return", {
  f <- list(par.fixed=c(sx=.2,sy=.1),nll=-1,convergence=0)
  expect_identical(nlrFlow:::.nl_ss_status(f)$state,"converged")
  f$convergence <- 1; expect_identical(nlrFlow:::.nl_ss_status(f)$state,"nonconverged")
  f$convergence <- NULL; expect_identical(nlrFlow:::.nl_ss_status(f)$state,"unknown")
  f$convergence <- 0; f$nll <- Inf; expect_identical(nlrFlow:::.nl_ss_status(f)$state,"invalid")
})
test_that("07E decomposition refuses overlap and unresolved parameter names", {
  f <- structure(list(fit=list(par.fixed=c(sx=.2),nll=2,convergence=0)),class="nlr_state_space")
  expect_error(nl_error_decompose(f,"sx","sx"),"overlap")
  expect_error(nl_error_decompose(f,"sx","sy"),"Unresolved")
  expect_error(nl_error_decompose(f,"sx","sy",c(sx=.3,sy=.1)),"overlap")
  z <- nl_error_decompose(f,"sx","sy",c(sy=.1))
  expect_equal(z$observation_parameters,c(sy=.1))
  expect_identical(z$parameter_table$source,c("native_estimate","user_declared_fixed"))
  expect_equal(z$parameter_table$standard_error,c(NA_real_,0))
})
test_that("07E covariance is name-aligned and confounding only screened", {
  b <- c(sx=.2,sy=.1); v <- matrix(c(.04,.0195,.0195,.01),2,dimnames=list(names(b),names(b)))
  f <- structure(list(fit=list(par.fixed=b,cov.fixed=v[2:1,2:1],nll=2,convergence=0)),class="nlr_state_space")
  z <- nl_error_decompose(f,"sx","sy")
  expect_equal(z$parameter_covariance,v)
  expect_equal(unname(z$cross_component_correlation),matrix(.975,1))
  expect_true(any(grepl("confounding",z$warnings)))
  f$fit$cov.fixed[1,1] <- -1
  expect_null(nl_error_decompose(f,"sx","sy")$parameter_covariance)
  f$fit$cov.fixed <- v; f$fit$convergence <- 1
  expect_true(all(is.na(nl_error_decompose(f,"sx","sy")$parameter_table$standard_error)))
})
test_that("07E exact scalar OU reference matches independent fixtures", {
  d <- utils::read.csv(system.file("metadata/state_space_07E/07E_reference_data.csv",package="nlrFlow"),na.strings="nan")
  for(z in split(d,d$case)) {
    f <- nlrFlow:::.nl_ss_ou_reference(z$t,z$y,z$theta[1],z$mu[1],z$sigma_x[1],z$sigma_y[1],z$m0[1],z$P0[1])
    for(nm in intersect(names(f),names(z))) expect_equal(f[[nm]],z[[nm]],tolerance=2e-8,info=paste(z$case[1],nm))
  }
})
