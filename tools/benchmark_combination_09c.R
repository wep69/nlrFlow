# Run from extracted source after installing the snapshot.
library(nlrFlow)
path <- "inst/metadata/validation_09C"
r <- read.csv(file.path(path,"09C_refits.csv")); w <- read.csv(file.path(path,"09C_weights.csv")); s <- read.csv(file.path(path,"09C_stacking.csv"))
d <- data.frame(x=1:30); d$y <- 10*d$x/(4+d$x)+.1*sin(d$x)
f <- list(a=nl_fit(y~a*x/(b+x),d,start=list(a=9,b=3),engine="nls"),b=nl_fit(y~a*x/(b+x)+c0,d,start=list(a=9,b=3,c0=.1),engine="nls"))
a <- nl_model_average(f,method="AICc"); b <- nl_model_average(f,method="stacking",k=3,target="future",time="x",initial=12,prespecified=TRUE)
t <- a$comparison[order(a$comparison$candidate_index),]
stopifnot(isTRUE(all.equal(as.matrix(t[,c("AIC","AICc","BIC")]),as.matrix(r[,c("AIC","AICc","BIC")]),tolerance=1e-6,check.attributes=FALSE)))
stopifnot(isTRUE(all.equal(unname(a$weights),as.numeric(unlist(w[1,c("w1","w2")])),tolerance=1e-6)))
stopifnot(isTRUE(all.equal(unname(b$weights),as.numeric(unlist(w[2,c("w1","w2")])),tolerance=1e-5)))
stopifnot(isTRUE(all.equal(unname(b$stacking_training_metrics["RMSE"]),s$rmse[s$scenario=="nonlinear_future"],tolerance=1e-5)))
print(t);print(a$weights);print(b$weights);print(b$optimization);sessionInfo()
