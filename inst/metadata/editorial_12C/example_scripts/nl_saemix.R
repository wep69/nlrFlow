# Repeated growth, log-normal amplitude and rate.
d <- data.frame(id=rep(1:12,each=8),x=rep(1:8,12))
d$y <- exp(2+0.1*sin(d$id))*(1-exp(-0.4*d$x))+0.05*cos(seq_len(nrow(d)))
fun <- function(psi,id,xidep) psi[id,1]*(1-exp(-psi[id,2]*xidep[,1]))
ctl <- list(seed=42,save=FALSE,save.graphs=FALSE,displayProgress=FALSE)
a <- nl_saemix(fun,d,matrix(c(7,0.4),1),"id","x","y",c("A","k"),transform_par=c(1,1),control=ctl)
# Saturation: additive Gaussian amplitude, positive half-saturation.
s <- d; s$y <- (8+0.3*sin(s$id))*s$x/(3+s$x)+0.05*cos(seq_len(nrow(s)))
f <- function(psi,id,xidep) psi[id,1]*xidep[,1]/(psi[id,2]+xidep[,1])
b <- nl_saemix(f,s,matrix(c(8,3),1),"id","x","y",c("Vmax","Km"),transform_par=c(0,1),control=ctl)
# Exponential response with a specified diagonal random covariance.
e <- d; e$y <- exp(1+0.1*sin(e$id)+0.2*e$x)+0.05*cos(seq_len(nrow(e)))
f <- function(psi,id,xidep) exp(psi[id,1]+psi[id,2]*xidep[,1])
c <- nl_saemix(f,e,matrix(c(1,0.2),1),"id","x","y",c("a","b"),control=ctl,model_options=list(covariance.model=diag(2)))
