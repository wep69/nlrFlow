test_that("15O integer residuals are promoted before subtraction", {
  f <- nlrFlow:::.nl_legacy_error_metrics
  expect_warning(z <- f(c(2147483647L,0L),c(-2147483647L,0L)), NA)
  expect_equal(z, c(RMSE=4294967294/sqrt(2),MAE=2147483647), tolerance=1e-12)
  expect_equal(f(c(-2147483647L,0L),c(2147483647L,0L)),z)
  expect_equal(f(c(NA_integer_,4L),c(0L,0L)),c(RMSE=4,MAE=4))
  expect_equal(f(c(3L,4L),c(0L,0L)),c(RMSE=sqrt(12.5),MAE=3.5))
  expect_equal(f(c(1e200,-1e200),c(0,0)),c(RMSE=1e200,MAE=1e200))
  expect_true(all(is.nan(f(NA_integer_,0L))))
  expect_identical(f(c(Inf,0),c(0,0)),c(RMSE=Inf,MAE=Inf))
  expect_error(f(1:3,1L),"aligned")
})
