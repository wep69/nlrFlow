test_that("identifiability classification names status per parameter", {
  set.seed(1); x <- seq(0, 20, length.out = 30)
  d <- data.frame(x = x, y = 10 * x / (2 + x) + rnorm(30, sd = .1))
  f <- nl_fit(data = d, model = "michaelis_menten", response = "y",
              predictor = "x", start = list(Vmax = 10, Km = 2), engine = "nls")
  z <- nl_identify(f)
  expect_true(all(c("classification", "profile_openness") %in% names(z)))
  expect_equal(z$classification$parameter, c("Vmax", "Km"))
  expect_true(all(z$classification$status %in%
    c("locally_identified", "weakly_identified", "not_locally_identified")))
  expect_true(all(nzchar(z$classification$interpretation)))
})
test_that("profile openness flags a grid that is too narrow", {
  set.seed(2); x <- seq(0, 20, length.out = 30)
  d <- data.frame(x = x, y = 10 * x / (2 + x) + rnorm(30, sd = .1))
  f <- nl_fit(data = d, model = "michaelis_menten", response = "y",
              predictor = "x", start = list(Vmax = 10, Km = 2), engine = "nls")
  km <- coef(f)[["Km"]]
  z <- nl_identify(f, profile_grid = list(Km = km + c(-.01, 0, .01)))
  expect_true(z$profile_openness$profile_open_lower ||
              z$profile_openness$profile_open_upper)
  expect_equal(z$profile_openness$profile_status, "open_on_grid_extend_grid")
  expect_true(z$classification$profile_open[z$classification$parameter == "Km"])
})
test_that("derived summary names estimand, scale and support", {
  set.seed(3); x <- seq(0, 20, length.out = 40)
  d <- data.frame(x = x, y = 10 * x / (2 + x) + rnorm(40, sd = .05))
  f <- nl_fit(data = d, model = "michaelis_menten", response = "y",
              predictor = "x", start = list(Vmax = 10, Km = 2), engine = "nls")
  s <- nl_derive(f, quantities = c("t50", "AUC"))$summary
  expect_true(all(c("estimand", "scale", "support_status", "interpretation") %in% names(s)))
  expect_match(s$estimand[s$quantity == "t50"], "not half an asymptote", fixed = TRUE)
  expect_true(all(s$support_status %in% c("within_support", "undefined",
    "outside_support_extrapolation", "grid_extrapolated_beyond_estimation_support")))
})
test_that("parameter interpretation is bilingual and flags extrapolation", {
  en <- nl_interpret_parameters("mitscherlich", c(Asym = 8, delta = 5, k = .03),
                                "kg/ha", "Mg/ha", c(0, 10))
  pt <- nl_interpret_parameters("mitscherlich", c(Asym = 8, delta = 5, k = .03),
                                "kg/ha", "Mg/ha", c(0, 10), lang = "pt")
  expect_match(en$interpretation, "extrapolation", fixed = TRUE)
  expect_match(pt$interpretation, "extrapolacao", fixed = TRUE)
  expect_true(all(c("estimand", "scale") %in% names(en$canonical)))
  expect_true("extrapolation" %in% names(en$locations))
  expect_error(nl_interpret_parameters("mitscherlich",
    c(Asym = 8, delta = 5, k = .03), lang = "es"))
})
