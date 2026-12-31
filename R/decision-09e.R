# Lower-tail mean of a finite weighted distribution (fractional cutoff mass).
.nl_decision_tail <- function(x, w, alpha) {
  j <- order(x); x <- x[j]; w <- w[j]
  before <- c(0, cumsum(w)[seq_len(length(w)-1L)])
  mass <- pmin(w, pmax(0, alpha - before))
  sum(x * (mass / sum(mass)))
}

#' Scenario-based agronomic and economic decisions on a finite dose grid
#' @param dose Strictly increasing nonnegative numeric doses.
#' @param yield Numeric vector or matrix of expected or realized yields, rows
#'   corresponding to doses, columns to joint scenarios.
#' @param product_price Positive scalar or one price per scenario.
#' @param input_cost Nonnegative scalar or one marginal input cost per scenario.
#' @param weights Positive scenario weights, normalized internally; NULL gives equal weights.
#' @param additional_cost Nonnegative scalar or matrix of dose-by-scenario additional costs.
#' @param feasible Logical vector marking physically feasible doses; NULL gives all doses.
#' @param objective Selection criterion: expected margin, lower-tail margin, or minimax regret.
#' @param tail_prob Probability mass of the lower tail, in (0,1].
#' @param min_yield Optional finite yield threshold for the joint chance constraint.
#' @param min_margin Optional finite margin threshold for the joint chance constraint.
#' @param min_probability Required joint probability of meeting supplied thresholds, in (0,1].
#' @param tie_tol Nonnegative absolute tolerance for the selected objective only; other optima use exact ties.
#' @return A list with per-dose metrics, selected dose and all tied grid doses,
#'   technical and expected-margin optima, first eligible dose, scenario optima,
#'   margin matrix, scenario weights and decision assumptions.
#' @details Optimizes only over the supplied grid. The same scenario column must
#'   represent a coherent joint outcome across all doses and prices. Named scenario
#'   vectors must match yield column names in order; unnamed inputs are positional.
#'   Scenario weights are supplied assumptions, not automatically calibrated
#'   probabilities. The lower-tail mean splits probability atoms at the cutoff.
#'   Regret compares a fixed dose to the best physically feasible dose in each
#'   scenario (a perfect-information benchmark), before the chance constraint.
#'   Technical optimum maximizes weighted mean yield over physically feasible doses.
#'   Expected-margin optimum and selected dose respect the chance constraint.
#'   Ties select the lowest dose, retaining all tied candidates; no feasible
#'   solution returns NA. A common nonnegative additional cost is not optional by
#'   action unless encoded in a matrix. No continuous optimum, confidence interval,
#'   extrapolation guarantee or calibrated risk claim is implied. For continuous
#'   supported-family optima use nl_derive. Use scenario-specific prices to propagate
#'   joint uncertainty, or repeat calls with alternative fixed prices for sensitivity.
#' @references
#' Cerrato ME, Blackmer AM (1990) Comparison of Models for Describing Corn
#' Yield Response to Nitrogen Fertilizer. Agronomy Journal 82(1):138-143.
#' Rockafellar RT, Uryasev S (2002) Conditional Value-at-Risk for General
#' Loss Distributions. Journal of Banking and Finance 26(7):1443-1471. Savage
#' LJ (1951) The Theory of Statistical Decision. Journal of the American
#' Statistical Association 46(253):55-67.
#' @examples
#' # Example 1: deterministic yield curve, expected-margin optimum
#' library(nlrFlow)
#' x <- 0:10
#' nl_decision(x, 10 - 8*exp(-.3*x), product_price=2, input_cost=.7)
#' # Example 2: dry/wet joint scenarios, lower-tail (risk-averse) criterion
#' library(nlrFlow)
#' x <- c(0,40,80,120)
#' yy <- cbind(dry=c(2,3,3.2,3.1), wet=c(2,4,6,7))
#' nl_decision(x, yy, 300, 8, weights=c(dry=.4, wet=.6),
#'             objective="lower_tail", tail_prob=.2)
#' # Example 3: scenario prices, feasibility cap and chance constraint,
#' # minimax-regret criterion
#' library(nlrFlow)
#' x <- c(0,40,80,120)
#' yy <- cbind(dry=c(2,3,3.2,3.1), wet=c(2,4,6,7))
#' nl_decision(x, yy, product_price=c(250,350), input_cost=c(7,9),
#'             feasible=x<=80, min_yield=3, min_probability=.9,
#'             objective="minimax_regret")
#' @export
nl_decision <- function(dose, yield, product_price, input_cost, weights=NULL,
                        additional_cost=0, feasible=NULL,
                        objective=c("expected_margin","lower_tail","minimax_regret"),
                        tail_prob=.1, min_yield=NULL, min_margin=NULL,
                        min_probability=.9, tie_tol=0) {
  objective <- match.arg(objective)
  scalar <- function(x) is.numeric(x) && is.null(dim(x)) && length(x)==1L && is.finite(x)
  if(!is.numeric(dose)||!is.null(dim(dose))||!length(dose)||any(!is.finite(dose)|dose<0)||any(diff(dose)<=0))
    stop("dose must be strictly increasing, finite and nonnegative.",call.=FALSE)
  n <- length(dose)
  if(is.numeric(yield)&&is.null(dim(yield))) yield <- matrix(yield,ncol=1L)
  if(!is.matrix(yield)||!is.numeric(yield)||nrow(yield)!=n||!ncol(yield)||any(!is.finite(yield)))
    stop("yield must contain finite dose-by-scenario values.",call.=FALSE)
  s <- ncol(yield); ids <- colnames(yield)
  if(is.null(ids)) ids <- paste0("scenario_",seq_len(s))
  if(anyNA(ids)||any(!nzchar(ids))||anyDuplicated(ids)) stop("Scenario names must be unique and nonempty.",call.=FALSE)
  colnames(yield) <- ids
  scenario <- function(x, label, positive=FALSE) {
    if(!is.numeric(x)||!is.null(dim(x))||!length(x)%in%c(1L,s)||any(!is.finite(x))||any(if(positive) x<=0 else x<0))
      stop(label," must be finite, ",if(positive) "positive" else "nonnegative",", and scalar or scenario-aligned.",call.=FALSE)
    if(!is.null(names(x))&&!identical(names(x),ids)) stop(label," scenario names do not match yield columns.",call.=FALSE)
    rep(unname(x),length.out=s)
  }
  p <- scenario(product_price,"product_price",TRUE); c0 <- scenario(input_cost,"input_cost")
  if(is.null(weights)) weights <- rep(1,s)
  w <- scenario(weights,"weights",TRUE); w <- w/max(w); w <- w/sum(w)
  if(any(w==0)) stop("Scenario weight normalization underflow.",call.=FALSE)
  if(scalar(additional_cost)) additional_cost <- matrix(additional_cost,n,s)
  if(!is.matrix(additional_cost)||!is.numeric(additional_cost)||!identical(dim(additional_cost),dim(yield))||any(!is.finite(additional_cost)|additional_cost<0)||
     (!is.null(colnames(additional_cost))&&!identical(colnames(additional_cost),ids))||
     (!is.null(rownames(additional_cost))&&!identical(rownames(additional_cost),rownames(yield))))
    stop("additional_cost must be nonnegative and scalar or aligned with yield.",call.=FALSE)
  if(is.null(feasible)) feasible <- rep(TRUE,n)
  if(!is.logical(feasible)||!is.null(dim(feasible))||length(feasible)!=n||anyNA(feasible)||!any(feasible))
    stop("feasible must mark at least one physical candidate without missing values.",call.=FALSE)
  if(!scalar(tail_prob)||tail_prob<=0||tail_prob>1||!scalar(min_probability)||min_probability<=0||min_probability>1||!scalar(tie_tol)||tie_tol<0)
    stop("Invalid probability or tie_tol.",call.=FALSE)
  if((!is.null(min_yield)&&!scalar(min_yield))||(!is.null(min_margin)&&!scalar(min_margin))) stop("Thresholds must be finite scalars.",call.=FALSE)
  margin <- sweep(yield,2L,p,"*")-outer(dose,c0)-additional_cost
  if(any(!is.finite(margin))) stop("Nonfinite scenario margin.",call.=FALSE)
  pass <- matrix(TRUE,n,s)
  if(!is.null(min_yield)) pass <- pass & yield>=min_yield
  if(!is.null(min_margin)) pass <- pass & margin>=min_margin
  prob <- drop(pass%*%w); prob[rowSums(!pass)==0L] <- 1
  # For probability=1, require every positive-mass scenario, not rounded probability.
  eligible <- feasible & (if(min_probability==1) rowSums(!pass)==0L else prob>=min_probability)
  oracle <- apply(margin[feasible,,drop=FALSE],2L,max)
  regret <- -sweep(margin,2L,oracle,"-")
  lower <- vapply(seq_len(n),function(i) .nl_decision_tail(margin[i,],w,tail_prob),numeric(1))
  tab <- data.frame(dose=dose,physical_feasible=feasible,eligible=eligible,
                    expected_yield=drop(yield%*%w),expected_margin=drop(margin%*%w),
                    lower_tail_margin=lower,probability=prob,
                    expected_regret=drop(regret%*%w),worst_regret=apply(regret,1L,max))
  if(any(!is.finite(as.matrix(tab[,4:9])))) stop("Nonfinite decision summary.",call.=FALSE)
  best <- function(v, ok, tol=0) {
    i <- which(ok)
    if(!length(i)) return(list(dose=NA_real_,tied=numeric(),value=NA_real_,selected_value=NA_real_))
    value <- max(v[i]); j <- i[(value-v[i])<=tol]
    list(dose=dose[j[1L]],tied=dose[j],value=value,selected_value=v[j[1L]])
  }
  score <- switch(objective,expected_margin=tab$expected_margin,lower_tail=lower,minimax_regret=-tab$worst_regret)
  chosen <- best(score,eligible,tie_tol); mee <- best(tab$expected_margin,eligible); met <- best(tab$expected_yield,feasible)
  # Regret objective is reported in its natural (minimized) units.
  if(objective=="minimax_regret") {chosen$value <- -chosen$value;chosen$selected_value <- -chosen$selected_value}
  scenario_optima <- lapply(seq_len(s),function(j) best(margin[,j],feasible)); names(scenario_optima) <- ids
  list(status=if(any(eligible)) "ok" else "no_eligible_dose",objective=objective,
       selected=chosen,technical=met,expected_economic=mee,
       first_eligible=if(any(eligible)) min(dose[eligible]) else NA_real_,
       metrics=tab,margin=margin,regret=regret,scenario_optima=scenario_optima,
       scenarios=data.frame(id=ids,weight=w,product_price=p,input_cost=c0),
       assumptions=list(tail_prob=tail_prob,min_yield=min_yield,min_margin=min_margin,
                        min_probability=min_probability,tie_tol=tie_tol,
                        scope="finite grid; probabilities conditional on supplied scenarios"),
       note="Scenario dispersion is not automatically sampling uncertainty or predictive calibration. Oracle regret uses physical feasibility only. Negative regret for physically infeasible rows is not actionable.")
}
