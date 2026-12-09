# Prepared regression scenarios; not executed in the authoring environment.
test_that("DIC separates observations, experimental and resampling units", {
  d <- data.frame(id=1:6,trt=rep(c("A","B"),each=3),x=1:6,y=2:7)
  sp <- list(type="DIC",experimental_unit="id",observational_unit="id",resampling_unit="id",treatment="trt",independence="declared_resampling_units")
  a <- nl_audit(d,"y","x",design=sp)
  expect_equal(unname(a$design$counts),rep(6,4))
  expect_identical(a$design$inference,"not validated; declaration only")
  expect_identical(nl_audit(d,"y","x",group="trt")$design$status,"undeclared")
})
test_that("DBC uses composite units and detects incomplete blocks", {
  d <- expand.grid(block=1:3,trt=c("A","B")); d$x <- seq_len(nrow(d)); d$y <- d$x+1
  sp <- list(type="DBC",experimental_unit=c("block","trt"),observational_unit=c("block","trt"),resampling_unit="block",block="block",treatment="trt")
  a <- nl_audit(d,"y","x",design=sp)
  expect_equal(unname(a$design$counts),c(6,6,6,3))
  expect_true(any(grepl("not one unit",nl_audit(d[-1,],"y","x",design=sp)$design$flags)))
})
test_that("DQL audits Latin square balance without certifying randomization", {
  d <- expand.grid(row=1:3,col=1:3); d$trt <- (d$row+d$col)%%3; d$x <- 1:9; d$y <- d$x
  sp <- list(type="DQL",experimental_unit=c("row","col"),observational_unit=c("row","col"),resampling_unit=c("row","col"),row="row",column="col",treatment="trt")
  expect_false(any(grepl("Latin square",nl_audit(d,"y","x",design=sp)$design$flags)))
  d$trt[1] <- d$trt[2]
  expect_true(any(grepl("Latin square",nl_audit(d,"y","x",design=sp)$design$flags)))
})
test_that("factorial designs explicitly describe missing combinations and crossed roles", {
  d <- expand.grid(A=1:2,B=1:3,rep=1:2); d$id <- seq_len(nrow(d)); d$x <- d$id; d$y <- d$x
  sp <- list(type="factorial",experimental_unit="id",observational_unit="id",resampling_unit="id",treatment=c("A","B"),fixed=c("A","B"),crossed=list(list("A","B")))
  a <- nl_audit(d,"y","x",design=sp)
  expect_equal(a$design$crossed[[1]]$observed_pairs,6)
  expect_true(any(grepl("missing treatment",nl_audit(d[!(d$A==1 & d$B==1),],"y","x",design=sp)$design$flags)))
})
test_that("split plots require treatment-specific assignment strata", {
  d <- expand.grid(w=1:4,s=1:2); d$A <- rep(c("L","H"),length.out=nrow(d)); d$B <- d$s; d$x <- 1:8; d$y <- d$x
  sp <- list(type="split_plot",experimental_unit=c("w","s"),observational_unit=c("w","s"),resampling_unit="w",whole_plot="w",subplot=c("w","s"),treatment=c("A","B"))
  expect_error(nl_audit(d,"y","x",design=sp),"assignment strata")
  sp$assignment <- list(A="w",B=c("w","s"))
  expect_equal(nl_audit(d,"y","x",design=sp)$design$counts[["resampling"]],4)
  d$A[5] <- "H"; expect_error(nl_audit(d,"y","x",design=sp),"constant treatment")
})
test_that("repeated measures and multisite keys do not imply independence", {
  d <- expand.grid(site=c("X","Y"),plant=1:3,time=1:4); d$y <- d$time+1
  sp <- list(type="repeated",experimental_unit=c("site","plant"),observational_unit=c("site","plant","time"),resampling_unit="site",time="time",site="site")
  a <- nl_audit(d,"y","time",design=sp)
  expect_equal(unname(a$design$counts),c(24,6,24,2)); expect_identical(a$design$independence,"unknown")
  sp$type <- "multisite"; expect_equal(nl_audit(d,"y","time",design=sp)$design$counts[["experimental"]],6)
  sp$experimental_unit <- "plant"; expect_error(nl_audit(d,"y","time",design=sp),"nesting")
})
test_that("malformed and ambiguous design declarations fail closed", {
  d <- data.frame(id=1:6,trt=rep(1:2,3),x=1:6,y=1:6)
  sp <- list(type="DIC",experimental_unit="id",observational_unit="id",resampling_unit="id",treatment="trt")
  bad <- sp; bad$typo <- TRUE; expect_error(nl_audit(d,"y","x",design=bad),"supported fields")
  bad <- sp; bad$observational_unit <- "trt"; expect_error(nl_audit(d,"y","x",design=bad),"identifiers|uniquely")
  d$id[2] <- NA; expect_error(nl_audit(d,"y","x",design=sp),"identifiers")
})
test_that("composite keys are insensitive to label delimiter collisions", {
  d <- data.frame(a=c("a:b","a"),b=c("c","b:c"),x=1:2,y=3:4)
  sp <- list(type="custom",experimental_unit=c("a","b"),observational_unit=c("a","b"),resampling_unit=c("a","b"))
  expect_equal(nl_audit(d,"y","x",design=sp)$design$counts[["experimental"]],2)
})
test_that("fit captures design, guards inference and detects tampering", {
  d <- data.frame(id=1:20,trt=rep(c("A","B"),10),x=seq(0.2,4,length.out=20)); d$y <- 4*(1-exp(-.7*d$x))+.01*sin(d$id)
  sp <- list(type="DIC",experimental_unit="id",observational_unit="id",resampling_unit="id",treatment="trt",independence="declared_resampling_units")
  fit <- nl_fit(y~a*(1-exp(-k*x)),d,start=list(a=3,k=.5),engine="nls",design=sp)
  expect_s3_class(fit$design,"nlr_design_contract"); expect_length(predict(fit),20)
  expect_error(nl_boot(fit,R=5),"Declared design"); expect_error(nl_confint(fit),"Declared design"); expect_error(summary(fit),"Declared design")
  copy <- fit; copy$design$independence <- "unknown"; expect_error(predict(copy),"Design contract changed")
  legacy <- nl_fit(y~a*(1-exp(-k*x)),d,start=list(a=3,k=.5),engine="nls")
  expect_null(legacy$design); expect_equal(coef(fit),coef(legacy))
})
