# Phase G: optional engines (gslnls/nlsr/drcte), Yin beta and unified
# Richards/Gompertz registry models, declared nl_start extensions (GDD and
# per-plot batches). No new exports; optional packages are Suggests only.

test_that("optional engines are declared without changing the default set", {
  engines <- nl_list_engines()
  expect_identical(engines$builtin,
                   c("nls", "nlsLM", "multistart", "gnls", "robust", "quantile"))
  expect_identical(engines$optional, c("gslnls", "nlsr", "drcte"))
  expect_identical(formals(nl_fit)$engine,
                   quote(c("nlsLM", "nls", "multistart", "gnls", "robust",
                           "quantile")))
  caps <- nl_capabilities()
  expect_true(all(c("gslnls_engine", "nlsr_engine", "germination_tte",
                    "germination_tte_models") %in% caps$capability))
  expect_identical(caps$package[caps$capability == "gslnls_engine"], "gslnls")
  expect_identical(caps$package[caps$capability == "germination_tte_models"],
                   "drcSeedGerm")
})

test_that("registry holds 27 models including Yin beta and unified forms", {
  models <- nl_models()
  expect_equal(nrow(models), 27L)
  expect_true(all(c("beta_yin", "unified_richards", "unified_gompertz") %in%
                    models$model))
  for (m in c("beta_yin", "unified_richards", "unified_gompertz")) {
    info <- nl_model_info(m)
    expect_true(!is.null(info$model_contract$alternative))
    expect_true(nzchar(info$model_contract$recommended_parameters))
  }
})

test_that("Yin beta anchor: zero before t_b, plateau after t_e", {
  rhs <- nlrFlow:::.nl_rhs_eval(
    nlrFlow:::.nl_model_formula("beta_yin", "w", "day"),
    data.frame(day = c(0, 20, 40, 70, 90)),
    c(w_max = 20, lt_e = log(70), ldtm = log(30), ldtb = log(50)))
  expect_equal(rhs[c(1, 2)], c(0, 0))
  expect_equal(rhs[3], 20 * (1 + 30 / 30) * (20 / 50)^(50 / 30),
               tolerance = 1e-10)
  expect_equal(rhs[c(4, 5)], c(20, 20))
  loc <- nl_interpret_parameters(
    "beta_yin", c(w_max = 20, lt_e = log(70), ldtm = log(30),
                  ldtb = log(50)), "day", "g", c(0, 90))$locations
  expect_equal(loc$predictor[loc$characteristic == "growth_start"], 20)
  expect_equal(loc$predictor[loc$characteristic == "max_growth"], 40)
  expect_equal(loc$predictor[loc$characteristic == "growth_end"], 70)
})

test_that("unified Richards d = 2 is the logistic; Gompertz is its limit form", {
  x <- c(0, 1, 3, 7, 20)
  rhs <- nlrFlow:::.nl_rhs_eval(
    nlrFlow:::.nl_model_formula("unified_richards", "w", "day"),
    data.frame(day = x), c(Asym = 10, W0 = 1, kU = 0.1, d = 2))
  expect_equal(rhs, 10 / (1 + 9 * exp(-0.4 * x)), tolerance = 1e-10)
  expect_equal(rhs[1], 1)
  g <- nlrFlow:::.nl_rhs_eval(
    nlrFlow:::.nl_model_formula("unified_gompertz", "w", "day"),
    data.frame(day = x), c(Asym = 10, W0 = 1, kU = 0.1))
  expect_equal(g, 10 * (0.1)^exp(-exp(1) * 0.1 * x), tolerance = 1e-10)
  expect_equal(g[1], 1)
  loc <- nl_interpret_parameters(
    "unified_richards", c(Asym = 10, W0 = 1, kU = 0.1, d = 2),
    "day", "g", c(0, 20))$locations
  expect_equal(loc$predictor[loc$characteristic == "inflection"],
               log(9) / 0.4, tolerance = 1e-6)
  loc_g <- nl_interpret_parameters(
    "unified_gompertz", c(Asym = 10, W0 = 1, kU = 0.1),
    "day", "g", c(0, 20))$locations
  expect_equal(loc_g$predictor[loc_g$characteristic == "inflection"],
               log(log(10)) / (exp(1) * 0.1), tolerance = 1e-6)
})

test_that("new models reject inadmissible parameters", {
  d <- data.frame(day = seq(0, 40, by = 4), w = seq(1, 9, length.out = 11))
  expect_error(nl_fit(data = d, model = "beta_yin", response = "w",
                      predictor = "day", engine = "nls",
                      start = list(w_max = 10, lt_e = log(70),
                                   ldtm = log(50), ldtb = log(30))),
               "admissib|ldtb|t_b", ignore.case = TRUE)
  expect_error(nl_fit(data = d, model = "unified_richards", response = "w",
                      predictor = "day", engine = "nls",
                      start = list(Asym = 10, W0 = 12, kU = 0.1, d = 2)),
               "admissib|W0", ignore.case = TRUE)
  expect_error(nl_fit(data = d, model = "unified_richards", response = "w",
                      predictor = "day", engine = "nls",
                      start = list(Asym = 10, W0 = 1, kU = 0.1, d = 1)),
               "admissib|d", ignore.case = TRUE)
})

test_that("heuristic starts recover the new models on synthetic data", {
  d1 <- data.frame(day = seq(0, 90, by = 5))
  d1$w <- 20 * (1 + (70 - pmin(d1$day, 70)) / 30) *
    pmin(pmax((d1$day - 20) / 50, 0), 1)^(50 / 30) + 0.01 * sin(d1$day)
  s1 <- nl_start(d1, "w", "day", "beta_yin")
  expect_true(s1$ldtb > s1$ldtm)
  f1 <- nl_fit(data = d1, model = "beta_yin", response = "w",
               predictor = "day", engine = "nls")
  expect_equal(unname(coef(f1)["w_max"]), 20, tolerance = 0.05)
  expect_equal(exp(unname(coef(f1)["lt_e"])), 70, tolerance = 1)

  d2 <- data.frame(day = seq(0, 40, by = 2))
  d2$w <- 10 * (1 + ((1 / 10)^(1 - 2) - 1) *
                  exp(-0.1 * d2$day / 2^(2 / (1 - 2))))^(1 / (1 - 2)) +
    0.01 * sin(d2$day)
  f2 <- nl_fit(data = d2, model = "unified_richards", response = "w",
               predictor = "day", engine = "nls")
  expect_equal(unname(coef(f2)["Asym"]), 10, tolerance = 0.05)
  expect_equal(unname(coef(f2)["kU"]), 0.1, tolerance = 0.01)
  expect_equal(unname(coef(f2)["d"]), 2, tolerance = 0.05)

  d3 <- data.frame(day = seq(0, 40, by = 2))
  d3$w <- 10 * (0.1)^exp(-exp(1) * 0.1 * d3$day) + 0.01 * sin(d3$day)
  f3 <- nl_fit(data = d3, model = "unified_gompertz", response = "w",
               predictor = "day", engine = "nls")
  expect_equal(unname(coef(f3)["Asym"]), 10, tolerance = 0.05)
  expect_equal(unname(coef(f3)["kU"]), 0.1, tolerance = 0.01)
})

test_that("GDD extension accumulates declared degree-days without imputation", {
  dg <- data.frame(day = 1:40, tmean = rep(24, 40))
  dg$w <- 12 / (1 + exp(-(14 * (dg$day - 1) - 300) / 60))
  z <- nl_start(dg, "w", "day", "logistic",
                control = list(extension = "gdd", temperature = "tmean",
                               base = 10),
                diagnostics = TRUE)
  expect_equal(z$gdd[c(1, 40)], c(14, 560))
  expect_equal(z$daily_gdd, rep(14, 40))
  expect_equal(z$predictor_scale, "accumulated growing degree days")
  # cap binds above the ceiling
  z2 <- nl_start(dg, "w", "day", "logistic",
                 control = list(extension = "gdd", temperature = "tmean",
                                base = 10, cap = 20),
                 diagnostics = TRUE)
  expect_equal(z2$gdd[40], 400)
  # undeclared extension fields are refused
  expect_error(nl_start(dg, "w", "day", "logistic",
                        control = list(temperature = "tmean", base = 10)),
               "extension")
  # duplicated day inside a group and missing temperature are refused
  dg_dup <- rbind(dg, dg[1, ])
  expect_error(nl_start(dg_dup, "w", "day", "logistic",
                        control = list(extension = "gdd",
                                       temperature = "tmean", base = 10)),
               "duplicat")
  dg_na <- dg; dg_na$tmean[3] <- NA
  expect_error(nl_start(dg_na, "w", "day", "logistic",
                        control = list(extension = "gdd",
                                       temperature = "tmean", base = 10)),
               "imput|complete|finite", ignore.case = TRUE)
})

test_that("by_group extension returns one start per plot, failures named", {
  db <- data.frame(plot = rep(c("P1", "P2"), each = 15),
                   day = rep(seq(0, 70, by = 5), 2))
  db$w <- ifelse(db$plot == "P1", 10, 16) / (1 + exp(-(db$day - 30) / 8))
  starts <- nl_start(db, "w", "day", "logistic",
                     control = list(extension = "by_group", group = "plot"))
  expect_named(starts, c("P1", "P2"))
  expect_equal(starts$P1$Asym, 10, tolerance = 0.5)
  expect_equal(starts$P2$Asym, 16, tolerance = 0.5)
  diag <- nl_start(db, "w", "day", "logistic",
                   control = list(extension = "by_group", group = "plot"),
                   diagnostics = TRUE)
  expect_equal(diag$extension, "by_group")
  expect_named(diag$starts, c("P1", "P2"))
  expect_error(nl_start(db, "w", "day", "logistic",
                        control = list(extension = "by_group")),
               "group")
})

test_that("absent optional engines error clearly, never silently fall back", {
  d <- data.frame(x = 1:10, y = 2 + exp(-0.2 * (1:10)))
  for (eng in c("gslnls", "nlsr", "drcte")) {
    if (!requireNamespace(eng, quietly = TRUE)) {
      expect_error(
        nl_fit(y ~ a + b * exp(-k * x), d,
               start = list(a = 1, b = 1, k = 0.1), engine = eng),
        "no fallback engine was substituted")
    }
  }
  expect_error(nl_fit(y ~ a * x, d, start = list(a = 1), engine = "nope"),
               "Unknown engine")
})

test_that("gslnls engine fits, records identity and honours the contracts", {
  skip_if_not_installed("gslnls")
  d <- data.frame(x = 1:25)
  d$y <- 2 + 10 * exp(-0.2 * d$x) + 0.01 * sin(d$x)
  f <- nl_fit(y ~ plateau + amplitude * exp(-k * x), d,
              start = list(plateau = 1, amplitude = 9, k = 0.1),
              engine = "gslnls", algorithm = "dogleg")
  expect_equal(unname(coef(f)["plateau"]), 2, tolerance = 0.01)
  expect_equal(f$fit_status$state, "converged")
  expect_equal(f$backend_record$identity$package, "gslnls")
  expect_equal(f$backend_record$identity$entrypoint, "gsl_nls")
  expect_equal(f$provenance$sample$status, "full_input_nls")
  expect_true(all(is.finite(vcov(f))))
  expect_equal(nobs(f), 25L)
  # robust loss: fit works, Gaussian covariance adapter refuses explicitly
  fr <- nl_fit(y ~ plateau + amplitude * exp(-k * x), d,
               start = list(plateau = 1, amplitude = 9, k = 0.1),
               engine = "gslnls", algorithm = "dogleg", loss = "huber")
  expect_equal(unname(coef(fr)["plateau"]), 2, tolerance = 0.05)
  expect_error(vcov(fr), "Robust-loss gslnls")
  expect_error(nl_fit(y ~ plateau + amplitude * exp(-k * x), d,
                      start = list(plateau = 1, amplitude = 9, k = 0.1),
                      engine = "gslnls", algorithm = "bogus"),
               "algorithm")
  expect_error(nl_fit(y ~ plateau + amplitude * exp(-k * x), d,
                      start = list(plateau = 1, amplitude = 9, k = 0.1),
                      engine = "gslnls", loss = "bogus"),
               "loss")
})

test_that("nlsr engine, when present, never certifies convergence", {
  skip_if_not_installed("nlsr")
  d <- data.frame(x = 1:25)
  d$y <- 2 + 10 * exp(-0.2 * d$x) + 0.01 * sin(d$x)
  f <- nl_fit(y ~ plateau + amplitude * exp(-k * x), d,
              start = list(plateau = 1, amplitude = 9, k = 0.1),
              engine = "nlsr")
  expect_equal(unname(coef(f)["plateau"]), 2, tolerance = 0.05)
  expect_equal(f$fit_status$state, "unknown")
  expect_equal(f$backend_record$identity$entrypoint, "nlxb")
  expect_length(predict(f), 25L)
  expect_length(residuals(f), 25L)
  expect_error(logLik(f), "nlsr")
  expect_error(confint(f), "nlsr")
})

test_that("drcte engine fits interval counts and retains right-censoring", {
  skip_if_not_installed("drcte")
  d <- data.frame(timeBef = 0:9, timeAf = c(1:9, Inf),
                  nSeeds = c(0, 1, 3, 6, 8, 5, 3, 1, 0, 3))
  f <- nl_fit(nSeeds ~ timeBef + timeAf, d, engine = "drcte",
              fct = "loglogistic")
  expect_equal(f$fit_status$state, "converged")
  expect_equal(f$backend_record$identity$package, "drcte")
  expect_equal(f$backend_record$identity$entrypoint, "drmte")
  expect_equal(f$metadata$censoring$right_censored_seeds, 3)
  expect_equal(f$metadata$censoring$right_censored_rows, 1L)
  expect_equal(f$metadata$censoring$censoring,
               "interval_plus_right_censored_rows_retained")
  expect_equal(nobs(f), 10L)
  expect_equal(df.residual(f), 7L)
  pred <- predict(f)
  expect_true(is.data.frame(pred) && "Prediction" %in% names(pred))
  expect_true(all(pred$Prediction >= 0 & pred$Prediction <= 1))
  expect_error(deviance(f), "drcte")
  expect_error(residuals(f), "drcte")
  expect_error(logLik(f), "drcte")
  # validation: no silent row dropping, no weights, no subset, known fct only
  d_bad <- d; d_bad$timeAf[2] <- 1
  expect_error(nl_fit(nSeeds ~ timeBef + timeAf, d_bad, engine = "drcte",
                      fct = "loglogistic"), "upper|interval", ignore.case = TRUE)
  expect_error(nl_fit(nSeeds ~ timeBef + timeAf, d, engine = "drcte",
                      fct = "loglogistic", weights = rep(1, 10)), "Weights")
  expect_error(nl_fit(nSeeds ~ timeBef + timeAf, d, engine = "drcte",
                      fct = "bogus"), "fct")
  # drmte mutates options(na.action); the adapter must not leak that
  expect_identical(getOption("na.action"), "na.omit")
  okra <- nl_data("okra_growth_means")
  f_after <- nl_fit(data = okra, model = "richards",
                    response = "fruit_length",
                    predictor = "day_after_flowering", engine = "nls")
  expect_true(all(is.finite(coef(f_after))))
  expect_error(nl_fit(data = d, model = "logistic", response = "nSeeds",
                      predictor = "timeBef", engine = "drcte"), "drcte")
})

test_that("drcSeedGerm hydrothermal-time models run through drcte", {
  skip_if_not_installed("drcte")
  skip_if_not_installed("drcSeedGerm")
  e <- new.env(); utils::data("barley", package = "drcSeedGerm", envir = e)
  barley <- e$barley
  f <- nl_fit(nSeeds ~ timeBef + timeAf + Temp, barley, engine = "drcte",
              fct = "TTERF")
  expect_equal(f$fit_status$state, "converged")
  expect_equal(f$metadata$fct_source, "drcSeedGerm")
  expect_true(all(is.finite(coef(f))))
  expect_true(f$metadata$censoring$total_events > 0)
})
