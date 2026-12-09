.fixture_03e <- function() {
  d <- data.frame(x=seq(.2,5,length.out=24),id=1:24)
  d$y <- 4*(1-exp(-.7*d$x))+.01*cos(d$id)
  d$w <- seq(1,2,length.out=nrow(d)); d
}
.fit_03e <- function(d=.fixture_03e(),...) nl_fit(y~a*(1-exp(-k*x)),d,
  start=list(a=3,k=.5),engine="nls",...)
# Synthetic legacy schema fixture; not an object actually generated with 03D.
.legacy_03e <- function(f,version="0.3.2.9004") {
  f$provenance$object_schema <- NULL
  f$provenance$backend_sha256 <- NULL
  f$provenance$package_version <- version
  f
}
test_that("current objects carry the integrated contract and validate idempotently", {
  f <- .fit_03e()
  expect_identical(f$provenance$object_schema,1L)
  expect_identical(nl_migrate_fit(f),f)
  expect_identical(f$backend_record$scientific_validation,"not_established")
})
test_that("03C and 03D schema fixtures migrate without refit or altered identity", {
  for (version in c("0.3.2.9003","0.3.2.9004")) {
    f <- .fit_03e(); old <- .legacy_03e(f,version)
    z <- nl_migrate_fit(old)
    expect_null(old$provenance$object_schema)
    expect_identical(z$fit,old$fit)
    expect_identical(z$provenance$fit_id,old$provenance$fit_id)
    expect_identical(z$provenance$created_utc,old$provenance$created_utc)
    expect_identical(z$provenance$package_version,version)
    expect_identical(z$provenance$migration$from_package,version)
    expect_identical(z$provenance$sample,old$provenance$sample)
    expect_equal(predict(z),predict(f))
  }
})
test_that("missing and unknown legacy schemas cannot be promoted", {
  f <- .fit_03e(); f$provenance <- NULL
  expect_error(nl_migrate_fit(f),"refit")
  expect_error(coef(f),"explicit migration")
  expect_error(nl_migrate_fit(.legacy_03e(.fit_03e(),"0.3.1")),"refit")
  f <- .fit_03e(); f$provenance$object_schema <- 999L
  expect_error(nl_migrate_fit(f),"refit")
})
test_that("legacy changes to data, lineage or formula prevent migration", {
  f <- .legacy_03e(.fit_03e()); z <- f; z$data$y[1] <- 99
  expect_error(nl_migrate_fit(z),"provenance or input data changed")
  z <- f; z$provenance$lineage$root_row_id[1] <- "changed"
  expect_error(nl_migrate_fit(z),"Sample lineage changed")
  z <- f; z$formula <- y~a*x/(k+x)
  expect_error(nl_migrate_fit(z),"formula bindings changed")
})
test_that("migrating a declared design preserves the inference gate", {
  d <- .fixture_03e(); f <- .fit_03e(d,design=list(type="custom",
    experimental_unit="id",observational_unit="id",resampling_unit="id"))
  z <- nl_migrate_fit(.legacy_03e(f))
  expect_identical(z$design,f$design)
  expect_equal(predict(z),predict(f))
  expect_error(summary(z),"Declared design")
  expect_error(nl_boot(z,R=5),"Declared design")
})
test_that("migration rejects backend and runtime conflicts", {
  f <- .legacy_03e(.fit_03e()); z <- f; z$provenance$R_version <- "different R"
  expect_error(nl_migrate_fit(z),"R version differs")
  z <- f; z$backend_record$identity$version <- "0"; z$provenance$backend_version <- "0"
  expect_error(nl_migrate_fit(z),"Backend version differs")
  z <- f; z$backend_record$convergence <- "nonconverged"
  expect_error(nl_migrate_fit(z),"Backend record")
})
test_that("current backend record mutation is detected", {
  f <- .fit_03e(); f$backend_record$details$extra <- "changed"
  expect_error(predict(f),"Backend record changed")
  expect_error(coef(f),"Backend record changed")
})
test_that("weighted native sample and fit identity survive RDS roundtrip", {
  d <- .fixture_03e(); f <- .fit_03e(d,weights=d$w)
  path <- tempfile(fileext=".rds"); on.exit(unlink(path))
  saveRDS(f,path); z <- nl_migrate_fit(readRDS(path))
  expect_identical(z$provenance$fit_id,f$provenance$fit_id)
  expect_equal(z$provenance$sample$rows$weight,d$w)
  expect_equal(coef(z),coef(f)); expect_equal(predict(z),predict(f))
})
test_that("omission mapping survives schema migration without enabling resampling", {
  d <- .fixture_03e(); d$y[4] <- NA_real_
  f <- .fit_03e(d,na.action=stats::na.omit)
  z <- nl_migrate_fit(.legacy_03e(f))
  expect_identical(z$provenance$sample$status,"mapped_omission_nls")
  expect_equal(model.frame(z),d[-4,,drop=FALSE])
  expect_error(nlrFlow:::.nl_refit(z,d),"alignment of estimation rows")
})
test_that("refit retains parent lineage and current backend evidence", {
  d <- .fixture_03e(); f <- nl_migrate_fit(.legacy_03e(.fit_03e(d)))
  rows <- c(1:23,23L); z <- nlrFlow:::.nl_refit(f,d[rows,,drop=FALSE],rows=rows)
  expect_identical(z$provenance$parent_fit_id,f$provenance$fit_id)
  expect_identical(z$provenance$lineage$root_row_id,f$provenance$lineage$root_row_id[rows])
  expect_false(anyDuplicated(z$provenance$lineage$instance_id)>0L)
  expect_identical(z$provenance$object_schema,1L)
  expect_identical(nl_migrate_fit(z),z)
})
