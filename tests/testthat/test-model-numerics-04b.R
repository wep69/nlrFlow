# Tests prepared for native R execution. No optional package needed.
num_par <- function(m) setNames(nlrFlow:::.nl_model_contracts()[[m]]$anchor,nl_model_info(m)$parameters)
num_eval <- function(m,x,p=num_par(m)) nlrFlow:::.nl_rhs_eval(nlrFlow:::.nl_model_formula(m,"y","x"),data.frame(x=x),p)
test_that("all 24 anchors pass scientific point checks and invalid parameters fail", {
  for(m in nl_models()$model) {
    ct <- nlrFlow:::.nl_model_contracts()[[m]]; p <- num_par(m)
    expect_true(nlrFlow:::.nl_check_model_parameters(m,p,ct$grid))
    p[1] <- Inf; expect_error(nlrFlow:::.nl_check_model_parameters(m,p),"Cannot verify")
  }
})
test_that("negative and zero unsupported predictor domains are refused", {
  expect_error(nl_simulate("weibull_growth",-1,num_par("weibull_growth")),"Negative predictor")
  expect_error(nl_simulate("log_logistic4",-1,num_par("log_logistic4")),"Negative predictor")
  expect_error(nl_simulate("power",0,num_par("power")),"strictly positive")
  expect_error(nl_simulate("von_bertalanffy",-100,num_par("von_bertalanffy")),"Inadmissible")
})
test_that("zero dose log logistic gives exact limits for both slope signs", {
  p <- num_par("log_logistic4"); expect_equal(num_eval("log_logistic4",0,p),unname(p["top"]))
  p["slope"] <- -p["slope"]; expect_equal(num_eval("log_logistic4",0,p),unname(p["bottom"]))
  expect_true(all(is.finite(num_eval("log_logistic4",c(0,1e-200,1e200),p))))
})
test_that("rationalized hyperbola handles both convexity limits", {
  p <- num_par("nonrectangular_hyperbola"); x <- c(0,1,20,1e100)
  p["theta"] <- 0
  expect_equal(num_eval("nonrectangular_hyperbola",x,p),num_eval("rectangular_hyperbola",x,p[c("Amax","alpha","Rd")]))
  p["theta"] <- 1
  expect_equal(num_eval("nonrectangular_hyperbola",x,p),pmin(p["alpha"]*x,p["Amax"])-p["Rd"])
  expect_error(nlrFlow:::.nl_registered_jacobian("nonrectangular_hyperbola",20,p),"Nondifferentiable")
})
test_that("stable evaluation retains tiny Weibull growth and extreme Richards values", {
  expect_gt(num_eval("weibull_growth",1e-12),0)
  expect_true(all(is.finite(num_eval("richards",c(-1e5,1e5)))))
  expect_equal(num_eval("hill",c(0,1e200)),c(2,10))
  expect_equal(num_eval("van_genuchten",c(0,1e200)),c(.45,.08))
})
test_that("ten analytic Jacobians agree with interior central differences", {
  for(m in nlrFlow:::.nl_analytic_models()) {
    p <- num_par(m); x <- nlrFlow:::.nl_model_contracts()[[m]]$grid
    J <- nlrFlow:::.nl_registered_jacobian(m,x,p)
    F <- nlrFlow:::.nl_local_jacobian(nlrFlow:::.nl_model_formula(m,"y","x"),data.frame(x=x),p,1e-6)
    expect_equal(J,F,tolerance=2e-5,info=m)
  }
})
test_that("nondifferentiable points and invalid perturbations fail closed", {
  expect_error(nlrFlow:::.nl_registered_jacobian("linear_plateau",4,num_par("linear_plateau")),"Nondifferentiable")
  p <- num_par("nonrectangular_hyperbola");p["theta"] <- 0
  expect_error(nlrFlow:::.nl_registered_jacobian("nonrectangular_hyperbola",1,p),"Inadmissible")
})
test_that("open bound maps roundtrip and reject exact boundaries", {
  x <- c(a=2,b=.25,c=-3,d=4);l <- c(a=0,b=0,c=-Inf,d=-Inf);u <- c(a=Inf,b=1,c=0,d=Inf)
  z <- nlrFlow:::.nl_open_transform(x,l,u)
  expect_equal(nlrFlow:::.nl_open_transform(z,l,u,inverse=TRUE),x)
  x["a"] <- 0;expect_error(nlrFlow:::.nl_open_transform(x,l,u),"interior")
  z["b"] <- 1000;expect_error(nlrFlow:::.nl_open_transform(z,l,u,inverse=TRUE),"boundary")
})
test_that("boundary margins are dimensioned and coupled restrictions remain explicit", {
  p <- num_par("nonrectangular_hyperbola");p["theta"] <- 0
  z <- nlrFlow:::.nl_boundary_report("nonrectangular_hyperbola",p,setNames(rep(1,4),names(p)))
  expect_true(z$near_boundary[z$parameter=="theta"])
  expect_true(any(grepl("theta_s>theta_r",nl_model_info("van_genuchten")$parameter_bounds$coupled_constraint)))
})
test_that("registered fit checks support and exposes analytic identification", {
  x <- seq(.5,15,length.out=40);d <- data.frame(x=x,y=10*x/(3+x)+.01*sin(x))
  f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2))
  z <- nl_identify(f);expect_identical(z$gradient_method,"analytic");expect_equal(nrow(z$boundary),2L)
  expect_error(predict(f,newdata=data.frame(x=-1)),"Negative predictor")
})
