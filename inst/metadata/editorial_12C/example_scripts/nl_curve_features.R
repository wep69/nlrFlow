nl_curve_features("logistic", c(Asym=20,xmid=12,scal=3),
  seq(0,30,length.out=101), threshold=10, x_unit="day", y_unit="g")
nl_curve_features("quadratic_plateau", c(b0=2,b1=.1,b2=-.001),
  seq(0,100,length.out=101), threshold=4, x_unit="kg/ha", y_unit="Mg/ha")
nl_curve_features("rectangular_hyperbola", c(Amax=20,alpha=.05,Rd=2),
  seq(0,800,length.out=101), threshold=0, x_unit="light", y_unit="CO2 flux")
