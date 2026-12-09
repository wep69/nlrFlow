# Run from the extracted snapshot after installing nlrFlow. No optional backend required.
library(nlrFlow)
path <- "inst/metadata/validation_09A"
ref <- read.csv(file.path(path,"09A_reference_metrics.csv"))
cases <- list(regular=list(t=1:30,k=3,initial=12,gap=0),
  ties_irregular=list(t=rev(rep(c(1,2,5,9,12,15,21,34,55),each=2)),k=2,initial=4,gap=1),
  unequal_blocks=list(t=1:21,k=4,initial=6,gap=2),
  unequal_replicates=list(t=rep(1:14,(1:14)%%3+1),k=3,initial=5,gap=1))
for(nm in names(cases)) {
  z <- cases[[nm]]; d <- data.frame(t=z$t); d$y <- 10*d$t/(4+d$t)+.1*sin(seq_len(nrow(d)))
  f <- nl_fit(y~a*t/(b+t),d,start=list(a=9,b=3),engine="nls",algorithm="port",lower=c(a=0,b=0))
  v <- nl_cv(f,k=z$k,target="future",time="t",initial=z$initial,gap=z$gap,prespecified=TRUE)
  print(v$folds); stopifnot(v$status=="complete")
  expected <- unlist(ref[ref$scenario==nm,names(v$metrics)],use.names=TRUE)
  stopifnot(isTRUE(all.equal(v$metrics,expected,tolerance=1e-5)))
  write.csv(v$oof,paste0("09A_",nm,"_oof.csv"),row.names=FALSE)
  saveRDS(v,paste0("09A_",nm,".rds"))
}
sessionInfo()
