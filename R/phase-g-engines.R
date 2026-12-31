# Phase G: opt-in optional engines (gslnls, nlsr, drcte/drcSeedGerm) and
# declared nl_start extensions (GDD, by-group batch). No new exports: these
# routes are reached only through the existing nl_fit(engine = ...) and
# nl_start(control = list(extension = ...)) arguments. An absent optional
# package is a clear error; no fallback engine is ever substituted silently.

.nl_optional_engines <- function() c("gslnls", "nlsr", "drcte")

.nl_require_optional_engine <- function(engine) {
  pkg <- switch(engine, gslnls = "gslnls", nlsr = "nlsr", drcte = "drcte",
                stop("Unknown optional engine: ", engine, call. = FALSE))
  if (!requireNamespace(pkg, quietly = TRUE)) {
    extra <- if (identical(engine, "gslnls"))
      " The gslnls package also needs the GSL system library loadable at runtime." else ""
    stop(sprintf(paste0("engine = \"%s\" requires optional package '%s', which is not ",
                        "available.%s Install it before using this engine; ",
                        "no fallback engine was substituted."),
                 engine, pkg, extra), call. = FALSE)
  }
  invisible(TRUE)
}

.nl_optional_weights <- function(weights, data, engine) {
  if (is.null(weights)) return(NULL)
  if (!is.numeric(weights) || !is.null(dim(weights)) ||
      length(weights) != nrow(data) || any(!is.finite(weights)) || any(weights <= 0))
    stop("engine = \"", engine, "\" requires positive finite numeric case weights ",
         "aligned with data rows, or NULL.", call. = FALSE)
  weights
}

.nl_optional_start <- function(start, engine) {
  st <- unlist(start)
  if (!is.numeric(st) || is.null(names(st)) || anyNA(names(st)) ||
      anyDuplicated(names(st)) || any(!is.finite(st)))
    stop("engine = \"", engine, "\" requires finite named starting values.", call. = FALSE)
  st
}

# gslnls::gsl_nls adapter. Trust-region algorithm and robust loss are passed
# through explicitly; the native object inherits from "nls".
.nl_fit_gslnls <- function(formula, data, start, lower = -Inf, upper = Inf,
                           weights = NULL, algorithm = "lm", loss = "default",
                           control = NULL, model = TRUE, ...) {
  .nl_require_optional_engine("gslnls")
  if (!is.character(algorithm) || length(algorithm) != 1L ||
      !algorithm %in% c("lm", "lmaccel", "dogleg", "ddogleg", "subspace2D"))
    stop("gslnls algorithm must be one of \"lm\", \"lmaccel\", \"dogleg\", ",
         "\"ddogleg\" or \"subspace2D\".", call. = FALSE)
  if (!is.character(loss) || length(loss) != 1L || is.na(loss) ||
      !loss %in% c("default", "huber", "barron", "bisquare", "welsh",
                   "optimal", "hampel", "ggw", "lqq"))
    stop("gslnls loss must be one of default, huber, barron, bisquare, welsh, ",
         "optimal, hampel, ggw, lqq (tuning lists are not accepted here).",
         call. = FALSE)
  extra <- list(...)
  if ("subset" %in% names(extra))
    stop("subset is not supported for engine = \"gslnls\"; subset data explicitly ",
         "so estimation rows stay aligned.", call. = FALSE)
  if (!is.null(control) && !is.list(control))
    stop("gslnls control must be a list, e.g. gslnls::gsl_nls_control().",
         call. = FALSE)
  args <- list(fn = formula, data = data,
               start = .nl_optional_start(start, "gslnls"),
               algorithm = algorithm, loss = loss, model = model)
  if (any(is.finite(lower))) args$lower <- lower
  if (any(is.finite(upper))) args$upper <- upper
  w <- .nl_optional_weights(weights, data, "gslnls")
  if (!is.null(w)) args$weights <- w
  if (!is.null(control)) args$control <- control
  do.call(gslnls::gsl_nls, .nl_merge_fit_args(args, extra))
}

# nlsr::nlxb adapter (pure-R Nash Marquardt variant). The native "nlsr"
# object does not certify convergence; fit_status stays "unknown".
.nl_fit_nlsr <- function(formula, data, start, lower = -Inf, upper = Inf,
                         weights = NULL, control = list(), ...) {
  .nl_require_optional_engine("nlsr")
  if (!is.list(control)) stop("nlsr control must be a list.", call. = FALSE)
  args <- list(formula = formula, data = data,
               start = .nl_optional_start(start, "nlsr"), control = control)
  if (any(is.finite(lower))) args$lower <- lower
  if (any(is.finite(upper))) args$upper <- upper
  w <- .nl_optional_weights(weights, data, "nlsr")
  if (!is.null(w)) args$weights <- w
  do.call(nlsr::nlxb, .nl_merge_fit_args(args, list(...)))
}

# --- Germination/emergence time-to-event via drcte (+ drcSeedGerm fct) -----
# Interval-censored counts: response = seeds germinating in (timeBef, timeAf];
# a row with timeAf = Inf carries the right-censored non-germinated seeds and
# is retained, never dropped. This adapter does not pretend that ordinary
# least squares on cumulative proportions handles censoring: the likelihood
# is drcte::drmte's event-time likelihood.
.nl_drcte_fct_names <- function() list(
  drcte = c("loglogistic", "lognormal", "exponential",
            "loglogisticSurv", "lognormalSurv", "exponentialSurv"),
  drcSeedGerm = c("TTERF", "TTEM", "TTERFc", "HTE1", "HTE2", "HTE3",
                  "HTW1", "HTW2", "HTTEM", "HTL", "HTnorm"))

.nl_drcte_validate <- function(formula, data) {
  if (!inherits(formula, "formula") || length(formula) != 3L)
    stop("engine = \"drcte\" requires a two-sided formula such as ",
         "nSeeds ~ timeBef + timeAf (+ covariates).", call. = FALSE)
  vars <- all.vars(formula)
  if (length(vars) < 3L)
    stop("engine = \"drcte\" formula must name count, lower interval bound and ",
         "upper interval bound columns, in that order.", call. = FALSE)
  missing_cols <- setdiff(vars, names(data))
  if (length(missing_cols))
    stop("engine = \"drcte\" columns absent from data: ",
         paste(missing_cols, collapse = ", "), call. = FALSE)
  count <- data[[vars[1L]]]; lo <- data[[vars[2L]]]; hi <- data[[vars[3L]]]
  if (!is.numeric(count) || any(!is.finite(count)) || any(count < 0))
    stop("drcte count column '", vars[1L], "' must be finite nonnegative counts.",
         call. = FALSE)
  if (!is.numeric(lo) || any(!is.finite(lo)) || any(lo < 0))
    stop("drcte lower interval bound '", vars[2L],
         "' must be finite and nonnegative.", call. = FALSE)
  if (!is.numeric(hi) || anyNA(hi) || any(hi <= lo))
    stop("drcte upper interval bound '", vars[3L],
         "' must exceed the lower bound (Inf marks right-censored seeds).",
         call. = FALSE)
  if (!any(is.finite(hi)))
    stop("drcte data need at least one finite inspection interval.", call. = FALSE)
  if (sum(count) <= 0)
    stop("drcte data record no events; a time-to-event fit is not identified.",
         call. = FALSE)
  covars <- vars[-seq_len(3L)]
  for (nm in covars) {
    v <- data[[nm]]
    if (anyNA(v) || (is.numeric(v) && any(!is.finite(v))))
      stop("drcte covariate '", nm, "' must be complete and finite; ",
           "rows are never dropped silently.", call. = FALSE)
  }
  right <- !is.finite(hi)
  list(count_column = vars[1L], lower_column = vars[2L], upper_column = vars[3L],
       covariates = covars, n_interval_rows = nrow(data),
       total_events = sum(count[!right]),
       right_censored_seeds = sum(count[right]),
       right_censored_rows = sum(right),
       censoring = if (any(right)) "interval_plus_right_censored_rows_retained"
                   else "interval_only_no_right_censored_row_supplied")
}

.nl_drcte_resolve_fct <- function(fct) {
  if (is.list(fct) && is.function(fct$fct))
    return(list(object = fct, name = "supplied_fct_object", source = "supplied"))
  if (!is.character(fct) || length(fct) != 1L || is.na(fct))
    stop("drcte fct must be one allowlisted name or a supplied fct list ",
         "from drcte/drcSeedGerm.", call. = FALSE)
  known <- .nl_drcte_fct_names()
  if (fct %in% known$drcte)
    return(list(object = getExportedValue("drcte", fct)(),
                name = fct, source = "drcte"))
  if (fct %in% known$drcSeedGerm) {
    if (!requireNamespace("drcSeedGerm", quietly = TRUE))
      stop(sprintf(paste0("fct = \"%s\" requires optional package 'drcSeedGerm', ",
                          "which is not available; no substitute model was fitted."),
                   fct), call. = FALSE)
    return(list(object = getExportedValue("drcSeedGerm", fct)(),
                name = fct, source = "drcSeedGerm"))
  }
  stop("Unknown drcte fct '", fct, "'. Allowlisted drcte names: ",
       paste(known$drcte, collapse = ", "), "; drcSeedGerm names: ",
       paste(known$drcSeedGerm, collapse = ", "),
       "; or supply an fct list object.", call. = FALSE)
}

.nl_fit_drcte <- function(formula, data, start = NULL, lower = -Inf, upper = Inf,
                          weights = NULL, fct = "loglogistic", ...) {
  .nl_require_optional_engine("drcte")
  if (!is.null(weights))
    stop("Weights are not supported by the drcte adapter; counts already ",
         "carry the interval frequencies.", call. = FALSE)
  .nl_drcte_validate(formula, data)
  extra <- list(...)
  if ("subset" %in% names(extra))
    stop("subset is not supported for engine = \"drcte\"; subset data explicitly.",
         call. = FALSE)
  if (!is.null(extra$type) && !identical(extra$type, "event"))
    stop("Only type = \"event\" is supported by the drcte adapter.", call. = FALSE)
  extra$type <- NULL
  resolved <- .nl_drcte_resolve_fct(fct)
  args <- list(formula = formula, data = data, fct = resolved$object,
               type = "event", na.action = stats::na.fail)
  # drmte deparses substitute(fct); do.call() would inline the whole fct list
  # and break that. Call through symbols bound in a local environment.
  if (!is.null(start)) args$start <- .nl_optional_start(start, "drcte")
  if (any(is.finite(lower))) {
    if (!is.null(extra$lowerl))
      stop("Supply parameter lower bounds once, via lower or lowerl.", call. = FALSE)
    args$lowerl <- unname(lower)
  }
  if (any(is.finite(upper))) {
    if (!is.null(extra$upperl))
      stop("Supply parameter upper bounds once, via upper or upperl.", call. = FALSE)
    args$upperl <- unname(upper)
  }
  args <- .nl_merge_fit_args(args, extra)
  env <- new.env(parent = parent.frame())
  symbols <- lapply(names(args), function(nm) {
    # drmte also deparses substitute(na.action) into options(na.action=...),
    # so that symbol must literally read "na.fail" to stay a valid option.
    sym <- if (identical(nm, "na.action")) "na.fail" else
      paste0(".nl_drcte_arg_", nm)
    assign(sym, args[[nm]], envir = env)
    as.symbol(sym)
  })
  names(symbols) <- names(args)
  # drmte mutates options(na.action/warn); never leak that to the caller.
  old_options <- options(c("na.action", "warn"))
  on.exit(options(old_options), add = TRUE)
  eval(as.call(c(list(quote(drcte::drmte)), symbols)), envir = env)
}

# --- Declared nl_start extensions: GDD and by-group batch -------------------
.nl_start_extension_fields <- function()
  c("extension", "group", "temperature", "base", "cap")

.nl_parse_start_extension <- function(control) {
  fields <- intersect(names(control), .nl_start_extension_fields())
  if (!length(fields)) return(NULL)
  if (!"extension" %in% fields)
    stop("Declare the nl_start extension explicitly, e.g. ",
         "control = list(extension = \"gdd\", temperature = \"tmean\", base = 10) ",
         "or control = list(extension = \"by_group\", group = \"plot\").",
         call. = FALSE)
  ext <- control$extension
  if (!is.character(ext) || length(ext) != 1L || is.na(ext) ||
      !ext %in% c("gdd", "by_group"))
    stop("nl_start extension must be \"gdd\" or \"by_group\".", call. = FALSE)
  group <- control$group
  if (!is.null(group) &&
      (!is.character(group) || length(group) != 1L || is.na(group) || !nzchar(group)))
    stop("extension group must be one column name.", call. = FALSE)
  if (ext == "by_group") {
    if (is.null(group))
      stop("extension = \"by_group\" requires control$group naming the plot/lot column.",
           call. = FALSE)
    if (any(c("temperature", "base", "cap") %in% fields))
      stop("temperature/base/cap belong to extension = \"gdd\", not \"by_group\".",
           call. = FALSE)
    return(list(extension = ext, group = group))
  }
  temperature <- control$temperature; base <- control$base; cap <- control$cap
  if (!is.character(temperature) || length(temperature) != 1L ||
      is.na(temperature) || !nzchar(temperature))
    stop("extension = \"gdd\" requires control$temperature naming the daily ",
         "mean-temperature column.", call. = FALSE)
  if (!is.numeric(base) || length(base) != 1L || !is.finite(base))
    stop("extension = \"gdd\" requires a finite scalar control$base temperature.",
         call. = FALSE)
  if (!is.null(cap) && (!is.numeric(cap) || length(cap) != 1L ||
                        !is.finite(cap) || cap <= base))
    stop("control$cap must be NULL or one finite temperature above base.",
         call. = FALSE)
  list(extension = ext, group = group, temperature = temperature,
       base = base, cap = cap)
}

# Cumulative growing degree days within each group, rows being consecutive
# daily records ordered by the predictor. The returned data frame replaces
# the predictor column with accumulated GDD, preserving original row order.
.nl_gdd_transform <- function(data, predictor, temperature, base, cap, group) {
  needed <- c(predictor, temperature, group)
  missing_cols <- setdiff(needed, names(data))
  if (length(missing_cols))
    stop("GDD extension columns absent from data: ",
         paste(missing_cols, collapse = ", "), call. = FALSE)
  x <- data[[predictor]]; temp <- data[[temperature]]
  if (!is.numeric(x) || any(!is.finite(x)))
    stop("GDD predictor column must be finite numeric day/time.", call. = FALSE)
  if (!is.numeric(temp) || any(!is.finite(temp)))
    stop("GDD temperature column must be finite numeric daily means; ",
         "missing days are never imputed silently.", call. = FALSE)
  daily <- pmax((if (is.null(cap)) temp else pmin(temp, cap)) - base, 0)
  grp <- if (is.null(group)) rep.int(1L, nrow(data)) else data[[group]]
  if (anyNA(grp)) stop("GDD group column must be complete.", call. = FALSE)
  gdd <- numeric(nrow(data))
  for (idx in split(seq_len(nrow(data)), grp)) {
    ord <- idx[order(x[idx])]
    if (anyDuplicated(x[ord]))
      stop("GDD extension needs one daily record per predictor value within ",
           "each group; duplicated days would double-count thermal time.",
           call. = FALSE)
    gdd[ord] <- cumsum(daily[ord])
  }
  out <- data
  out[[predictor]] <- gdd
  list(data = out, gdd = gdd, daily_gdd = daily)
}
