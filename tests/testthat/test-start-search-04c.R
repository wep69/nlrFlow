# Prepared tests; no optional dependencies required for search itself.
start_fixture <- function() {
  x <- seq(0,20,length.out=40); data.frame(x=x,y=12*x/(3+x))
}
test_that("all registered anchors yield admissible heuristic proposals on nominal data", {
  for(m in nl_models()$model) {
    ct <- nlrFlow:::.nl_model_contracts()[[m]]
    x <- ct$grid; p <- setNames(ct$anchor,nl_model_info(m)$parameters)
    y <- nlrFlow:::.nl_rhs_eval(nlrFlow:::.nl_model_formula(m,"y","x"),data.frame(x=x),p)
    st <- nl_start(data.frame(x=x,y=y),"y","x",m)
    expect_true(nlrFlow:::.nl_check_model_parameters(m,unlist(st),x),info=m)
  }
})
test_that("adaptive search improves or retains a feasible objective", {
  z <- nl_start(start_fixture(),"y","x","michaelis_menten",strategy="adaptive",diagnostics=TRUE)
  expect_length(z$attempts,1)
  expect_lte(z$scaled_objective,z$attempts[[1]]$initial$value)
  expect_true(all(unlist(z$start)>0))
  expect_identical(z$scientific_validation,"not_established")
})
test_that("random and LHS starts are reproducible and preserve RNG", {
  d <- start_fixture(); set.seed(77); before <- .Random.seed
  for(s in c("random","lhs")) {
    a <- nl_start(d,"y","x","michaelis_menten",s,list(iter=4,maxit=30),TRUE)
    b <- nl_start(d,"y","x","michaelis_menten",s,list(iter=4,maxit=30),TRUE)
    expect_identical(a$attempts,b$attempts)
    expect_identical(.Random.seed,before)
    expect_length(a$attempts,4)
  }
})
test_that("grid respects the cap and includes the anchor", {
  d <- start_fixture()
  expect_error(nl_start(d,"y","x","michaelis_menten","grid",list(iter=4,grid_limit=10)),"Grid exceeds")
  a <- nl_start(d,"y","x","michaelis_menten","grid",list(iter=2,maxit=5),TRUE)
  expect_length(a$attempts,5)
})
test_that("weighted variable projection recovers an exact saturation curve", {
  d <- start_fixture(); z <- nl_start(d,"y","x","michaelis_menten","varpro",
    list(iter=3,weights=seq_len(nrow(d))),TRUE)
  expect_equal(unlist(z$start),c(Vmax=12,Km=3),tolerance=1e-3)
  expect_lt(z$scaled_objective,1e-8)
  expect_identical(z$linear_parameters,"Vmax")
})
test_that("all 17 affine subproblems recover noiseless linear coefficients", {
  for(m in nl_models()$model) {
    lin <- nlrFlow:::.nl_separable_parameters(m); if(!length(lin)) next
    ct <- nlrFlow:::.nl_model_contracts()[[m]]; p <- setNames(ct$anchor,nl_model_info(m)$parameters)
    x <- ct$grid; f <- nlrFlow:::.nl_model_formula(m,"y","x")
    y <- nlrFlow:::.nl_rhs_eval(f,data.frame(x=x),p); w <- seq_along(x)/length(x)
    a <- nlrFlow:::.nl_profile_linear(f,x,y,w,p,lin,max(abs(y)))
    expect_equal(a,p,tolerance=1e-7,info=m)
  }
})
test_that("projection rejects unavailable and constrained linear subproblems", {
  d <- start_fixture()
  expect_error(nl_start(d,"y","x","linear_plateau","varpro"),"not supported")
  expect_error(nl_start(d,"y","x","michaelis_menten","varpro",list(lower=c(Vmax=1,Km=0))),"constrained linear")
  expect_error(nlrFlow:::.nl_profile_linear(y~a+b*x,rep(1,5),rep(2,5),rep(1,5),c(a=1,b=1),c("a","b"),2),"Rank-deficient")
})
test_that("search refuses incomplete rows and invalid or misaligned weights", {
  d <- start_fixture(); d$y[1] <- NA_real_
  expect_error(nl_start(d,"y","x","michaelis_menten","adaptive"),"finite complete")
  d <- start_fixture()
  expect_error(nl_start(d,"y","x","michaelis_menten","adaptive",list(weights=rep(0,nrow(d)))),"Weights")
  expect_error(nl_start(d,"y","x","michaelis_menten","adaptive",list(weights=setNames(rep(1,nrow(d)),rev(rownames(d))))),"row-aligned")
})
test_that("user bounds intersect scientific bounds and failed searches expose attempts", {
  d <- start_fixture()
  expect_error(nl_start(d,"y","x","michaelis_menten","adaptive",list(upper=-1)),"Empty intersection")
  a <- nl_start(d,"y","x","michaelis_menten","adaptive",list(lower=c(Vmax=1,Km=1),upper=c(Vmax=15,Km=6)),TRUE)
  expect_true(all(unlist(a$start)>a$bounds$lower & unlist(a$start)<a$bounds$upper))
  h <- data.frame(x=seq(0,10,length.out=20),y=seq(0,1,length.out=20))
  e <- tryCatch(nl_start(h,"y","x","hill","adaptive",list(lower=c(bottom=2,top=0,EC50=1,h=1),upper=c(bottom=3,top=1,EC50=5,h=4))),error=identity)
  expect_s3_class(e,"nlr_start_search_error"); expect_length(e$attempts,1)
})
test_that("proposals remain compatible with the ordinary NLS interface", {
  d <- start_fixture(); d$y <- d$y + .02*sin(d$x)
  st <- nl_start(d,"y","x","michaelis_menten","varpro",list(iter=3))
  f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",start=st,engine="nls")
  expect_s3_class(f,"nlrfit"); expect_true(all(is.finite(coef(f))))
})
