# Synthetic diagnostic fixtures, not evidence from fitted scientific models.
f1<-structure(list(predictions=data.frame(time=0:2,y_observed=c(1,2,3),y_predicted=c(1.1,2.1,2.9)),time="time",states="y",training=data.frame(iteration=1:3,loss=c(1,.2,.05))),class="nlr_neural_ode");nl_sciml_diagnose(f1)
f2<-structure(list(predictions=data.frame(time=0:2,y_observed=c(1,2,3),y_predicted=c(1,2,3)),time="time",states="y",training=data.frame(iteration=1:2,loss=c(.2,.02)),decomposition=data.frame(known=c(1,1,1),neural=c(.1,.2,.1))),class="nlr_ude");nl_sciml_diagnose(f2)
f3<-structure(list(predictions=data.frame(time=0:2,y_observed=c(1,2,3),y_predicted=c(1,2.2,2.8)),time="time",states="y",diagnostics=data.frame(metric="physics_loss",value=.01)),class="nlr_pinn");nl_sciml_diagnose(f3)
