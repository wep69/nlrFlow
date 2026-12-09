# Prepared for R validation; independent of optional backends.
model_eval_01f2 <- function(model,x,par) {
  f <- nlrFlow:::.nl_model_formula(model,"y","x")
  nlrFlow:::.nl_rhs_eval(f,data.frame(x=x),par)
}

test_that("van Genuchten uses suction magnitude and preserves the saturation limit", {
  p <- c(theta_r=.1,theta_s=.5,alpha=.2,n=2)
  expect_equal(model_eval_01f2("van_genuchten",c(-5,0,5),p),c(.1+.4/sqrt(2),.5,.1+.4/sqrt(2)))
  expect_error(nlrFlow:::.nl_check_model_parameters("van_genuchten",c(theta_r=.5,theta_s=.4,alpha=.2,n=2)),"Inadmissible")
  d <- data.frame(x=-1:-10,y=seq(.49,.2,length.out=10))
  expect_equal(nl_start(d,"y","x","van_genuchten"),nl_start(transform(d,x=abs(x)),"y","x","van_genuchten"))
})

test_that("Freundlich zero concentration is exact and negative concentration is refused", {
  expect_equal(model_eval_01f2("freundlich",c(0,4),c(Kf=2,n=2)),c(0,4))
  expect_error(nl_start(data.frame(x=c(-1,0,1),y=1:3),"y","x","freundlich"),"Negative predictor")
  expect_error(nlrFlow:::.nl_check_model_parameters("freundlich",c(Kf=2,n=0)),"Inadmissible")
})

test_that("Richards inflection is not nominal location", {
  p <- c(Asym=10,xmid=4,scal=2,nu=2); x <- seq(0,10,length.out=301)
  g <- nlrFlow:::.nl_grid_geometry(model_eval_01f2("richards",x,p),x,"richards",p)
  expect_equal(g$inflections,4-2*log(2)); expect_equal(unname(g$summary["inflection"]),4-2*log(2))
  expect_error(nlrFlow:::.nl_check_model_parameters("richards",c(Asym=10,xmid=4,scal=2,nu=0)),"Inadmissible")
})

test_that("Michaelis Menten is concave and has no interior inflection", {
  p <- c(Vmax=10,Km=3); x <- seq(0,10,length.out=501)
  g <- nlrFlow:::.nl_grid_geometry(model_eval_01f2("michaelis_menten",x,p),x,"michaelis_menten",p)
  expect_length(g$inflections,0); expect_true(is.na(g$summary["inflection"]))
  expect_equal(unname(g$summary["t50"]),30/16,tolerance=1e-4)
  expect_length(nlrFlow:::.nl_grid_geometry(x,x)$inflections,0)
})

test_that("Gaussian peak returns both inflections and avoids a spurious unique t50", {
  p <- c(baseline=2,amplitude=8,mu=0,sigma=2); x <- seq(-8,8,length.out=321)
  g <- nlrFlow:::.nl_grid_geometry(model_eval_01f2("gaussian_peak",x,p),x,"gaussian_peak",p)
  expect_equal(g$inflections,c(-2,2)); expect_true(is.na(g$summary["inflection"]))
  expect_length(g$half_crossings,2); expect_true(is.na(g$summary["t50"]))
  expect_equal(unname(g$summary[c("peak_x","peak_y")]),c(0,10))
})

test_that("quadratic plateau is a maximum and has no smooth inflection", {
  p <- c(b0=1,b1=4,b2=-1); x <- seq(0,5,length.out=101)
  g <- nlrFlow:::.nl_grid_geometry(model_eval_01f2("quadratic_plateau",x,p),x,"quadratic_plateau",p)
  expect_equal(unname(g$summary[c("peak_x","peak_y")]),c(2,5)); expect_length(g$inflections,0)
  expect_error(nlrFlow:::.nl_check_model_parameters("quadratic_plateau",c(b0=1,b1=4,b2=1)),"Inadmissible")
})

test_that("substrate inhibition scale differs from attained peak", {
  p <- c(Vmax=10,Km=2,Ki=8); x <- seq(0,12,length.out=121)
  g <- nlrFlow:::.nl_grid_geometry(model_eval_01f2("substrate_inhibition",x,p),x,"substrate_inhibition",p)
  expect_equal(unname(g$summary[c("peak_x","peak_y")]),c(4,5))
})

test_that("Brain Cousens ED50 solves the descending nominal midpoint", {
  p <- c(bottom=2,top=12,EC50=3,slope=2,f=.5); x <- seq(0,15,length.out=301)
  g <- nlrFlow:::.nl_grid_geometry(model_eval_01f2("brain_cousens",x,p),x,"brain_cousens",p)
  expect_equal(model_eval_01f2("brain_cousens",c(0,3),p),c(12,7.75))
  expect_equal(unname(g$summary["ED50"]),(0.9+sqrt(.9^2+36))/2,tolerance=1e-8)
  expect_equal(model_eval_01f2("brain_cousens",unname(g$summary["ED50"]),p),7,tolerance=1e-8)
})

test_that("registered fit, prediction and refit carry domain checks", {
  x <- seq(.5,15,length.out=40); d <- data.frame(x=x,y=10*x/(3+x)+.01*sin(x))
  f <- nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=2))
  expect_identical(f$metadata$model_admissibility,"checked_point_estimate")
  expect_error(predict(f,newdata=data.frame(x=-1)),"Negative predictor")
  expect_error(nlrFlow:::.nl_refit(f,transform(d,x=-x),rows=seq_len(nrow(d))),"Negative predictor")
  expect_error(nl_fit(data=d,model="michaelis_menten",response="y",predictor="x",engine="nls",start=list(Vmax=9,Km=-2)),"Inadmissible")
  expect_true(is.na(nl_derive(f)$summary$estimate[nl_derive(f)$summary$quantity=="inflection"]))
})

test_that("simulation validates group-specific parameter shifts", {
  d <- nl_simulate("freundlich",c(0,4),c(Kf=2,n=2),sigma=0)
  expect_equal(d$truth,c(0,4))
  expect_error(nl_simulate("freundlich",c(0,4),c(Kf=2,n=2),group=c("A","B"),group_effects=list(B=c(n=-3))),"Inadmissible")
})
