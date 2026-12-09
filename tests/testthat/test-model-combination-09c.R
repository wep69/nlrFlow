.combination_09c <- function() {
  d <- data.frame(x=1:30); d$y <- 10*d$x/(4+d$x)+.1*sin(d$x)
  list(a=nl_fit(y~a*x/(b+x),d,start=list(a=9,b=3),engine="nls"),
       b=nl_fit(y~a*x/(b+x)+c0,d,start=list(a=9,b=3,c0=.1),engine="nls"))
}
test_that("stacking simplex optimum and equal-unit target are distinct", {
  y <- c(0,0,0,1); p <- cbind(rep(0,4),rep(1,4)); u <- c(1,1,1,2)
  for(equal in c(FALSE,TRUE)) {
    z <- nlrFlow:::.nl_stack_weights(y,p,u,equal)
    expect_true(z$converged); expect_equal(z$weights,if(equal)c(.5,.5) else c(.75,.25),tolerance=1e-7)
    expect_true(z$gap<=1e-9)
  }
  z<-nlrFlow:::.nl_stack_weights(rep(1,4),p,u)
  expect_equal(z$weights,c(0,1),tolerance=1e-7)
})
test_that("mixture decomposition is not a weighted-estimator standard error", {
  z<-nlrFlow:::.nl_average_moments(matrix(c(1,3),1),c(.25,.75),matrix(c(4,1),1))
  expect_equal(z$.fitted,2.5);expect_equal(z$.between_variance,.75)
  expect_equal(z$.within_variance,1.75);expect_equal(z$.mixture_variance,2.5)
})
test_that("future validation is shared and unit scores can select", {
  f<-.combination_09c(); z<-nl_compare(f,cv=TRUE,k=3,target="future",time="x",initial=12,gap=1,prespecified=TRUE)
  expect_identical(attr(z,"cv_target"),"future");expect_true(all(attr(z,"fold_id")[1:12]==0))
  expect_true(all(z$CV_status=="complete")); expect_true(all(is.finite(z$CV_unit_RMSE)))
  expect_s3_class(nl_select(f,"CV_unit_RMSE",k=3,target="future",time="x",initial=12,gap=1),"nlrfit")
})
test_that("Akaike weights map by candidate identity and delta mixture is explicit", {
  f<-.combination_09c(); z<-nl_model_average(f,method="AICc",newdata=data.frame(x=c(3,9)))
  t<-z$comparison;expect_equal(unname(z$weights[t$model]),t$Akaike_weight)
  expect_equal(z$predictions$.fitted,drop(z$components%*%z$weights));expect_true(all(is.na(z$predictions$.mixture_variance)))
  q<-nl_model_average(f,method="equal",uncertainty="delta_mixture",newdata=data.frame(x=c(3,9)))
  expect_equal(q$predictions$.mixture_variance,q$predictions$.within_variance+q$predictions$.between_variance)
})
test_that("failed candidate ledger is not silently ranked", {
  f<-structure(list(fits=.combination_09c(),failures=list(bad="nonconverged")),class="nlrfit_list")
  t<-nl_compare(f);expect_false(attr(t,"selection_allowed"));expect_true(all(is.na(t$Akaike_weight)))
  expect_identical(attr(t,"candidate_failures"),f$failures)
  expect_error(nl_select(f),"no partial ranking");expect_error(nl_model_average(f),"no partial combination")
  expect_true(isTRUE(attr(nl_compare(f,allow_failed=TRUE),"selection_allowed")))
})
test_that("stacking uses complete held-out rows, not full-fit predictions", {
  f<-.combination_09c(); z<-nl_model_average(f,method="stacking",k=3,target="future",time="x",initial=12,prespecified=TRUE)
  expect_true(z$optimization$converged);expect_equal(sum(z$weights),1);expect_true(all(z$weights>=0))
  cv<-attr(z$comparison,"cv_results"); i<-which(cv[[1]]$oof$scored)
  p<-cbind(cv[[1]]$oof$predicted[i],cv[[2]]$oof$predicted[i]); y<-cv[[1]]$oof$observed[i]
  expect_equal(unname(z$stacking_training_metrics["RMSE"]),sqrt(mean((y-drop(p%*%z$weights))^2)))
})
