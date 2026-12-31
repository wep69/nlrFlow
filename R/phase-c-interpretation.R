# Phase C: named estimands, identifiability classification, support flags.
# Additive only: no exported signature loses an argument or changes a default.
.nl_estimand_dictionary <- function() {
  data.frame(
    quantity=c("AGR","RGR","inflection","AGRmax","t_AGRmax","t50","AUC",
      "ED10","ED25","ED50","ED75","ED90","critical","inflection_exact",
      "AGRmax_exact","x_AGRmax_exact","plateau_x","plateau_y","AUC_integral",
      "AONR","AONR_y","EONR","EONR_y","EONR_margin","peak_x","peak_y"),
    estimand=c(
      "absolute growth/response rate at a predictor value",
      "relative growth/response rate at a predictor value",
      "predictor at the unique interior inflection on the grid",
      "maximum absolute rate on the grid",
      "predictor at the maximum absolute rate on the grid",
      "predictor at the midpoint of the response range on the grid (not half an asymptote)",
      "trapezoidal area under the fitted curve on the grid",
      "predictor at 10% of the zero-to-infinite dose transition",
      "predictor at 25% of the zero-to-infinite dose transition",
      "predictor at 50% of the zero-to-infinite dose transition",
      "predictor at 75% of the zero-to-infinite dose transition",
      "predictor at 90% of the zero-to-infinite dose transition",
      "predictor where the curve crosses the user-supplied critical response",
      "exact interior inflection predictor",
      "exact maximum absolute rate",
      "predictor at the exact maximum absolute rate",
      "plateau onset predictor",
      "response at the plateau onset",
      "integrated area under the fitted curve over the support",
      "agronomic optimum dose (earliest maximizer on support)",
      "response at the agronomic optimum dose",
      "economic optimum dose (earliest maximizer on support)",
      "response at the economic optimum dose",
      "margin at the economic optimum dose (other costs excluded)",
      "predictor at the peak on support",
      "response at the peak on support"),
    scale=c("response per predictor unit","per predictor unit","predictor unit",
      "response per predictor unit","predictor unit","predictor unit",
      "response x predictor unit","predictor unit","predictor unit",
      "predictor unit","predictor unit","predictor unit","predictor unit",
      "predictor unit","response per predictor unit","predictor unit",
      "predictor unit","response unit","response x predictor unit",
      "predictor unit","response unit","predictor unit","response unit",
      "currency per area (user prices)","predictor unit","response unit"),
    stringsAsFactors=FALSE)
}
.nl_annotate_estimands <- function(summary, support, extrapolated=FALSE) {
  if (!nrow(summary)) { summary$estimand <- character(); summary$scale <- character(); summary$support_status <- character(); summary$interpretation <- character(); return(summary) }
  d <- .nl_estimand_dictionary()
  m <- match(summary$quantity, d$quantity)
  summary$estimand <- ifelse(is.na(m), "derived quantity (see estimand_details)", d$estimand[m])
  summary$scale <- ifelse(is.na(m), "declared in estimand_details", d$scale[m])
  in_support <- is.finite(summary$estimate) & summary$estimate >= support[1] &
    summary$estimate <= support[2]
  predictor_like <- grepl("predictor unit", summary$scale, fixed=TRUE) &
    !grepl("response", summary$scale, fixed=TRUE)
  summary$support_status <- ifelse(!is.finite(summary$estimate), "undefined",
    ifelse(predictor_like & !in_support, "outside_support_extrapolation",
      ifelse(isTRUE(extrapolated), "grid_extrapolated_beyond_estimation_support",
             "within_support")))
  summary$interpretation <- paste0(summary$quantity, ": ", summary$estimand,
    " [", summary$scale, "]; ", summary$support_status,
    ". Pointwise quantity; intervals, when present, are not simultaneous bands.")
  summary
}
.nl_profile_openness <- function(profile) {
  if (is.null(profile)) return(NULL)
  pts <- profile$points
  if (is.null(pts) || !nrow(pts)) return(NULL)
  axes <- names(profile$grid)
  rows <- lapply(axes, function(ax) {
    x <- pts[[ax]]; inside <- pts$inside
    if (length(axes) == 1L) {
      o <- order(x); x <- x[o]; inside <- inside[o]
      open_lower <- isTRUE(inside[1]); open_upper <- isTRUE(inside[length(inside)])
    } else {
      # Marginal openness: any inside point on the extreme slice of this axis.
      open_lower <- any(inside[x == min(x)] %in% TRUE)
      open_upper <- any(inside[x == max(x)] %in% TRUE)
    }
    data.frame(parameter=ax, profile_open_lower=open_lower,
      profile_open_upper=open_upper,
      profile_status=if (open_lower || open_upper) "open_on_grid_extend_grid"
                     else "closed_on_grid",
      stringsAsFactors=FALSE)
  })
  do.call(rbind, rows)
}
.nl_identify_classification <- function(cf, g, corpar, V, profile, boundary) {
  p <- length(cf); nm <- names(cf)
  null_loading <- rep(0, p)
  if (!is.null(g$scaled_null_directions) && ncol(g$scaled_null_directions))
    null_loading <- sqrt(rowSums(g$scaled_null_directions^2))
  max_corr <- rep(NA_real_, p)
  if (!is.null(corpar) && p > 1L)
    max_corr <- vapply(seq_len(p), function(i) max(abs(corpar[i, -i])), numeric(1))
  rel_se <- rep(NA_real_, p)
  if (!is.null(V) && all(diag(V) >= 0))
    rel_se <- sqrt(diag(V)) / pmax(abs(cf), .Machine$double.eps)
  openness <- .nl_profile_openness(profile)
  open_flag <- rep(FALSE, p)
  if (!is.null(openness)) {
    m <- match(nm, openness$parameter)
    open_flag <- ifelse(is.na(m), FALSE,
      openness$profile_open_lower[m] | openness$profile_open_upper[m])
  }
  status <- vapply(seq_len(p), function(i) {
    if (g$rank < p && null_loading[i] > 0.1) "not_locally_identified"
    else if (open_flag[i] || (!is.na(max_corr[i]) && max_corr[i] > 0.99) ||
             g$condition_number > 1e4) "weakly_identified"
    else if (!is.na(max_corr[i]) && max_corr[i] > 0.95) "weakly_identified"
    else "locally_identified"
  }, character(1))
  data.frame(parameter=nm, estimate=unname(cf), status=status,
    null_loading=null_loading, max_abs_correlation=max_corr,
    relative_se=rel_se, profile_open=open_flag,
    interpretation=ifelse(status == "not_locally_identified",
      "Lies in a local null direction: the data do not separate this parameter; reparameterize, fix from external information, or report only identified combinations.",
      ifelse(status == "weakly_identified",
        "Weak local identification: Wald intervals may mislead; inspect the profile (extend the grid if open) and prefer profile/bootstrap intervals.",
        "Locally identified at the fitted point; this is a local screen, not a global or causal proof.")),
    stringsAsFactors=FALSE, row.names=NULL)
}
