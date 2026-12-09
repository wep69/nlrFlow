# Run from source root after pkgload::load_all("."). Requires deSolve.
stopifnot(requireNamespace("deSolve",quietly=TRUE))
ref <- read.csv("inst/metadata/validation_10A/10A_exact.csv")
specs <- list(
 logistic=list(y=c(B=1),f=function(t,y,p) list(.3*y*(1-y/20))),
 mineralization=list(y=c(N=100),f=function(t,y,p) list(-.03*y)),
 two_pool=list(y=c(N=100,P=0),f=function(t,y,p) list(c(-.2*y[1],.2*y[1]))),
 stiff=list(y=c(F=1,S=2),f=function(t,y,p) list(c(-1000*y[1],-.1*y[2]))),
 forcing=list(y=c(A=2),f=function(t,y,p) list(-.5*y+sin(t))),
 backward=list(y=c(N=2),f=function(t,y,p) list(-.03*y)))
rows <- list()
for (nm in names(specs)) {
 s <- specs[[nm]]; r <- ref[ref$scenario==nm,]; tt <- unique(r$time)
 truth <- matrix(r$exact,ncol=length(s$y),byrow=TRUE)
 decreasing <- length(tt) > 1L && all(diff(tt) < 0)
 for (solver in c("lsoda","radau")) {
  # 16M-04: deSolve's radau integrates forward only.  With a decreasing grid it
  # returns a trajectory that does not correspond to the requested times, and
  # nl_ode_solve correctly refuses it.  The refusal is asserted here instead of
  # being counted as a solver failure; the analytic backward solution is still
  # verified with the solvers that honour the grid.
  if (solver=="radau" && decreasing) {
   a <- NULL
   err <- tryCatch({nl_ode_solve(s$y,tt,s$f,NULL,method=solver,rtol=1e-8,atol=1e-8,audit=a);
                    NA_character_}, error=function(e) conditionMessage(e))
   ok <- !is.na(err) && grepl("Incomplete or invalid ODE trajectory",err,fixed=TRUE)
   rows[[length(rows)+1L]] <- data.frame(scenario=nm,solver=solver,max_error=NA_real_,
     passed=ok,policy="refusal_asserted",detail=if(is.na(err)) "no refusal" else err)
   next
  }
  a <- if (solver=="lsoda") list(refine=TRUE,nonnegative=if(nm=="forcing") character() else names(s$y)) else NULL
  if (!is.null(a) && nm=="two_pool") a$invariants <- matrix(c(1,1),1,dimnames=list("total",names(s$y)))
  z <- nl_ode_solve(s$y,tt,s$f,NULL,method=solver,rtol=1e-8,atol=1e-8,audit=a)
  d <- abs(z$solution[,names(s$y),drop=FALSE]-truth)
  ok <- all(d<=1e-6+1e-6*abs(truth)) && (is.null(a) || identical(z$audit$status,"pass"))
  rows[[length(rows)+1L]] <- data.frame(scenario=nm,solver=solver,max_error=max(d),passed=ok,
    policy="verified",detail="")
 }
}
out <- do.call(rbind,rows); print(out); print(sessionInfo()); stopifnot(all(out$passed))
