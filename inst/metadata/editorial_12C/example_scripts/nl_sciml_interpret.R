# Synthetic UDE derivative decomposition, including cancellation.
p <- data.frame(time=c(0,1,4),y_observed=1:3,y_predicted=1:3)
d <- data.frame(time=p$time,state="y",observed=1:3,fitted=1:3,
  known=c(2,2,2),neural=c(-1,-1,-1),total=c(1,1,1))
nl_sciml_interpret(structure(list(states="y",predictions=p,
  decomposition=d),class="nlr_ude"))
# Synthetic Neural ODE, prediction fit only.
nl_sciml_interpret(structure(list(states="y",predictions=p),
  class="nlr_neural_ode"))
# Synthetic Richards PINN: separate each depth.
q <- data.frame(time=rep(0:2,2),depth=rep(c(10,30),each=3),
  observed=.25,predicted=c(.24,.25,.26,.21,.22,.23))
nl_sciml_interpret(structure(list(response="theta",predictions=q),
  class="nlr_pinn"))
