# Run after installing this exact snapshot; independent Python reference replay.
library(nlrFlow)
x <- rep(1:8,12); id <- rep(1:12,each=8)
d <- data.frame(x=x,id=id,s=1+x/8,y=10*x/(4+x)+.1*sin(seq_along(x)))
f <- nl_fit(y~a*x/(b+x),d,start=list(a=9,b=3),engine="nls")
z <- nl_conformal_group(f,"id",alpha=.2,calibration_clusters=1:5,scale="s",prespecified=TRUE)
r <- read.csv("inst/metadata/validation_09B/09B_refit.csv")
stopifnot(isTRUE(all.equal(unname(coef(z$fit)),c(r$a,r$b),tolerance=1e-5)),
          isTRUE(all.equal(z$global_quantile,r$cutoff,tolerance=1e-5)))
print(z$calibration_summary); saveRDS(z,"09B_reference_replay.rds"); sessionInfo()
