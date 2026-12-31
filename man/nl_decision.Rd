\name{nl_decision}
\alias{nl_decision}
\title{Scenario-based agronomic and economic decisions on a finite dose grid}
\description{Compare agronomic and economic actions across coherent finite joint scenarios.}
\usage{
nl_decision(dose, yield, product_price, input_cost, weights=NULL,
                        additional_cost=0, feasible=NULL,
                        objective=c("expected_margin","lower_tail","minimax_regret"),
                        tail_prob=.1, min_yield=NULL, min_margin=NULL,
                        min_probability=.9, tie_tol=0)
}
\arguments{
  \item{dose}{Strictly increasing nonnegative numeric doses.}
  \item{yield}{Numeric vector or matrix of expected or realized yields, rows   corresponding to doses, columns to joint scenarios.}
  \item{product_price}{Positive scalar or one price per scenario.}
  \item{input_cost}{Nonnegative scalar or one marginal input cost per scenario.}
  \item{weights}{Positive scenario weights, normalized internally; NULL gives equal weights.}
  \item{additional_cost}{Nonnegative scalar or matrix of dose-by-scenario additional costs.}
  \item{feasible}{Logical vector marking physically feasible doses; NULL gives all doses.}
  \item{objective}{Selection criterion: expected margin, lower-tail margin, or minimax regret.}
  \item{tail_prob}{Probability mass of the lower tail, in (0,1].}
  \item{min_yield}{Optional finite yield threshold for the joint chance constraint.}
  \item{min_margin}{Optional finite margin threshold for the joint chance constraint.}
  \item{min_probability}{Required joint probability of meeting supplied thresholds, in (0,1].}
  \item{tie_tol}{Nonnegative absolute tolerance for the selected objective only; other optima use exact ties.}
}
\value{A list with per-dose metrics, selected dose and all tied grid doses,   technical and expected-margin optima, first eligible dose, scenario optima,   margin matrix, scenario weights and decision assumptions.}
\details{Optimizes only over the supplied grid. The same scenario column must   represent a coherent joint outcome across all doses and prices. Named scenario   vectors must match yield column names in order; unnamed inputs are positional.   Scenario weights are supplied assumptions, not automatically calibrated   probabilities. The lower-tail mean splits probability atoms at the cutoff.   Regret compares a fixed dose to the best physically feasible dose in each   scenario (a perfect-information benchmark), before the chance constraint.   Technical optimum maximizes weighted mean yield over physically feasible doses.   Expected-margin optimum and selected dose respect the chance constraint.   Ties select the lowest dose, retaining all tied candidates; no feasible   solution returns NA. A common nonnegative additional cost is not optional by   action unless encoded in a matrix. No continuous optimum, confidence interval,   extrapolation guarantee or calibrated risk claim is implied. For continuous   supported-family optima use nl_derive. Use scenario-specific prices to propagate   joint uncertainty, or repeat calls with alternative fixed prices for sensitivity.}
\references{Cerrato ME, Blackmer AM (1990) Comparison of Models for Describing Corn Yield Response to Nitrogen Fertilizer. Agronomy Journal 82(1):138-143. Rockafellar RT, Uryasev S (2002) Conditional Value-at-Risk for General Loss Distributions. Journal of Banking and Finance 26(7):1443-1471. Savage LJ (1951) The Theory of Statistical Decision. Journal of the American Statistical Association 46(253):55-67.}
\examples{
# Example 1: deterministic yield curve, expected-margin optimum
library(nlrFlow)
x <- 0:10
nl_decision(x, 10 - 8*exp(-.3*x), product_price=2, input_cost=.7)
# Example 2: dry/wet joint scenarios, lower-tail (risk-averse) criterion
library(nlrFlow)
x <- c(0,40,80,120)
yy <- cbind(dry=c(2,3,3.2,3.1), wet=c(2,4,6,7))
nl_decision(x, yy, 300, 8, weights=c(dry=.4, wet=.6),
            objective="lower_tail", tail_prob=.2)
# Example 3: scenario prices, feasibility cap and chance constraint,
# minimax-regret criterion
library(nlrFlow)
x <- c(0,40,80,120)
yy <- cbind(dry=c(2,3,3.2,3.1), wet=c(2,4,6,7))
nl_decision(x, yy, product_price=c(250,350), input_cost=c(7,9),
            feasible=x<=80, min_yield=3, min_probability=.9,
            objective="minimax_regret")
}
