# 04A tests use package-owned expressions, never arbitrary user text.
mc_eval <- function(rhs, vars) eval(parse(text=rhs), envir=as.list(vars), enclos=baseenv())
mc_map <- function(mapping, vars) vapply(mapping, mc_eval, numeric(1), vars=vars)
mc_check <- function(model) {
  z <- nl_model_info(model); ct <- nlrFlow:::.nl_model_contracts()[[model]]
  p <- setNames(ct$anchor,z$parameters)
  y <- mc_eval(z$rhs,c(as.list(p),list(x=ct$grid)))
  expect_true(all(is.finite(y)), info=model)
  a <- z$model_contract$alternative
  if (!is.null(a)) {
    q <- mc_map(a$forward,p); back <- mc_map(a$reverse,q)
    expect_equal(back[z$parameters],p,tolerance=1e-10,info=model)
    expect_equal(mc_eval(a$rhs,c(as.list(q),list(x=ct$grid))),y,tolerance=1e-10,info=model)
  }
}
test_that("all 24 model contracts match the canonical parameter order", {
  reg <- nl_models(); expect_equal(nrow(reg),24L)
  for (m in reg$model) {
    z <- nl_model_info(m)
    expect_identical(z$parameters,z$parameter_table$parameter)
    expect_true(all(nzchar(z$parameter_table$meaning)))
    expect_true(all(nzchar(z$parameter_table$unit)))
    expect_identical(z$model_contract$schema_version,1L)
  }
})
test_that("recommended and enforced support are separate", {
  states <- vapply(nl_models()$model,function(m) nl_model_info(m)$model_contract$enforcement,"")
  expect_equal(sum(states=="registered_point_checks_04B"),24L)
  expect_error(nl_model_info(NA_character_),"Unknown model")
  expect_error(nl_model_info(c("hill","power")),"Unknown model")
})
test_that("growth and sigmoidal parameterizations agree", {
  for (m in c("logistic","gompertz","richards","chapman_richards","monomolecular","weibull_growth","von_bertalanffy")) mc_check(m)
})
test_that("fertility and allometric parameterizations agree", {
  for (m in c("mitscherlich","linear_plateau","quadratic_plateau","power")) mc_check(m)
})
test_that("dose and saturation parameterizations agree", {
  for (m in c("michaelis_menten","hill","emax","log_logistic4","brain_cousens","substrate_inhibition")) mc_check(m)
})
test_that("hydraulic and sorption parameterizations agree", {
  for (m in c("langmuir","freundlich","van_genuchten")) mc_check(m)
  z <- nl_model_info("van_genuchten"); expect_equal(z$parameter_table$unit,c("1","1","1/X","1"))
})
test_that("peak, decay and photosynthetic contracts agree on their support", {
  for (m in c("gaussian_peak","exponential_decay","rectangular_hyperbola","nonrectangular_hyperbola")) mc_check(m)
  expect_null(nl_model_info("nonrectangular_hyperbola")$model_contract$alternative)
  expect_match(nl_model_info("nonrectangular_hyperbola")$model_contract$limitation,"Rationalized physical equation")
})
test_that("units and meanings disambiguate overloaded parameter names", {
  units <- function(m,p) with(nl_model_info(m)$parameter_table,unit[parameter==p])
  expect_identical(units("linear_plateau","slope"),"Y/X")
  expect_identical(units("log_logistic4","slope"),"1")
  expect_identical(units("rectangular_hyperbola","alpha"),"Y/X")
  expect_identical(units("van_genuchten","alpha"),"1/X")
  expect_match(nl_model_info("brain_cousens")$parameter_table$meaning[3],"not generally ED50")
})

test_that("all canonical models reproduce independent scientific anchors", {
  a <- list(logistic=c(3,5),gompertz=c(4,10/exp(1)),richards=c(4,10/2^(1/1.8)),
    chapman_richards=c(0,0),mitscherlich=c(0,3),michaelis_menten=c(2,5),hill=c(3,6),
    monomolecular=c(0,2),power=c(1,2),linear_plateau=c(4,8),quadratic_plateau=c(4,10),
    rectangular_hyperbola=c(0,-1),nonrectangular_hyperbola=c(0,-1),gaussian_peak=c(3,10),
    weibull_growth=c(4,10*(1-exp(-1))),von_bertalanffy=c(0,10*0.2^3),emax=c(3,-1),
    exponential_decay=c(0,10),langmuir=c(0,0),freundlich=c(0,0),van_genuchten=c(0,.45),
    log_logistic4=c(3,6),substrate_inhibition=c(4,5),brain_cousens=c(3,6.75))
  for (m in names(a)) {
    z <- nl_model_info(m); ct <- nlrFlow:::.nl_model_contracts()[[m]]
    p <- setNames(ct$anchor,z$parameters)
    expect_equal(mc_eval(z$rhs,c(as.list(p),list(x=a[[m]][1]))),a[[m]][2],tolerance=1e-10,info=m)
    alt <- z$model_contract$alternative
    if (!is.null(alt)) expect_identical(names(alt$units),names(alt$forward))
  }
})
