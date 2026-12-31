#' Interactive analysis wizard
#'
#' Guides the user through a complete nlrFlow analysis interactively.
#' When called without arguments, presents a menu-driven interface that walks
#' through data loading, audit, model fitting, diagnostics, prediction, and
#' visualization.
#'
#' The wizard is ideal for beginners who are not yet familiar with the nlrFlow
#' API. It can also be called with pre-specified arguments for semi-automated
#' workflows.
#'
#' @param data Optional data frame to start with. If NULL, the user is prompted
#'   to select from built-in teaching datasets.
#' @param response Optional response column name. If NULL, the user is prompted
#'   to enter it interactively.
#' @param predictor Optional predictor column name. If NULL, the user is prompted
#'   to enter it interactively.
#' @return Invisibly returns the last fitted \code{nlrfit} model object.
#' @references
#' Bates, D. M. and Watts, D. G. (1988). \emph{Nonlinear Regression
#' Analysis and Its Applications}. Wiley.
#'
#' Ritz, C., Baty, F., Streibig, J. C. and Gerhard, D. (2015).
#' Dose-response analysis using R. \emph{PLoS ONE}, 10(12), e0146021.
#' \doi{10.1371/journal.pone.0146021}
#' @examples
#' # Example 1: fully interactive wizard (declared; prompts the user)
#' library(nlrFlow)
#' isTRUE(interactive())
#' \dontrun{
#' nl_wizard()
#' }
#' # Example 2: semi-automated start from okra growth data
#' library(nlrFlow)
#' o <- nl_data("okra_growth_means")
#' head(o)
#' \dontrun{
#' nl_wizard(data = o, response = "fruit_length",
#'           predictor = "day_after_flowering")
#' }
#' # Example 3: semi-automated start from phosphorus fertility data
#' library(nlrFlow)
#' f <- subset(nl_data("soil_fertility_p"), soil_class == "Loamy")
#' head(f)
#' \dontrun{
#' nl_wizard(data = f, response = "grain_yield_Mg_ha",
#'           predictor = "P2O5_kg_ha")
#' }
#' @seealso \code{\link{nl_data}}, \code{\link{nl_audit}}, \code{\link{nl_fit}},
#'   \code{\link{nl_diagnose}}, \code{\link{nl_plot}}
#' @export
nl_wizard <- function(data = NULL, response = NULL, predictor = NULL) {
  # Todo o caminho interativo usa readline(); fora de sessao interativa ele devolve
  # "" para sempre, o que transformaria os lacos de validacao em repeticao infinita.
  if (!interactive() && (is.null(data) || is.null(response) || is.null(predictor)))
    stop("nl_wizard() needs an interactive session when data, response or predictor are missing; ", 
         "supply all three to run the semi-automated path.", call. = FALSE)
  cat("+--------------------------------------+\n")
  cat("|       nlrFlow Analysis Wizard        |\n")
  cat("+--------------------------------------+\n\n")

  # Step 1: Data
  if (is.null(data)) {
    cat("Available teaching datasets:\n")
    datasets <- c("okra_growth_means", "okra_growth_raw", "soil_fertility_p",
                  "soil_infiltration", "plant_physiology_light", "agronomy_growth")
    for (i in seq_along(datasets)) cat(sprintf("  %d. %s\n", i, datasets[i]))
    repeat {
      choice <- trimws(readline("Select dataset (number or name): "))
      if (!nzchar(choice)) {
        cat("Empty input: type a number from 1 to ", length(datasets), " or a dataset name.\n", sep = "")
        next
      }
      if (grepl("^[0-9]+$", choice)) {
        k <- suppressWarnings(as.integer(choice))
        if (is.na(k) || k < 1L || k > length(datasets)) {
          cat("Number out of range; choose between 1 and ", length(datasets), ".\n", sep = "")
          next
        }
        choice <- datasets[k]
      }
      break
    }
    data <- nl_data(choice)
    cat("\nData loaded:", nrow(data), "rows,", ncol(data), "columns\n")
    print(head(data))
  }

  # Step 2: Audit
  if (is.null(response) || is.null(predictor)) {
    cat("\nColumns:", paste(names(data), collapse=", "), "\n")
    if (is.null(response)) response <- readline("Response column: ")
    if (is.null(predictor)) predictor <- readline("Predictor column: ")
  }
  if (!is.character(response) || length(response) != 1L || !nzchar(response) ||
      !is.character(predictor) || length(predictor) != 1L || !nzchar(predictor))
    stop("`response` and `predictor` must be single column names.", call. = FALSE)
  if (!response %in% names(data)) stop("Unknown response column: ", response, call. = FALSE)
  if (!predictor %in% names(data)) stop("Unknown predictor column: ", predictor, call. = FALSE)
  cat("\n--- Data Audit ---\n")
  nl_audit(data, response, predictor)

  # Step 3: Fit
  models <- nl_models()$model
  cat("\nAvailable models:\n")
  for (i in seq_along(models)) cat(sprintf("  %d. %s\n", i, models[i]))
  if (!interactive())
    stop("nl_wizard() needs an interactive session to choose the model; use nl_fit() for unattended fits.",
         call. = FALSE)
  repeat {
    model_choice <- trimws(readline("Select model (number or name): "))
    if (!nzchar(model_choice)) {
      cat("Empty input: type a number from 1 to ", length(models), " or a model name.\n", sep = "")
      next
    }
    if (grepl("^[0-9]+$", model_choice)) {
      k <- suppressWarnings(as.integer(model_choice))
      if (is.na(k) || k < 1L || k > length(models)) {
        cat("Number out of range; choose between 1 and ", length(models), ".\n", sep = "")
        next
      }
      model_choice <- models[k]
      break
    }
    if (model_choice %in% models) break
    cat("Unknown model:", model_choice, "\n")
  }

  cat("\nFitting", model_choice, "...\n")
  f <- nl_fit(data=data, model=model_choice, response=response, predictor=predictor, engine="nlsLM")
  cat("Converged:", !is.null(f$fit), "\n")

  # Step 4: Diagnose
  cat("\n--- Diagnostics ---\n")
  print(nl_diagnose(f))

  # Step 5: Predict
  cat("\n--- Predictions (first 5 rows) ---\n")
  pred <- nl_predict(f, interval="confidence")
  print(head(pred, 5))

  # Step 6: Plot
  cat("\n--- Plot ---\n")
  print(nl_plot(f))

  invisible(f)
}
