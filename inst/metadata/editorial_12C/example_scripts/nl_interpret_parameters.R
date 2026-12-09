nl_interpret_parameters("richards", c(Asym=20,xmid=12,scal=3,nu=2),
  "day", "g", c(0,18))
nl_interpret_parameters("mitscherlich", c(Asym=8,delta=5,k=.03),
  "kg P2O5/ha", "Mg/ha", c(0,100))
nl_interpret_parameters("nonrectangular_hyperbola",
  c(Amax=20,alpha=.05,theta=.8,Rd=2), "umol photons/m2/s",
  "umol CO2/m2/s", c(0,800))
