test_that("all registered models match independently evaluated landmark locations", {
  refs <- utils::read.csv(system.file("metadata/validation_11A/11A_landmarks.csv",package="nlrFlow"))
  contracts <- nlrFlow:::.nl_model_contracts()
  expect_equal(length(contracts),27L)
  # Historical fixture covers the original 24 models; Phase G landmarks for
  # beta_yin/unified_* are asserted in test-phase-g-engines-models.R.
  for (m in intersect(names(contracts), unique(refs$model))) {
    p <- stats::setNames(contracts[[m]]$anchor,nlrFlow:::.nl_registry()[[m]]$parameters)
    a <- nl_interpret_parameters(m,p)
    b <- refs[refs$model==m,]
    expect_equal(a$locations$characteristic,b$characteristic,info=m)
    expect_equal(a$locations$predictor,b$predictor,tolerance=1e-8,info=m)
    expect_equal(a$canonical$estimate,unname(p))
    if(length(contracts[[m]]$forward)) expect_true(all(a$alternative$status=="finite"))
  }
})
test_that("parameter names, units and support are validated", {
  p <- c(Asym=20,xmid=12,scal=3,nu=2)
  a <- nl_interpret_parameters("richards",p[c(4,2,1,3)],"day","g",c(0,5))
  expect_equal(a$canonical$parameter,names(p))
  expect_equal(a$canonical$display_unit,c("g","day","day","1"))
  expect_equal(a$locations$status,rep("outside_range",2))
  expect_error(nl_interpret_parameters("richards",p[-1]),"canonical")
  expect_error(nl_interpret_parameters("richards",p,x_unit=""),"Unit labels")
  expect_error(nl_interpret_parameters("richards",p,support=c(5,0)),"ordered")
  expect_error(nl_interpret_parameters("richards",replace(p,4,-1)),"Inadmissible")
})
test_that("soil suction convention is explicit", {
  p <- c(theta_r=.08,theta_s=.45,alpha=.2,n=1.8)
  a <- nl_interpret_parameters("van_genuchten",p,"cm","fraction",c(-20,0))
  expect_equal(a$locations$predictor,-5)
  expect_equal(a$locations$status,"inside_range")
  expect_error(nl_interpret_parameters("van_genuchten",p,y_unit="percent"),"fraction")
  expect_error(nl_interpret_parameters("van_genuchten",p,support=c(-1,1)),"mixed signs")
})
test_that("undefined inflections and nonfinite alternatives are retained", {
  a <- nl_interpret_parameters("weibull_growth",c(Asym=10,scal=3,shape=1))
  expect_equal(a$locations$status[a$locations$characteristic=="inflection"],"undefined_or_nonfinite")
  b <- nl_interpret_parameters("gompertz",c(Asym=10,k=1,xmid=1000))
  expect_equal(b$alternative$status[b$alternative$parameter=="B"],"nonfinite")
  c <- nl_interpret_parameters("richards",c(Asym=10,xmid=3,scal=1,nu=1000))
  expect_true(is.finite(c$locations$predictor[c$locations$characteristic=="half_response"]))
})
test_that("light response half gross saturation uses curvature, not net half", {
  p <- c(Amax=20,alpha=.05,theta=.8,Rd=2)
  a <- nl_interpret_parameters("nonrectangular_hyperbola",p)
  expect_equal(a$locations$predictor[a$locations$characteristic=="half_gross_saturation"],240)
  expect_null(a$alternative)
  expect_match(a$model_caution,"net saturation")
})
