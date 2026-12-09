test_that("TOST separates equivalence from nonsignificance and directional relevance", {
  d <- data.frame(estimate=c(.05,.05,.8,-.8,.25),se=c(.04,.5,.1,.1,.04),df=30)
  z <- nl_practical_effect(d,-.3,.3,adjust="none")$summary
  expect_equal(z$classification,c("equivalent","inconclusive","benefit","harm","inconclusive"))
  expect_equal(z$p_equivalence,pmax(z$p_lower,z$p_upper))
  expect_equal(z$p_equivalence<.05,z$tost_lower>-.3 & z$tost_upper<.3)
  expect_true(z$different_from_zero[5]); expect_false(z$different_from_zero[2])
  expect_true(z$noninferior[1]); expect_false(z$noninferior[4])
})
test_that("multiplicity covers all claims, including noninferiority", {
  d <- data.frame(estimate=c(.05,.7),se=c(.1,.2),df=c(20,Inf))
  z <- nl_practical_effect(d,-.3,.3)
  nms <- c("equivalence","benefit","harm","noninferiority","difference")
  p <- as.matrix(z$summary[paste0("p_",nms)])
  expect_equal(as.numeric(as.matrix(z$summary[paste0("adjusted_",nms)])),stats::p.adjust(as.vector(p),"holm"))
  expect_equal(z$family_size,10)
  expect_identical(z$status,"exploratory")
})
test_that("posterior mass is exhaustive including boundaries, without a decision", {
  x <- cbind(y=c(-2,-1,0,1,2),z=c(0,0,0,0,0))
  z <- nl_practical_effect(x,-1,1,method="posterior")
  a <- z$summary
  expect_equal(a$prob_rope,c(.2,1));expect_equal(a$prob_boundary,c(.4,0))
  expect_equal(unname(rowSums(a[c("prob_harm","prob_rope","prob_benefit","prob_boundary")])),c(1,1))
  expect_equal(a$prob_noninferior,c(.6,1));expect_false("classification" %in% names(a))
  expect_equal(z$adjustment,"not_applicable")
})
test_that("log ratio margins, normal reference and asymmetric thresholds are explicit", {
  z <- nl_practical_effect(data.frame(estimate=log(1.02),se=.02,df=Inf),log(.9),log(1.1),scale="log_ratio",adjust="none",prespecified=TRUE)
  expect_equal(z$summary$p_lower,pnorm((log(1.02)-log(.9))/.02,lower.tail=FALSE))
  expect_equal(z$scale,"log_ratio");expect_equal(z$status,"prespecified_declared_not_verified")
  expect_equal(z$summary$estimate,log(1.02))
})
test_that("invalid inputs and unaligned named margins are rejected", {
  d <- data.frame(estimate=c(0,1),se=c(.1,.2),df=12,row.names=c("A","B"))
  expect_error(nl_practical_effect(d,c(B=-1,A=-1),1),"match effect names")
  expect_error(nl_practical_effect(d,0,1),"straddle")
  expect_error(nl_practical_effect(transform(d,se=0),-1,1),"SE positive")
  expect_error(nl_practical_effect(transform(d,df=NA_real_),-1,1),"df positive")
  expect_error(nl_practical_effect(matrix(1,3,1),-1,1,method="posterior"),"unique")
  expect_error(nl_practical_effect(d,-1,1,alpha=.5),"alpha")
})
test_that("Wald output agrees with independent reference fixtures", {
  p <- system.file("metadata","validation_11D","11D_wald_reference.csv",package="nlrFlow")
  expect_true(nzchar(p))
  ref <- read.csv(p)
  # Python writes inf for normal reference; explicitly parse to R Inf.
  d <- data.frame(estimate=ref$estimate,se=ref$se,df=as.numeric(ifelse(tolower(as.character(ref$df))=="inf","Inf",as.character(ref$df))))
  z <- nl_practical_effect(d,ref$L,ref$U)$summary
  for(k in c("equivalence","benefit","harm","noninferiority","difference")) {
    expect_equal(z[[paste0("p_",k)]],ref[[paste0("p_",k)]],tolerance=1e-10)
    expect_equal(z[[paste0("adjusted_",k)]],ref[[paste0("holm_",k)]],tolerance=1e-10)
  }
  expect_equal(z$tost_lower,ref$tost_lower,tolerance=1e-10)
  expect_equal(z$tost_upper,ref$tost_upper,tolerance=1e-10)
})
