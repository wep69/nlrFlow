# Package-level setup

#' nlrFlow: integrated scientific workflows for nonlinear regression
#'
#' Provides a workflow for registered nonlinear mean functions, fitting, diagnostics,
#' inference, prediction and scientific interpretation. Optional engines support
#' specialized, Bayesian and dynamic models. Check `nl_capabilities()` and
#' `nl_doctor()` before using optional backends; availability does not imply
#' scientific validation. See `nl_fit()`, `nl_models()`, `nlrfit-methods` and
#' `nlrFlow-datasets` for entry points. The development snapshot requires native
#' validation before release.
#'
#' @keywords internal
#' @name nlrFlow-package
#' @aliases nlrFlow nlrFlow-package
#' @importFrom stats AIC BIC anova coef confint deviance df.residual fitted
#'   logLik model.frame nobs predict residuals vcov runif setNames weighted.mean
#' @importFrom utils capture.output combn head tail
"_PACKAGE"

# `.data` is the ggplot2/rlang pronoun used inside ggplot2::aes(); declaring it
# here keeps R CMD check from reporting it as an undefined global variable
# without making rlang a hard dependency.
utils::globalVariables(".data")

#' Pipe operator
#'
#' See \code{magrittr::\link[magrittr:pipe]{\%>\%}} for details.
#'
#' @name %>%
#' @rdname pipe
#' @keywords internal
#' @references
#' Bache, S. M. and Wickham, H. (2022). magrittr: A Forward-Pipe Operator
#' for R. R package. \doi{10.32614/CRAN.package.magrittr}
#'
#' Wickham, H. (2014). Tidy data. \emph{Journal of Statistical Software},
#' 59(10), 1--23. \doi{10.18637/jss.v059.i10}
#' @examples
#' # Example 1: pipe a teaching dataset into a summary call
#' library(nlrFlow)
#' nl_data("okra_growth_means") %>% head()
#' # Example 2: pipe with the magrittr placeholder for a named argument
#' library(nlrFlow)
#' fit <- nl_data("okra_growth_means") %>%
#'   nl_fit(data = ., model = "gompertz", response = "fruit_length",
#'          predictor = "day_after_flowering", engine = "nls")
#' tidy(fit)
#' # Example 3: chained pipes, subset then summarise a fertility subset
#' library(nlrFlow)
#' nl_data("soil_fertility_p") %>%
#'   subset(soil_class == "Loamy") %>%
#'   summary()
#' @export
#' @importFrom magrittr %>%
#' @usage lhs \%>\% rhs
#' @param lhs A value or the magrittr placeholder.
#' @param rhs A function call using the magrittr semantics.
#' @return The result of calling `rhs(lhs)`.
"%>%" <- magrittr::"%>%"
