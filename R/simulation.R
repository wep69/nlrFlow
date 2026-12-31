#' Simulate nonlinear scientific datasets
#'
#' Simulates observations from registered nonlinear models with optional groups, group-specific parameter shifts, Gaussian or Student-t noise, heteroscedasticity, and frozen seeds.
#' @param model Registered model.
#' @param x Predictor vector.
#' @param parameters Named parameter values.
#' @param sigma Residual scale.
#' @param distribution `gaussian` or `student`.
#' @param hetero_power Power controlling residual scale growth with fitted magnitude.
#' @param group Optional group vector.
#' @param group_effects Optional named list whose elements are named parameter-shift vectors for corresponding group labels.
#' @param seed Random seed.
#' @return A data frame with predictor, fitted truth, response, and optional group.
#' @references
#' Bates, D. M. and Watts, D. G. (1988). \emph{Nonlinear Regression
#' Analysis and Its Applications}. Wiley.
#'
#' Ratkowsky, D. A. (1990). \emph{Handbook of Nonlinear Regression
#' Models}. Marcel Dekker.
#'
#' Pinheiro, J. C. and Bates, D. M. (2000). \emph{Mixed-Effects Models in
#' S and S-PLUS}. Springer.
#' @examples
#' # Example 1: Gompertz growth with Gaussian noise
#' library(nlrFlow)
#' nl_simulate("gompertz", 1:25, c(Asym = 18, k = .44, xmid = 3.7),
#'             sigma = .5, seed = 1)
#' # Example 2: Mitscherlich fertilizer response, heteroscedastic noise
#' library(nlrFlow)
#' nl_simulate("mitscherlich", c(0, 30, 60, 90, 120, 180),
#'             c(Asym = 8, delta = 5, k = .025), sigma = .25,
#'             hetero_power = .5, seed = 2)
#' # Example 3: grouped growth, explicit parameter shifts, Student-t noise
#' library(nlrFlow)
#' nl_simulate("gompertz", rep(1:10, 2), c(Asym = 18, k = .4, xmid = 4),
#'             sigma = .6, distribution = "student",
#'             group = rep(c("Control", "Stress"), each = 10),
#'             group_effects = list(Stress = c(Asym = -3, k = -.05)),
#'             seed = 4)
#' @export
nl_simulate <- function(model,x,parameters,sigma=1,distribution=c("gaussian","student"),hetero_power=0,group=NULL,group_effects=NULL,seed=20260817) {
  .nl_with_seed(seed, {
  distribution<-match.arg(distribution); form<-.nl_model_formula(model,"y","x"); dat<-data.frame(x=x)
  if(!is.null(group) && length(group)!=length(x)) stop("group must have the same length as x.",call.=FALSE)
  .nl_model_domain(model,x)
  if(anyNA(x)) stop("Simulation requires finite predictors.",call.=FALSE)
  if(is.null(group)) {
    .nl_check_model_parameters(model,unlist(parameters),x)
    mu <- .nl_rhs_eval(form,dat,parameters)
  } else {
    g <- as.character(group); mu <- numeric(length(x)); effects <- group_effects %||% list()
    if(length(effects) && (is.null(names(effects)) || !is.list(effects))) stop("group_effects must be a named list of named parameter shifts.",call.=FALSE)
    for(lev in unique(g)) {
      idx <- which(g==lev); par <- parameters
      if(lev %in% names(effects)) {
        sh <- effects[[lev]]; if(is.null(names(sh)) || any(!names(sh)%in%names(par))) stop("Each group-effect vector must be named with valid model parameters.",call.=FALSE)
        par[names(sh)] <- par[names(sh)] + sh
      }
      .nl_check_model_parameters(model,unlist(par),x[idx])
      mu[idx] <- .nl_rhs_eval(form,dat[idx,,drop=FALSE],par)
    }
  }
  if(any(!is.finite(mu))) stop("Nonfinite registered-model simulation mean.",call.=FALSE)
  sc<-sigma*pmax(abs(mu),1)^hetero_power;e<-if(distribution=="gaussian")stats::rnorm(length(x),0,sc) else stats::rt(length(x),df=4)*sc/sqrt(2)
  out<-data.frame(x=x,truth=mu,y=mu+e);if(!is.null(group))out$group<-group;out
  })
}
