nl_sensitivity(function(p)p["A"]*(1-exp(-p["k"]*(1:10))),matrix(c(10,30,.05,.5),2,2,byrow=TRUE,dimnames=list(c("A","k"),c("lower","upper"))),"local")
nl_sensitivity(function(p)p["qmax"]*p["K"]*(1:20)/(1+p["K"]*(1:20)),matrix(c(300,800,.02,.5),2,2,byrow=TRUE,dimnames=list(c("qmax","K"),c("lower","upper"))),"morris",n=30)
nl_sensitivity(function(p)p["Amax"]*p["alpha"]*(1:50)/(p["Amax"]+p["alpha"]*(1:50)),matrix(c(10,50,.01,.2),2,2,byrow=TRUE,dimnames=list(c("Amax","alpha"),c("lower","upper"))),"sobol",n=300)
