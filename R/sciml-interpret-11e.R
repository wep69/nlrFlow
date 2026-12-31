#' Interpret sampled SciML trajectories and derivative contributions
#'
#' @param object Executed nlr_ude, nlr_neural_ode or nlr_pinn result.
#' @param seed_fits Optional list of additional fits of the same class with
#'   identical input data and configuration except distinct seeds.
#' @param atol Nonnegative absolute tolerance for decomposition alignment.
#' @param rtol Nonnegative relative tolerance for decomposition alignment.
#' @return A list of class `nlr_sciml_interpretation`. List of series-specific metrics, UDE contribution summaries, sampled
#'   values, seed comparisons and native diagnostics, with scope limitations.
#' @details Derivative contributions are evaluated on the fitted hybrid path,
#'   not on counterfactual paths. Integrals use trapezoids of sampled signed or
#'   absolute values, within each partition, without crossing partition boundaries.
#'   Zero total magnitude or single-time partitions yield undefined fractions.
#'   Seed comparisons are descriptive, not uncertainty estimates; environment
#'   equivalence is not certified. PINN residual metrics retain native units.
#' @references
#' Chen, R. T. Q., Rubanova, Y., Bettencourt, J. and Duvenaud, D. K. (2018).
#' Neural ordinary differential equations. \emph{Advances in Neural
#' Information Processing Systems}, 31, 6572--6583.
#'
#' Rackauckas, C. et al. (2020). Universal differential equations for
#' scientific machine learning. arXiv:2001.04385.
#'
#' Raissi, M., Perdikaris, P. and Karniadakis, G. E. (2019).
#' Physics-informed neural networks: A deep learning framework for solving
#' forward and inverse problems involving nonlinear partial differential
#' equations. \emph{Journal of Computational Physics}, 378, 686--707.
#' \doi{10.1016/j.jcp.2018.10.045}
#' @examples
#' # Example 1: synthetic UDE derivative decomposition, including cancellation
#' library(nlrFlow)
#' p <- data.frame(time = c(0, 1, 4), y_observed = 1:3, y_predicted = 1:3)
#' d <- data.frame(time = p$time, state = "y", observed = 1:3, fitted = 1:3,
#'                 known = c(2, 2, 2), neural = c(-1, -1, -1),
#'                 total = c(1, 1, 1))
#' nl_sciml_interpret(structure(list(states = "y", predictions = p,
#'                                   decomposition = d), class = "nlr_ude"))
#' # Example 2: synthetic Neural ODE, prediction fit only
#' library(nlrFlow)
#' p <- data.frame(time = c(0, 1, 4), y_observed = c(1, 2, 3),
#'                 y_predicted = c(1.1, 1.9, 3.2))
#' nl_sciml_interpret(structure(list(states = "y", predictions = p),
#'                              class = "nlr_neural_ode"))
#' # Example 3: synthetic Richards PINN, depths kept separate
#' library(nlrFlow)
#' q <- data.frame(time = rep(0:2, 2), depth = rep(c(10, 30), each = 3),
#'                 observed = .25,
#'                 predicted = c(.24, .25, .26, .21, .22, .23))
#' nl_sciml_interpret(structure(list(response = "theta", predictions = q),
#'                              class = "nlr_pinn"))
#' @export
nl_sciml_interpret <- function(object,seed_fits=NULL,atol=1e-8,rtol=1e-6) {
  scalar_tol <- function(x) is.numeric(x)&&length(x)==1L&&is.finite(x)&&x>=0
  if(!scalar_tol(atol)||!scalar_tol(rtol)||rtol>=1)
    stop("Require finite atol >= 0 and 0 <= rtol < 1.",call.=FALSE)
  close <- function(x,y) all(abs(x-y)<=atol+rtol*pmax(abs(x),abs(y)))
  numeric_columns <- function(d,nm) {
    if(!is.data.frame(d)||!nrow(d)||anyDuplicated(names(d))||!all(nm %in% names(d))||
       !all(vapply(d[nm],function(x) is.numeric(x)&&is.null(dim(x))&&all(is.finite(x)),logical(1))))
      stop("Missing, duplicated or nonfinite numeric SciML output columns.",call.=FALSE)
  }
  pack <- function(z) {
    if(inherits(z,"nlr_sciml_spec")||!inherits(z,c("nlr_ude","nlr_neural_ode","nlr_pinn")))
      stop("Require an executed supported SciML result, not a dry-run specification.",call.=FALSE)
    p <- z$predictions; numeric_columns(p,"time")
    ude <- inherits(z,"nlr_ude"); pinn <- inherits(z,"nlr_pinn")
    if(pinn&&"depth" %in% names(p)) {
      numeric_columns(p,c("depth","observed","predicted"))
      if(anyDuplicated(p[c("time","depth")])) stop("Duplicate time/depth keys.",call.=FALSE)
      depths <- sort(unique(p$depth))
      out <- do.call(rbind,lapply(seq_along(depths),function(i) {
        q <- p[p$depth==depths[i],,drop=FALSE]; q <- q[order(q$time),,drop=FALSE]
        data.frame(series=paste0("depth_",i),depth=depths[i],time=q$time,partition="in_sample",
          observed=q$observed,predicted=q$predicted,mechanistic=NA_real_)
      }))
    } else {
      states <- if(pinn) z$response else z$states
      if(!is.character(states)||!length(states)||anyNA(states)||any(!nzchar(states))||anyDuplicated(states))
        stop("Require distinct state names.",call.=FALSE)
      if(anyDuplicated(p$time)||is.unsorted(p$time,strictly=TRUE)) stop("Require strictly increasing prediction times.",call.=FALSE)
      n <- z$spec$config$training_n
      if(is.null(n)) n <- nrow(p)
      if(!is.numeric(n)||length(n)!=1L||!is.finite(n)||n!=floor(n)||n<1||n>nrow(p))
        stop("Invalid training_n.",call.=FALSE)
      part <- if(n==nrow(p)) rep("in_sample",n) else ifelse(seq_len(nrow(p))<=n,"training","holdout")
      out <- do.call(rbind,lapply(states,function(st) {
        obs <- paste0(st,"_observed"); pred <- paste0(st,"_predicted"); base <- paste0(st,"_mechanistic")
        numeric_columns(p,c(obs,pred)); has_base <- ude&&base %in% names(p)
        if(has_base) numeric_columns(p,base)
        data.frame(series=st,depth=NA_real_,time=p$time,partition=part,observed=p[[obs]],predicted=p[[pred]],
          mechanistic=if(has_base) p[[base]] else NA_real_)
      }))
    }
    rownames(out) <- NULL
    if(ude) {
      d <- z$decomposition; numeric_columns(d,c("time","observed","fitted","known","neural","total"))
      if(!"state" %in% names(d)||!is.character(d$state)||anyNA(d$state)||anyDuplicated(d[c("state","time")])||
         nrow(d)!=nrow(out)||!setequal(as.character(d$state),unique(out$series)))
        stop("Invalid UDE decomposition keys.",call.=FALSE)
      aligned <- do.call(rbind,lapply(unique(out$series),function(st) {
        a <- d[d$state==st,,drop=FALSE]; a <- a[order(a$time),,drop=FALSE]
        b <- out[out$series==st,,drop=FALSE]
        if(!identical(as.numeric(a$time),as.numeric(b$time))||!close(a$observed,b$observed)||!close(a$fitted,b$predicted))
          stop("UDE decomposition does not align with predictions.",call.=FALSE)
        a
      }))
      total <- aligned$known+aligned$neural
      if(any(!is.finite(total))||!close(total,aligned$total)) stop("UDE derivative closure failed.",call.=FALSE)
      out$known <- aligned$known; out$neural <- aligned$neural; out$total <- total
    }
    out
  }
  trap <- function(t,x) if(length(t)<2L) NA_real_ else sum(diff(t)*(utils::head(x,-1)/2+utils::tail(x,-1)/2))
  rmse <- function(x) sqrt(mean(x^2))
  groups <- function(p) split(seq_len(nrow(p)),interaction(p$series,p$partition,drop=TRUE))
  key <- function(q) data.frame(series=q$series[1],depth=q$depth[1],partition=q$partition[1],n=nrow(q),duration=diff(range(q$time)))
  p <- pack(object); ix <- groups(p)
  metrics <- do.call(rbind,lapply(ix,function(i) {
    q <- p[i,,drop=FALSE]; e <- q$predicted-q$observed
    base <- if(all(is.finite(q$mechanistic))) rmse(q$mechanistic-q$observed) else NA_real_
    cbind(key(q),RMSE=rmse(e),MAE=mean(abs(e)),bias=mean(e),mechanistic_RMSE=base,
          RMSE_gain=base-rmse(e))
  }))
  contributions <- if(inherits(object,"nlr_ude")) do.call(rbind,lapply(ix,function(i) {
    q <- p[i,,drop=FALSE]; t <- q$time
    k <- trap(t,abs(q$known)); n <- trap(t,abs(q$neural)); tot <- trap(t,abs(q$total)); mag <- k+n
    if(is.infinite(mag)) stop("Nonfinite total magnitude; rescale states or time.",call.=FALSE)
    frac <- if(is.finite(mag)&&mag>0) n/mag else NA_real_
    cancel <- if(is.finite(mag)&&mag>0) max(0,min(1,1-tot/mag)) else NA_real_
    cbind(key(q),known_integral=trap(t,q$known),neural_integral=trap(t,q$neural),
      total_integral=trap(t,q$total),abs_known_integral=k,abs_neural_integral=n,
      abs_total_integral=tot,neural_fraction=frac,cancellation_fraction=cancel)
  })) else NULL
  stability <- NULL
  if(!is.null(seed_fits)) {
    if(!is.list(seed_fits)||!length(seed_fits)) stop("seed_fits must be a nonempty list.",call.=FALSE)
    config <- object$spec$config; base_seed <- config$seed
    seed_ok <- function(x) is.numeric(x)&&length(x)==1L&&is.finite(x)&&x>=0&&x==floor(x)
    if(is.null(config)||!seed_ok(base_seed)||is.null(object$data)) stop("Seed comparison requires saved configuration, seed and input data.",call.=FALSE)
    config$seed <- NULL; seen <- base_seed
    stability <- do.call(rbind,lapply(seed_fits,function(z) {
      cfg <- z$spec$config; s <- cfg$seed; cfg$seed <- NULL
      if(!seed_ok(s)||s %in% seen||!identical(class(z),class(object))||!identical(config,cfg)||!identical(object$data,z$data))
        stop("Seed fits must have distinct seeds and identical class, configuration and data.",call.=FALSE)
      seen <<- c(seen,s); a <- pack(z)
      cols <- c("series","depth","time","partition","observed")
      if(!identical(p[cols],a[cols])) stop("Seed prediction identities differ.",call.=FALSE)
      do.call(rbind,lapply(ix,function(i) cbind(key(p[i,,drop=FALSE]),reference_seed=base_seed,seed=s,
        prediction_RMS_difference=rmse(a$predicted[i]-p$predicted[i]),
        neural_RMS_difference=if(inherits(object,"nlr_ude")) rmse(a$neural[i]-p$neural[i]) else NA_real_)))
    }))
  }
  for(tab in list(metrics,contributions,stability)) if(!is.null(tab)&&any(vapply(tab,function(x) is.numeric(x)&&any(is.infinite(x)|is.nan(x)),logical(1))))
    stop("Nonfinite derived summaries; rescale states or time.",call.=FALSE)
  structure(list(metrics=metrics,contributions=contributions,sampled=p,seed_comparisons=stability,
    native_diagnostics=object$diagnostics,optimizer_status=object$optimizer_status,
    limitations=c("Descriptive sampled-grid summaries, not causal effects or uncertainty intervals.",
      "UDE contributions are derivatives along the hybrid path, not independent mechanism-only trajectories.",
      "Trapezoids of sampled magnitudes; no between-sample sign or conservation guarantee; no cross-partition interval.",
      "Seed comparisons are conditional on saved data/configuration; runtime environment and actual seed use not certified.",
      "PINN native metrics retain their separate units; small residuals do not certify solution accuracy.")), class=c("nlr_sciml_interpretation","list"))
}
