test_that("colour safeguards: no silent recycling, palettes, single colour", {
  skip_if_not_installed("ggplot2")
  set.seed(41)
  d <- data.frame(x = rep(c(0, 20, 40, 80, 160), each = 4))
  d$y <- 8 * (1 - exp(-0.02 * d$x)) + rnorm(nrow(d), 0, 0.3)
  f <- nl_fit(data = d, model = "mitscherlich", response = "y",
              predictor = "x", engine = "nls")
  p <- nl_plot(f)
  expect_match(attr(p, "nlrflow_plot_info")$color, "Okabe-Ito")
  expect_match(attr(p, "nlrflow_plot_info")$alt, "not the sole encoding")
  expect_match(ggplot2::get_alt_text(p), "Mitscherlich|mitscherlich|curve")
  p2 <- nl_plot(f, color = "#2E7D32")
  expect_match(attr(p2, "nlrflow_plot_info")$color, "single colour")
  expect_error(nl_plot(f, color = "not_a_colour_xyz"), "not a known palette")
  d2 <- expand.grid(x = c(0, 20, 40, 80, 160), soil = c("A", "B"))
  set.seed(42)
  d2$y <- ifelse(d2$soil == "A", 8, 6) * (1 - exp(-0.02 * d2$x)) +
    rnorm(nrow(d2), 0, 0.2)
  f2 <- nl_fit(data = d2, model = "mitscherlich", response = "y",
               predictor = "x", engine = "nls")
  expect_error(nl_plot(f2, group = "soil", color = "red"),
               "never recycled")
  expect_error(nl_plot(f2, group = "soil", color = c("red")),
               "never recycled")
  pg <- nl_plot(f2, group = "soil", color = "viridis")
  expect_match(attr(pg, "nlrflow_plot_info")$alt, "shape and linetype")
  # S7 spec when available, declared list otherwise
  expect_true(nzchar(attr(p, "nlrflow_plot_info")$spec_class))
  if (requireNamespace("S7", quietly = TRUE))
    expect_true(S7::S7_inherits(attr(p, "nlrflow_plot_info")$spec))
})

test_that("diagnostics, autoplot and save sidecar", {
  skip_if_not_installed("ggplot2")
  set.seed(41)
  d <- data.frame(x = rep(c(0, 20, 40, 80, 160), each = 4))
  d$y <- 8 * (1 - exp(-0.02 * d$x)) + rnorm(nrow(d), 0, 0.3)
  f <- nl_fit(data = d, model = "mitscherlich", response = "y",
              predictor = "x", engine = "nls")
  dg <- nl_plot_diagnostics(f, color = "dark2")
  expect_false(is.null(attr(dg, "nlrflow_plot_info")))
  pa <- ggplot2::autoplot(f, color = "blues")
  expect_match(attr(pa, "nlrflow_plot_info")$color, "blues")
  path <- tempfile(fileext = ".png")
  nl_save_plot(nl_plot(f, color = "#2E7D32"), path)
  expect_true(file.exists(path))
  expect_true(file.exists(paste0(path, ".alt.txt")))
  expect_match(readLines(paste0(path, ".alt.txt"))[1], "Colour:")
  unlink(c(path, paste0(path, ".alt.txt")))
  path2 <- tempfile(fileext = ".png")
  nl_save_plot(nl_plot(f), path2, alt_file = FALSE)
  expect_false(file.exists(paste0(path2, ".alt.txt")))
  unlink(path2)
})

test_that("journal table, tidy/glance with labelled uncertainty", {
  set.seed(41)
  d <- data.frame(x = rep(c(0, 20, 40, 80, 160), each = 4))
  d$y <- 8 * (1 - exp(-0.02 * d$x)) + rnorm(nrow(d), 0, 0.3)
  f <- nl_fit(data = d, model = "mitscherlich", response = "y",
              predictor = "x", engine = "nls")
  plain <- nl_table(f, "parameters")
  expect_true(all(c("estimate", "lower", "upper") %in% names(plain)))
  jt <- nl_table(f, "parameters", style = "journal",
                 caption = "Mitscherlich parameters")
  expect_true("Estimate [95% CI]" %in% names(jt))
  expect_false("estimate" %in% names(jt))
  expect_match(paste(attr(jt, "nlrflow_table_notes"), collapse = " "),
               "Uncertainty method")
  expect_equal(attr(jt, "nlrflow_table_caption"),
               "Mitscherlich parameters")
  # journal numbers are formatting of canonical numbers, not recomputed
  expect_match(jt[["Estimate [95% CI]"]][1],
               formatC(plain$estimate[1], format = "f", digits = 3),
               fixed = TRUE)
  td <- tidy(f)
  expect_true("uncertainty" %in% names(td))
  gl <- glance(f)
  expect_equal(gl$nobs, 20L)
  expect_true(is.finite(gl$AICc))
  der <- nl_derive(f)
  expect_true("uncertainty" %in% names(tidy(der)))
  expect_true("extrapolated" %in% names(glance(der)))
  b <- nl_boot(f, type = "case", R = 19, seed = 7)
  gb <- glance(b)
  expect_equal(gb$R_requested, 19L)
  expect_equal(gb$R_accepted + gb$failures, 19L)
  expect_true("uncertainty" %in% names(tidy(b)))
  expect_equal(nrow(nl_capabilities()), 63L)
  if (!requireNamespace("tinytable", quietly = TRUE))
    expect_error(nl_table(f, "parameters", render = "tinytable"),
                 "tinytable")
  if (!requireNamespace("flextable", quietly = TRUE))
    expect_error(nl_table(f, "parameters", render = "flextable"),
                 "flextable")
})
