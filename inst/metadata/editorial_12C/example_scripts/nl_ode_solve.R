# Example 1: crop biomass with density-dependent logistic growth.
f <- function(t,state,parms) list(c(parms["r"]*state[1]*(1-state[1]/parms["K"])))
nl_ode_solve(c(B=1),0:30,f,c(r=.08,K=20))
# Example 2: soil nutrient mineralization pool.
g <- function(t,state,parms) list(c(-parms["k"]*state[1]))
nl_ode_solve(c(N=100),0:60,g,c(k=.03),audit=list(refine=TRUE,nonnegative="N"))
# Example 3: physiological recovery after stress.
h <- function(t,state,parms) list(c(parms["k"]*(parms["Amax"]-state[1])))
nl_ode_solve(c(A=5),0:24,h,c(k=.2,Amax=30))
