conformal_fixture_09b <- function() {
  id <- rep(letters[1:12],each=8); x <- rep(1:8,12)
  d <- data.frame(id=id,x=x,y=10*x/(4+x)+.1*sin(seq_along(x)),s=1+x/8,st=rep(c("A","B"),each=48))
  nl_fit(y~a*x/(b+x),d,start=list(a=9,b=3),engine="nls")
}
test_that("explicit cluster split, scales and maximum scores are aligned", {
  f <- conformal_fixture_09b(); z <- nl_conformal_group(f,"id",calibration_clusters=letters[1:5],alpha=.2,scale="s",prespecified=TRUE)
  expect_length(intersect(z$training_clusters,z$calibration_clusters),0)
  expect_equal(z$scores,vapply(split(z$row_scores,f$data$id[z$calibration_rows]),max,numeric(1)))
  expect_equal(z$interval$.upper-z$interval$.prediction,z$global_quantile*f$data$s)
  expect_equal(z$calibration_summary$rank,5)
  expect_error(nl_conformal_group(f,"id",calibration_clusters=c("a","a"),prespecified=TRUE),"distinct")
  expect_error(nl_conformal_group(f,"id",scale="y",prespecified=TRUE),"scale")
})
test_that("random row target uses exactly one row in each cluster and preserves RNG", {
  f <- conformal_fixture_09b(); set.seed(13); old <- .Random.seed
  z <- nl_conformal_group(f,"id",alpha=.5,target="random_row",prespecified=TRUE)
  expect_identical(.Random.seed,old)
  expect_equal(unname(f$data$id[z$selected_calibration_rows]),names(z$scores))
  expect_equal(unname(z$scores),abs(f$data$y[z$selected_calibration_rows]-predict(z$fit,newdata=f$data[z$selected_calibration_rows,])))
  expect_identical(z$target_type,"random_row")
  zz <- nl_conformal_group(f,"id",alpha=.5,target="random_row",prespecified=TRUE)
  expect_identical(z$selected_calibration_rows,zz$selected_calibration_rows)
})
test_that("external evaluation distinguishes pooled, equal cluster and joint coverage", {
  i <- data.frame(.lower=c(0,0,0,0),.upper=c(2,2,2,2))
  e <- nlrFlow:::.nl_conformal_evaluation(i,c(1,1,1,3),c("a","a","a","b"))
  expect_equal(e$overall$row_coverage,.75); expect_equal(e$overall$equal_cluster_coverage,.5)
  expect_equal(e$overall$joint_cluster_coverage,.5); expect_equal(e$overall$mean_width,2)
  f <- conformal_fixture_09b(); nd <- f$data[1:16,]; nd$id <- rep(c("new1","new2"),each=8)
  z <- nl_conformal_group(f,"id",newdata=nd,alpha=.5,evaluate=TRUE,prespecified=TRUE)
  expect_equal(z$evaluation$overall$n_clusters,2)
  expect_error(nl_conformal_group(f,"id",newdata=f$data,alpha=.5,evaluate=TRUE,prespecified=TRUE),"disjoint")
})
test_that("Mondrian split requires both subsets, known strata and no fallback", {
  f <- conformal_fixture_09b()
  expect_error(nl_conformal_group(f,"id",strata="st",calibration_clusters=c("a","b"),prespecified=TRUE),"both")
  expect_warning(z <- nl_conformal_group(f,"id",strata="st",calibration_clusters=c("a","b","g","h"),alpha=.5,min_scores=3,prespecified=TRUE),"unbounded")
  expect_true(all(is.infinite(z$interval$.upper))); expect_true(all(!z$calibration_summary$finite))
  nd <- f$data[1:8,]; nd$st <- "C"
  expect_error(nl_conformal_group(f,"id",strata="st",newdata=nd,alpha=.5,prespecified=TRUE),"known")
})
test_that("score rank is exact, including insufficient calibration and tied scores", {
  expect_identical(nlrFlow:::.nl_conformal_quantile(rep(1,18),.05),Inf)
  expect_equal(nlrFlow:::.nl_conformal_quantile(rep(1,19),.05),1)
  expect_equal(nlrFlow:::.nl_conformal_quantile(1:9,.2),8)
  expect_error(nlrFlow:::.nl_conformal_scale(data.frame(s=c(1,0)),"s","y"),"positive")
  expect_error(nlrFlow:::.nl_conformal_labels(data.frame(g=c("a","")),"g"),"nonblank")
})
