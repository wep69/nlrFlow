# Synthetic diagnostic fixtures, not evidence from fitted scientific models.
x<-data.frame(time=seq(0,30,by=3),fruit_mass_g=seq(5,190,length.out=11));fake<-structure(list(predictions=data.frame(time=x$time,fruit_mass_g_predicted=x$fruit_mass_g),time="time",states="fruit_mass_g"),class="nlr_neural_ode");nl_dynamic_design(fake,0:30,3)
x<-data.frame(time=0:20,y_predicted=(0:20)^2);fake<-structure(list(predictions=x,time="time",states="y"),class="nlr_ude");nl_dynamic_design(fake,0:20,4,criterion="curvature")
a<-structure(list(predictions=data.frame(time=0:20,y_predicted=0:20),time="time",states="y"),class="nlr_neural_ode");b<-structure(list(predictions=data.frame(time=0:20,y_predicted=(0:20)^1.15),time="time",states="y"),class="nlr_neural_ode");nl_dynamic_design(list(a,b),0:20,3,criterion="discrimination")
t<-c(1,2,4,8);nl_dynamic_design(NULL,t,2,criterion="information",sensitivities=cbind(1-exp(-.4*t),2*t*exp(-.4*t)),prior_precision=diag(.1,2))
