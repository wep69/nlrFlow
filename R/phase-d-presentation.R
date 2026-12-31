# Presentation layer (Fase D, padrao mixedFlowR): colour with safeguards,
# alt text, S7 plot spec (optional), journal tables and tidy/glance.
# Colour is never the sole encoding: shapes, linetypes, labels and interval
# geometry already present in each plot are retained.

.nl_palettes <- list(
  okabe_ito = c("#000000", "#E69F00", "#56B4E9", "#009E73",
                "#F0E442", "#0072B2", "#D55E00", "#CC79A7"),
  dark2 = c("#1B9E77", "#D95F02", "#7570B3", "#E7298A",
            "#66A61E", "#E6AB02", "#A6761D", "#666666"),
  set2 = c("#66C2A5", "#FC8D62", "#8DA0CB", "#E78AC3",
           "#A6D854", "#FFD92F", "#E5C494", "#B3B3B3"),
  paired = c("#A6CEE3", "#1F78B4", "#B2DF8A", "#33A02C", "#FB9A99",
             "#E31A1C", "#FDBF6F", "#FF7F00", "#CAB2D6", "#6A3D9A",
             "#FFFF99", "#B15928"),
  viridis = c("#440154", "#414487", "#2A788E", "#22A884", "#7AD151", "#FDE725"),
  magma = c("#000004", "#3B0F4F", "#8C2981", "#DE4968", "#FE9F6D", "#FCFDBF"),
  plasma = c("#0D0887", "#7E03A8", "#CC4778", "#F89540", "#F0F921"),
  inferno = c("#000004", "#420A68", "#932667", "#DD513A", "#FCA50A", "#FCFFA4"),
  cividis = c("#00224E", "#414D6B", "#7D7C78", "#B6A86B", "#FEE838"),
  blues = c("#F7FBFF", "#C6DBEF", "#6BAED6", "#2171B5", "#08306B"),
  reds = c("#FFF5F0", "#FCBBA1", "#FB6A4A", "#CB181D", "#67000D"),
  grey = c("#F7F7F7", "#CCCCCC", "#969696", "#525252", "#000000"),
  blue_white_vermillion = c("#004E7A", "#0072B2", "#56B4E9", "#F7F7F7",
                            "#F0C75E", "#E69F00", "#D55E00"),
  rdbu = c("#67001F", "#B2182B", "#D6604D", "#F4A582", "#F7F7F7",
           "#92C5DE", "#4393C3", "#2166AC", "#053061"),
  brbg = c("#543005", "#8C510A", "#BF812D", "#DFC27D", "#F5F5F5",
           "#80CDC1", "#35978F", "#01665E", "#003C30")
)
.nl_categorical_palettes <- c("okabe_ito", "dark2", "set2", "paired")
.nl_sequential_palettes <- c("viridis", "magma", "plasma", "inferno",
                             "cividis", "blues", "reds", "grey")
.nl_diverging_palettes <- c("blue_white_vermillion", "rdbu", "brbg")

.nl_luminance <- function(colours) {
  rgb <- grDevices::col2rgb(colours) / 255
  as.numeric(0.2126 * rgb[1L, ] + 0.7152 * rgb[2L, ] + 0.0722 * rgb[3L, ])
}

.nl_valid_colours <- function(colours) {
  is.character(colours) && length(colours) && !anyNA(colours) &&
    all(nzchar(colours)) &&
    !inherits(tryCatch(grDevices::col2rgb(colours),
                       error = function(e) e), "error")
}

# Resolve `color` for `n` categories (kind = "categorical"), one series
# ("single"), a continuous ramp ("continuous") or a symmetric diverging
# scale ("diverging"). Returns list(values, label). Safeguards: no silent
# recycling (a short user vector or a single colour for several categories
# is an error), continuous ramps need monotonic luminance, diverging
# scales need a near-white centre.
.nl_resolve_color <- function(color = NULL, n = 1L,
                              kind = c("categorical", "single",
                                       "continuous", "diverging")) {
  kind <- match.arg(kind)
  if (!is.numeric(n) || length(n) != 1L || n < 1L)
    stop("Colour resolution needs a positive category count.", call. = FALSE)
  ramp <- function(stops, k) grDevices::colorRampPalette(stops)(k)
  if (is.null(color)) {
    if (kind == "diverging")
      return(list(values = .nl_palettes$blue_white_vermillion,
                  label = "blue_white_vermillion palette (default)"))
    if (kind == "continuous")
      return(list(values = .nl_palettes$viridis,
                  label = "viridis palette (default)"))
    if (n <= length(.nl_palettes$okabe_ito))
      return(list(values = .nl_palettes$okabe_ito[seq_len(n)],
                  label = "Okabe-Ito palette (default)"))
    return(list(values = ramp(.nl_palettes$viridis, n),
                label = sprintf("viridis ramp interpolated for %d categories (Okabe-Ito has 8)", n)))
  }
  if (!is.character(color) || !length(color) || anyNA(color) ||
      any(!nzchar(color)))
    stop("`color` must be NULL, a palette name, one colour, or a colour vector.",
         call. = FALSE)
  if (length(color) == 1L && color %in% names(.nl_palettes)) {
    pal <- .nl_palettes[[color]]
    if (kind == "diverging") {
      if (!color %in% .nl_diverging_palettes)
        stop("Diverging scales need a diverging palette (",
             paste(.nl_diverging_palettes, collapse = ", "),
             ") with a near-white centre; `", color, "` is not one.",
             call. = FALSE)
      return(list(values = pal, label = paste0(color, " palette")))
    }
    if (kind == "continuous") {
      if (color %in% .nl_categorical_palettes)
        stop("Continuous ramps need a sequential palette with monotonic ",
             "luminance; categorical palette `", color, "` was refused.",
             call. = FALSE)
      lum <- .nl_luminance(pal)
      if (!(all(diff(lum) >= -1e-9) || all(diff(lum) <= 1e-9)))
        stop("Palette `", color, "` does not have monotonic luminance.",
             call. = FALSE)
      return(list(values = pal, label = paste0(color, " palette")))
    }
    if (color %in% .nl_categorical_palettes) {
      if (n > length(pal))
        stop("Palette `", color, "` has ", length(pal),
             " colours but ", n, " categories were requested; colours are ",
             "never recycled silently. Supply a colour vector or a ",
             "sequential palette.", call. = FALSE)
      return(list(values = pal[seq_len(n)], label = paste0(color, " palette")))
    }
    if (kind == "single")
      return(list(values = pal[ceiling(length(pal) / 2)],
                  label = paste0(color, " palette (representative colour)")))
    return(list(values = ramp(pal, n),
                label = paste0(color, " palette interpolated for ", n,
                               " categories")))
  }
  if (!.nl_valid_colours(color))
    stop("`color` is not a known palette (",
         paste(names(.nl_palettes), collapse = ", "),
         ") nor a valid colour name/hex: ",
         paste(color, collapse = ", "), call. = FALSE)
  if (kind == "diverging") {
    if (length(color) < 3L || length(color) %% 2L != 1L)
      stop("A user diverging scale needs an odd number of colours (>= 3) ",
           "with a near-white centre.", call. = FALSE)
    centre <- color[(length(color) + 1L) %/% 2L]
    if (.nl_luminance(centre) < 0.9)
      stop("The centre of a diverging scale must be near-white; `", centre,
           "` is not.", call. = FALSE)
    return(list(values = color, label = "user diverging colours"))
  }
  if (kind == "continuous") {
    stops <- if (length(color) == 1L) c("#FFFFFF", color) else color
    lum <- .nl_luminance(stops)
    if (!(all(diff(lum) >= -1e-9) || all(diff(lum) <= 1e-9)))
      stop("A continuous colour ramp needs monotonic luminance; the ",
           "supplied colours go up and down.", call. = FALSE)
    return(list(values = stops, label = "user continuous colours"))
  }
  if (length(color) == 1L) {
    if (n > 1L)
      stop("A single colour (`", color, "`) cannot encode ", n,
           " categories; supply one colour per category or a palette name. ",
           "Colours are never recycled silently.", call. = FALSE)
    return(list(values = color, label = paste0("single colour ", color)))
  }
  if (length(color) < n)
    stop("`color` supplies ", length(color), " colours for ", n,
         " categories; colours are never recycled silently.",
         call. = FALSE)
  list(values = color[seq_len(n)], label = "user colour vector")
}

# Optional S7 specification carrying the declared presentation choices.
# S7 stays in Suggests (adaptation: public classes are not rewritten);
# without S7 the same fields travel as a structured list, declared in
# `spec_class`, never silently.
.nl_plot_spec <- function(type, color_label, alt, interval = NA_character_,
                          level = NA_real_) {
  fields <- list(type = type, color = color_label, alt = alt,
                 interval = interval, level = level,
                 colour_sole_encoding = FALSE)
  if (requireNamespace("S7", quietly = TRUE)) {
    cls <- S7::new_class("nlr_plot_spec", properties = list(
      type = S7::class_character, color = S7::class_character,
      alt = S7::class_character, interval = S7::class_character,
      level = S7::class_double,
      colour_sole_encoding = S7::class_logical))
    obj <- do.call(cls, fields)
    attr(obj, "spec_class") <- "S7::nlr_plot_spec"
    return(obj)
  }
  structure(fields, class = "nlr_plot_spec_list",
            spec_class = "list (S7 not installed)")
}

# Attach alt text and an audit attribute; user captions are never replaced.
.nl_finish_plot <- function(p, type, color_label, alt,
                            interval = NA_character_, level = NA_real_) {
  alt <- paste0(alt, " Colour: ", color_label,
                "; colour is not the sole encoding.")
  p <- p + ggplot2::labs(alt = alt)
  spec <- .nl_plot_spec(type, color_label, alt, interval, level)
  attr(p, "nlrflow_plot_info") <- list(
    type = type, color = color_label, alt = alt, spec = spec,
    spec_class = attr(spec, "spec_class"))
  p
}

.nl_plot_alt <- function(p) {
  info <- attr(p, "nlrflow_plot_info")
  if (!is.null(info$alt)) return(info$alt)
  alt <- tryCatch(ggplot2::get_alt_text(p), error = function(e) NULL)
  if (is.null(alt) || !length(alt) || !nzchar(alt[1L])) NULL else alt[1L]
}


#' Tidy and glance summaries for nlrFlow objects
#'
#' `tidy()` returns one row per parameter/quantity with the uncertainty
#' labelled in the row (method and level travel with the numbers);
#' `glance()` returns one row of object-level audit information (engine,
#' observations, information criteria, bootstrap failure ledger). Neither
#' method refits or modifies the object. These generics are defined by
#' nlrFlow so no extra dependency is required.
#'
#' @param x An nlrFlow result object.
#' @param ... Additional arguments passed to the underlying report.
#' @param level Interval level for bootstrap tidy intervals.
#' @return A data frame.
#' @name nlrflow-tidy-glance
#' @references
#' Wickham, H. (2014). Tidy data. \emph{Journal of Statistical Software},
#' 59(10), 1--23. \doi{10.18637/jss.v059.i10}
#'
#' Robinson, D. and Hayes, A. (2024). broom: Convert Statistical Objects
#' into Tidy Tibbles. R package. \doi{10.32614/CRAN.package.broom}
#' @examples
#' # Example 1: tidy parameters and glance of a Mitscherlich fit
#' library(nlrFlow)
#' set.seed(41)
#' d1 <- data.frame(x = rep(c(0, 20, 40, 80, 160), each = 4))
#' d1$y <- 8 * (1 - exp(-0.02 * d1$x)) + rnorm(nrow(d1), 0, 0.3)
#' f1 <- nl_fit(data = d1, model = "mitscherlich", response = "y",
#'              predictor = "x", engine = "nls")
#' tidy(f1)
#' glance(f1)
#' # Example 2: tidy derived quantities and glance of the derived object
#' library(nlrFlow)
#' set.seed(42)
#' d2 <- data.frame(x = rep(c(0, 20, 40, 80, 160), each = 4))
#' d2$y <- 8 * (1 - exp(-0.02 * d2$x)) + rnorm(nrow(d2), 0, 0.3)
#' f2 <- nl_fit(data = d2, model = "mitscherlich", response = "y",
#'              predictor = "x", engine = "nls")
#' der <- nl_derive(f2)
#' tidy(der)
#' glance(der)
#' # Example 3: tidy bootstrap intervals and glance of the failure ledger
#' library(nlrFlow)
#' set.seed(43)
#' d3 <- data.frame(x = rep(c(0, 20, 40, 80, 160), each = 4))
#' d3$y <- 8 * (1 - exp(-0.02 * d3$x)) + rnorm(nrow(d3), 0, 0.3)
#' f3 <- nl_fit(data = d3, model = "mitscherlich", response = "y",
#'              predictor = "x", engine = "nls")
#' b3 <- nl_boot(f3, type = "case", R = 19, seed = 7)
#' tidy(b3)
#' glance(b3)
#' @export
tidy <- function(x, ...) UseMethod("tidy")

#' @rdname nlrflow-tidy-glance
#' @export
glance <- function(x, ...) UseMethod("glance")

#' @rdname nlrflow-tidy-glance
#' @export
tidy.nlrfit <- function(x, ...) {
  z <- as.data.frame(nl_table(x, "parameters", ...),
                     check.names = FALSE)
  if (!"uncertainty" %in% names(z))
    z$uncertainty <- if ("method" %in% names(z))
      paste0("interval: ", z$method) else "none stored"
  z$engine <- x$engine
  z
}

#' @rdname nlrflow-tidy-glance
#' @export
glance.nlrfit <- function(x, ...) {
  cmp <- tryCatch(nl_compare(list(model = x)), error = function(e) NULL)
  data.frame(
    engine = x$engine,
    model = x$model %||% NA_character_,
    nobs = tryCatch(stats::nobs(x), error = function(e) NA_integer_),
    npar = length(stats::coef(x)),
    AIC = if (is.null(cmp)) NA_real_ else cmp$AIC[1L],
    AICc = if (is.null(cmp)) NA_real_ else cmp$AICc[1L],
    BIC = if (is.null(cmp)) NA_real_ else cmp$BIC[1L],
    RMSE = if (is.null(cmp)) NA_real_ else cmp$RMSE[1L],
    stringsAsFactors = FALSE)
}

#' @rdname nlrflow-tidy-glance
#' @export
tidy.nlrderived <- function(x, ...) {
  z <- as.data.frame(x$summary, check.names = FALSE)
  if (!"uncertainty" %in% names(z))
    z$uncertainty <- if ("method" %in% names(z))
      paste0("pointwise interval: ", z$method,
             " (not a simultaneous band)") else "none stored"
  z
}

#' @rdname nlrflow-tidy-glance
#' @export
glance.nlrderived <- function(x, ...) {
  data.frame(predictor = x$predictor %||% NA_character_,
             quantities = length(x$quantities),
             support_min = if (is.null(x$support)) NA_real_ else x$support[1L],
             support_max = if (is.null(x$support)) NA_real_ else x$support[2L],
             extrapolated = isTRUE(x$extrapolated),
             stringsAsFactors = FALSE)
}

#' @rdname nlrflow-tidy-glance
#' @export
tidy.nlrboot <- function(x, level = 0.95, ...) {
  .nl_level(level)
  draws <- x$coefficients[x$converged, , drop = FALSE]
  alpha <- 1 - level
  data.frame(
    parameter = colnames(draws),
    estimate = colMeans(draws),
    std.error = apply(draws, 2L, stats::sd),
    lower = apply(draws, 2L, stats::quantile, probs = alpha / 2,
                  names = FALSE),
    upper = apply(draws, 2L, stats::quantile, probs = 1 - alpha / 2,
                  names = FALSE),
    method = paste0("bootstrap percentile (", x$type, ")"),
    level = level,
    uncertainty = paste0("percentile interval, level ", level,
                         "; conditional on ", sum(x$converged),
                         " accepted of ", x$R, " replicates"),
    row.names = NULL, stringsAsFactors = FALSE)
}

#' @rdname nlrflow-tidy-glance
#' @export
glance.nlrboot <- function(x, ...) {
  data.frame(type = x$type, R_requested = x$R,
             R_accepted = sum(x$converged),
             failures = sum(!x$converged),
             failure_rate = x$failure_rate,
             assumptions = x$assumptions %||% NA_character_,
             stringsAsFactors = FALSE)
}

#' @rdname nlrflow-tidy-glance
#' @export
tidy.nlrdiag <- function(x, ...) {
  data.frame(metric = c("RMSE", "Mean residual",
                        "Normal-score correlation",
                        "Residual-fitted correlation",
                        "Variance log-slope"),
             value = c(x$rmse, x$mean_residual,
                       x$normal_score_correlation,
                       x$residual_fitted_correlation,
                       x$variance_log_slope),
             uncertainty = "descriptive diagnostic; no interval stored",
             stringsAsFactors = FALSE)
}

#' @rdname nlrflow-tidy-glance
#' @export
glance.nlrdiag <- function(x, ...) {
  data.frame(rmse = x$rmse, warnings = length(x$warnings),
             stringsAsFactors = FALSE)
}

#' @rdname nlrflow-tidy-glance
#' @export
tidy.nlr_identifiability <- function(x, ...) {
  z <- as.data.frame(x$classification, check.names = FALSE)
  z$uncertainty <- "local identifiability screen; not a global proof"
  z
}

#' @rdname nlrflow-tidy-glance
#' @export
tidy.nlrfit_list <- function(x, ...) {
  z <- as.data.frame(nl_compare(x, ...), check.names = FALSE)
  z$uncertainty <- "information criteria / predictive error; no interval"
  z
}

# autoplot methods dispatch through ggplot2::autoplot(); no new generic.
#' @exportS3Method ggplot2::autoplot
autoplot.nlrfit <- function(object, ...) nl_plot(object, ...)

#' @exportS3Method ggplot2::autoplot
autoplot.nlrdiag <- function(object, ...) {
  stop("Diagnostics are plotted from the fit: use ",
       "nl_plot_diagnostics(fit).", call. = FALSE)
}

# Journal formatting: canonical numbers are never recomputed; the rendered
# table combines estimate and interval in one `Estimate [CI]` column and
# declares the uncertainty in notes travelling as attributes.
.nl_journal_table <- function(tab, digits = 3L, caption = NULL,
                              level = 0.95) {
  if (!is.data.frame(tab)) return(tab)
  if (!is.numeric(digits) || length(digits) != 1L || digits < 0 ||
      digits > 10)
    stop("`digits` must be one number between 0 and 10.", call. = FALSE)
  fmt <- function(v) formatC(v, format = "f", digits = digits)
  z <- tab
  notes <- character()
  if (all(c("estimate", "lower", "upper") %in% names(z))) {
    lab <- sprintf("Estimate [%d%% CI]", round(100 * level))
    z[[lab]] <- ifelse(is.finite(z$estimate) & is.finite(z$lower) &
                         is.finite(z$upper),
                       paste0(fmt(z$estimate), " [", fmt(z$lower), "; ",
                              fmt(z$upper), "]"),
                       ifelse(is.finite(z$estimate), fmt(z$estimate),
                              NA_character_))
    keep <- setdiff(names(z), c("estimate", "lower", "upper", lab))
    z <- z[, c(keep[1L], lab, keep[-1L]), drop = FALSE]
    notes <- c(notes, sprintf(
      "Intervals are %d%%, pointwise where applicable (not simultaneous bands).",
      round(100 * level)))
  }
  if ("method" %in% names(tab))
    notes <- c(notes, paste0("Uncertainty method: ",
                             paste(unique(tab$method), collapse = ", "), "."))
  if ("support_status" %in% names(tab) &&
      any(tab$support_status != "within_support", na.rm = TRUE))
    notes <- c(notes,
      "Rows flagged outside the observed support are extrapolations.")
  for (nm in names(z)) if (is.numeric(z[[nm]]))
    z[[nm]] <- ifelse(is.finite(z[[nm]]), fmt(z[[nm]]), NA_character_)
  attr(z, "nlrflow_table_notes") <- notes
  attr(z, "nlrflow_table_caption") <- caption
  attr(z, "nlrflow_table_style") <- "journal"
  z
}

# Apply colour to legacy Phase D/E adapter plots and finish with alt/audit.
# Continuous fill/colour mappings get a monotonic-luminance gradient;
# otherwise the single resolved colour is set on line/point/ribbon layers.
.nl_finish_phase_plot <- function(p, color, object) {
  has_fill <- any(vapply(p$layers, function(l)
    !is.null(l$mapping$fill), logical(1)))
  has_colour <- any(vapply(p$layers, function(l)
    !is.null(l$mapping$colour) || !is.null(l$mapping$color), logical(1)))
  if (has_fill || has_colour) {
    col <- .nl_resolve_color(color, kind = "continuous")
    if (has_fill)
      p <- p + ggplot2::scale_fill_gradientn(colours = col$values)
    if (has_colour)
      p <- p + ggplot2::scale_color_gradientn(colours = col$values)
    label <- col$label
  } else {
    col <- .nl_resolve_color(color, n = 1L, kind = "single")
    for (i in seq_along(p$layers)) {
      g <- class(p$layers[[i]]$geom)[1L]
      if (g %in% c("GeomLine", "GeomPoint", "GeomStep", "GeomErrorbar"))
        p$layers[[i]]$aes_params$colour <- col$values
      if (g %in% c("GeomRibbon", "GeomTile"))
        p$layers[[i]]$aes_params$fill <- col$values
    }
    label <- col$label
  }
  .nl_finish_plot(p, paste0("phase_adapter:", class(object)[1L]), label,
                  sprintf("Publication graphic for %s result; see axis labels and subtitle for the estimand and method.",
                          class(object)[1L]))
}
