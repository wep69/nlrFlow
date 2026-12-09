nl_simulate("gompertz",1:25,c(Asym=18,k=.44,xmid=3.7),sigma=.5,seed=1)
nl_simulate("mitscherlich",c(0,30,60,90,120,180),c(Asym=8,delta=5,k=.025),sigma=.25,hetero_power=.5,seed=2)
nl_simulate("rectangular_hyperbola",c(0,100,300,600,1000,1600),c(Amax=30,alpha=.07,Rd=1.2),sigma=.6,distribution="student",seed=3)
# Group-specific parameter shifts are explicit and auditable.
nl_simulate("gompertz",rep(1:10,2),c(Asym=18,k=.4,xmid=4),group=rep(c("Control","Stress"),each=10),group_effects=list(Stress=c(Asym=-3,k=-.05)),seed=4)
