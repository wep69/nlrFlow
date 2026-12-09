# Tests for the validation contracts; execute with R and testthat.
validation_data_01f4 <- function() {
  x <- rep(seq(1,20,length.out=10),6)
  data.frame(x=x,y=10*x/(4+x)+.12*sin(seq_along(x)),unit=rep(letters[1:6],each=10),stratum=rep(c("A","B"),each=30))
}
validation_fit_01f4 <- function(d=validation_data_01f4(), weights=NULL) {
  nl_fit(y~a*x/(b+x),d,start=list(a=9,b=3),engine="nls",weights=weights)
}
test_that("global error aggregation differs from averaging fold RMSE", {
  m <- nlrFlow:::.nl_error_metrics(c(1,-1,3,-3))
  expect_equal(unname(m["RMSE"]),sqrt(5)); expect_equal(unname(m["MAE"]),2)
})
test_that("groups cannot cross folds and RNG is restored", {
  d <- validation_data_01f4(); set.seed(8); state <- .Random.seed
  f <- nlrFlow:::.nl_fold_assignment(d,3,12,"unit")
  expect_identical(.Random.seed,state)
  expect_true(all(vapply(split(f,d$unit),function(x) length(unique(x))==1L,logical(1))))
  expect_error(nlrFlow:::.nl_fold_assignment(d,3,12,"unit",rep(1:3,20)),"crosses")
  expect_error(nlrFlow:::.nl_fold_assignment(d,7,12,"unit"),"exceeds")
})
test_that("CV yields complete row-aligned predictions and pooled metrics", {
  f <- validation_fit_01f4(); v <- nl_cv(f,k=3,group="unit")
  expect_identical(v$status,"complete"); expect_equal(v$n_predicted,60)
  expect_equal(v$RMSE,sqrt(mean((v$oof$observed-v$oof$predicted)^2)))
  expect_equal(v$MAE,mean(abs(v$oof$observed-v$oof$predicted)))
})
test_that("failed fold is not silently excluded from pooled performance", {
  f <- validation_fit_01f4(); f$fit_spec$args$unknown_vector <- c(1,2)
  v <- nl_cv(f,k=3,group="unit")
  expect_identical(v$status,"incomplete"); expect_true(is.na(v$RMSE)); expect_equal(v$n_predicted,0)
  expect_true(all(nzchar(v$folds$failure)))
})
test_that("registered auto starts are recomputed using training rows", {
  d <- validation_data_01f4()
  f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls")
  tr <- which(d$unit!="a")
  z <- nlrFlow:::.nl_validation_refit(f,tr)
  expect_equal(z$fit_spec$args$start,nl_start(d[tr,],"y","x","michaelis_menten"))
})
test_that("conformal rank includes the infinite sentinel", {
  expect_identical(nlrFlow:::.nl_conformal_quantile(1:9,.05),Inf)
  expect_equal(nlrFlow:::.nl_conformal_quantile(1:19,.05),19)
  expect_equal(nlrFlow:::.nl_conformal_quantile(1:9,.2),8)
  expect_error(nlrFlow:::.nl_conformal_quantile(c(1,NA),.2),"finite")
})
test_that("row conformal rejects invalid calibration indices", {
  f <- validation_fit_01f4()
  expect_error(nl_conformal(f,indices=c(1,2.5),prespecified=TRUE),"integer")
  expect_error(nl_conformal(f,indices=c(1,1),prespecified=TRUE),"distinct")
  expect_warning(z<-nl_conformal(f,indices=1:3,prespecified=TRUE),"Too few")
  expect_true(all(is.infinite(z$interval$.upper)))
})
test_that("cluster calibration has one maximum score per held-out unit", {
  f <- validation_fit_01f4()
  z <- nl_conformal_group(f,"unit",alpha=.5,calibration_fraction=.5,prespecified=TRUE)
  expect_equal(length(z$scores),3)
  expect_equal(z$scores,vapply(split(z$row_scores,f$data$unit[z$calibration_rows]),max,numeric(1)))
  expect_length(intersect(f$data$unit[z$training_rows],z$calibration_clusters),0)
})
test_that("Mondrian strata have no pooled fallback", {
  f <- validation_fit_01f4()
  expect_warning(z<-nl_conformal_group(f,"unit",strata="stratum",min_scores=5,prespecified=TRUE),"unbounded")
  expect_true(all(is.infinite(z$quantile_by_stratum))); expect_true(is.na(z$global_quantile))
  d <- f$data; d$stratum[1] <- "B"
  expect_error(nl_conformal_group(validation_fit_01f4(d),"unit",strata="stratum",prespecified=TRUE),"exactly one")
})
test_that("sample and weights contracts prevent invalid IC rankings", {
  d <- validation_data_01f4(); f <- validation_fit_01f4(d)
  g <- validation_fit_01f4(d,weights=rep(c(1,2),30)); tab <- nl_compare(list(a=f,b=g))
  expect_true(all(is.na(tab$AIC))); expect_error(nl_select(list(a=f,b=g)),"no partial ranking")
  d$y[1] <- d$y[1]+.01; h <- validation_fit_01f4(d)
  expect_error(nl_compare(list(a=f,b=h)),"ordered response")
  expect_equal(nl_compare(list(a=f))$AIC,stats::AIC(f))
})
test_that("shared folds and unnamed candidate selection are consistent", {
  f <- validation_fit_01f4(); d <- f$data
  g <- nl_fit(y~a*x/(b+x)+c0,d,start=list(a=9,b=3,c0=.1),engine="nls")
  t <- nl_compare(list(f,g),cv=TRUE,k=3,group="unit")
  expect_equal(attr(t,"fold_id"),nl_cv(f,k=3,group="unit")$fold_id)
  expect_s3_class(nl_select(list(f,g),criterion="AIC"),"nlrfit")
})
test_that("nested tests distinguish F and likelihood ratio and block bypass", {
  f <- validation_fit_01f4(); d <- f$data
  g <- nl_fit(y~a*x/(b+x)+c0,d,start=list(a=9,b=3,c0=.1),engine="nls")
  expect_error(nl_lrt(f,f,TRUE),"more parameters")
  expect_error(stats::anova(f,g),"blocked")
  Ftest <- nl_lrt(f,g,TRUE,"F"); L <- nl_lrt(f,g,TRUE,"LRT")
  expect_equal(Ftest$statistic,(deviance(f)-deviance(g))/(deviance(g)/df.residual(g)),tolerance=1e-8)
  expect_equal(L$statistic,2*(as.numeric(logLik(g))-as.numeric(logLik(f))),tolerance=1e-8)
})
