#' Simulation-based calibration for posterior algorithms
#'
#' Compare algorithms on shared prior-predictive replicates. The callback
#' contract deliberately separates generation, fitting and test quantities.
#' Uniform rank references require exchangeability with independent posterior
#' draws, independent replicates, and the same generative and fitted model.
#' @param prior Function with no arguments returning one named finite numeric parameter vector.
#' @param simulate Function of the parameter vector returning simulated data.
#' @param methods Named list of functions of (data, n_draws, seed). Each returns
#'   a list with a finite numeric matrix `draws` (exactly n_draws rows, named
#'   parameter columns), `status` ("ok" or other diagnostic status), and
#'   `dependence` ("iid", "approx_independent", "dependent", or "unknown").
#' @param n_sim Number of independent prior-predictive replicates.
#' @param n_draws Fixed number of retained posterior draws per replicate.
#' @param bins Number of rank histogram bins, at most n_draws + 1.
#' @param level Nominal central randomized rank mass and simultaneous envelope level.
#' @param seed Nonnegative integer seed. Callbacks must respect their supplied seed.
#' @param quantity Function of (theta, data) returning a fixed named finite
#'   numeric vector of test quantities; default uses parameters themselves.
#' @return An `nlr_sbc` list with attempt ledger, ranks, histogram, coverage,
#'   configuration and diagnostic screen. No automatic certification.
#' @details Randomize ties uniformly among possible ranks. Rank bins account
#'   for unequal numbers of discrete ranks. Bonferroni binomial envelopes span
#'   all prespecified methods, quantities and bins and are withheld for any
#'   method with warnings, failures or non-iid declarations. Coverage refers to
#'   the central randomized rank set, not a parameter credible interval.
#'   Successful subsets of failed runs can be biased. No automatic thinning;
#'   dependent MCMC draws must be diagnosed and processed by the caller.
#'   A lack of flagged deviations is not evidence of model adequacy or proof
#'   of algorithm correctness. See Talts et al. (2018) and Modrak et al. (2025).
#' @examples
#' prior <- function() c(A = rnorm(1))
#' sim <- function(theta) rnorm(1, theta[1], 1)
#' exact <- function(data, n_draws, seed) {
#'   list(draws = cbind(A = rnorm(n_draws, data/2, sqrt(.5))),
#'        status = "ok", dependence = "iid")
#' }
#' a <- nl_sbc(prior, sim, list(exact = exact), n_sim = 30, n_draws = 19)
#' # Discrete parameter: randomized ties are necessary.
#' p <- function() c(z = rbinom(1, 1, .4))
#' b <- nl_sbc(p, function(theta) 0, list(exact = function(data, n_draws, seed)
#'   list(draws = cbind(z = rbinom(n_draws, 1, .4)), status = "ok",
#'        dependence = "iid")), n_sim = 30, n_draws = 19)
#' # Nonlinear saturation curve with known shape and unknown amplitude.
#' g <- 1 - exp(-.3 * (1:6))
#' cfit <- function(data, n_draws, seed) {
#'   v <- 1/(1 + sum(g^2))
#'   list(draws = cbind(A = rnorm(n_draws, v*sum(g*data), sqrt(v))),
#'        status = "ok", dependence = "iid")
#' }
#' c <- nl_sbc(prior, function(theta) rnorm(6, theta[1]*g, 1),
#'   list(exact = cfit), n_sim = 30, n_draws = 19,
#'   quantity = function(theta, data) c(end = theta[1]*g[6]))
#' @export
nl_sbc <- function(prior, simulate, methods, n_sim = 200L, n_draws = 99L,
                   bins = 10L, level = .95, seed = 20260817L,
                   quantity = function(theta, data) theta) {
  .nl_count(n_sim, "n_sim", 2L); .nl_count(n_draws, "n_draws", 2L)
  .nl_count(bins, "bins", 2L); .nl_level(level)
  .nl_count(seed, "seed", 0L)
  if (bins > n_draws + 1 || n_draws >= .Machine$integer.max)
    stop("Invalid rank resolution.", call. = FALSE)
  if (!all(vapply(list(prior, simulate, quantity), is.function, logical(1))) ||
      !is.list(methods) || !length(methods) ||
      !all(vapply(methods, is.function, logical(1))) ||
      !.nl_sbc_names(names(methods), length(methods)))
    stop("Supply generation callbacks and distinct named methods.", call. = FALSE)
  nm <- names(methods); k <- length(nm)
  if (as.double(n_sim)*(1+2*k) > .Machine$integer.max)
    stop("Simulation seed plan exceeds integer range.", call. = FALSE)
  # Unique independent-stage seeds; fit callbacks cannot alter the generated data.
  plan <- .nl_with_seed(seed, matrix(sample.int(.Machine$integer.max,
    n_sim*(1+2*k)), nrow=n_sim))
  ledger <- vector("list", n_sim*k); ranks <- list(); qnames <- NULL; pnames <- NULL
  for (i in seq_len(n_sim)) {
    gen <- .nl_sbc_capture(plan[i,1], {
      theta <- prior(); .nl_sbc_vector(theta)
      data <- simulate(theta)
      truth <- quantity(theta, data); .nl_sbc_vector(truth)
      list(theta=theta, data=data, truth=truth)
    })
    if (is.null(gen$error)) {
      if (is.null(pnames)) { pnames <- names(gen$value$theta); qnames <- names(gen$value$truth) }
      if (!identical(names(gen$value$theta),pnames) || !identical(names(gen$value$truth),qnames))
        gen$error <- "Inconsistent generated parameter or quantity names."
    }
    for (j in seq_along(nm)) {
      dep <- "unknown"; status <- "generation_failed"; msg <- gen$error
      warns <- gen$warnings
      if (is.null(gen$error)) {
        z <- .nl_sbc_capture(plan[i,1+j], {
          fit <- methods[[j]](gen$value$data, n_draws, plan[i,1+j])
          .nl_sbc_draws(fit, pnames, n_draws)
          vals <- vapply(seq_len(n_draws), function(a) {
            v <- quantity(stats::setNames(as.numeric(fit$draws[a,pnames]),pnames), gen$value$data)
            .nl_sbc_vector(v)
            if (!identical(names(v),qnames)) stop("Inconsistent posterior quantity names.")
            v
          }, gen$value$truth)
          list(fit=fit, values=matrix(vals,nrow=length(qnames)))
        })
        warns <- c(warns,z$warnings); msg <- z$error; status <- "fit_failed"
        if (is.null(z$error)) {
          dep <- z$value$fit$dependence
          status <- if (identical(z$value$fit$status,"ok")) "ok" else "diagnostic_failed"
          if (status != "ok") msg <- z$value$fit$status
          rr <- .nl_with_seed(plan[i,1+k+j], lapply(seq_along(qnames),function(a) {
            d <- z$value$values[a,]; t <- gen$value$truth[a]
            l <- sum(d<t); e <- sum(d==t)
            r <- l + sample.int(e+1,1)-1L
            data.frame(replicate=i, method=nm[j], quantity=qnames[a], truth=unname(t),
              rank=r, less=l, ties=e, posterior_mean=mean(d), posterior_sd=stats::sd(d))
          }))
          # Retain available ranks even when diagnostics flag them; screen below is fail-closed.
          ranks <- c(ranks,rr)
        }
      }
      ledger[[(i-1)*k+j]] <- data.frame(replicate=i,method=nm[j],
        generation_seed=plan[i,1],fit_seed=plan[i,1+j],rank_seed=plan[i,1+k+j],
        status=status,dependence=dep,message=if(is.null(msg)) "" else msg,
        warnings=paste(warns,collapse=" | "), stringsAsFactors=FALSE)
    }
  }
  ledger <- do.call(rbind,ledger)
  ranks <- if(length(ranks)) do.call(rbind,ranks) else data.frame(
    replicate=integer(),method=character(),quantity=character(),truth=numeric(),
    rank=integer(),less=integer(),ties=integer(),posterior_mean=numeric(),posterior_sd=numeric())
  out <- .nl_sbc_summary(ranks,ledger,nm,qnames,n_sim,n_draws,bins,level)
  structure(c(list(attempts=ledger,ranks=ranks,config=list(n_sim=n_sim,n_draws=n_draws,
    bins=bins,level=level,seed=seed,quantity_names=qnames),
    scope="prior-predictive algorithm calibration; callback declarations unverified"),out),class="nlr_sbc")
}

.nl_sbc_names <- function(x,n) !is.null(x) && length(x)==n && !anyNA(x) && all(nzchar(x)) && !anyDuplicated(x)
.nl_sbc_vector <- function(x) {
  if (!is.numeric(x) || is.complex(x) || !is.null(dim(x)) || !length(x) || any(!is.finite(x)) ||
      !.nl_sbc_names(names(x),length(x))) stop("Expected a finite named numeric vector.")
}
.nl_sbc_capture <- function(seed,expr) {
  w <- character(); err <- NULL
  val <- tryCatch(withCallingHandlers(.nl_with_seed(seed,expr),warning=function(cnd) {
    w <<- c(w,conditionMessage(cnd)); invokeRestart("muffleWarning")
  }),error=function(e) {err <<- conditionMessage(e); NULL})
  list(value=val,error=err,warnings=w)
}
.nl_sbc_draws <- function(fit,pnames,n_draws) {
  if (!is.list(fit) || !is.matrix(fit$draws) || !is.numeric(fit$draws) || is.complex(fit$draws) ||
      nrow(fit$draws)!=n_draws || any(!is.finite(fit$draws)) ||
      !.nl_sbc_names(colnames(fit$draws),ncol(fit$draws)) ||
      !setequal(colnames(fit$draws),pnames) ||
      !is.character(fit$status) || length(fit$status)!=1 || is.na(fit$status) || !nzchar(fit$status) ||
      !is.character(fit$dependence) || length(fit$dependence)!=1 ||
      !fit$dependence %in% c("iid","approx_independent","dependent","unknown"))
    stop("Invalid posterior callback contract (draw count, names, status or dependence).")
}
.nl_sbc_summary <- function(ranks,ledger,nm,qnames,n_sim,M,B,level) {
  # Integer rank bins with exact null mass, even when B does not divide M+1.
  bin <- function(r) 1L+floor(as.double(r)*B/(M+1))
  prob <- tabulate(bin(0:M),nbins=B)/(M+1)
  tail <- floor((1-level)*(M+1)/2)
  null_mass <- (M+1-2*tail)/(M+1)
  alpha <- (1-level)/(2*B*length(nm)*max(1,length(qnames)))
  hist <- list(); cov <- list(); screen <- list()
  for (m in nm) {
    led <- ledger[ledger$method==m,,drop=FALSE]
    eligible <- all(led$status=="ok" & led$dependence=="iid" & led$warnings=="") && length(qnames)>0
    flag <- FALSE
    for (q in qnames) {
      rr <- ranks[ranks$method==m & ranks$quantity==q,,drop=FALSE]; n <- nrow(rr)
      obs <- tabulate(bin(rr$rank),nbins=B)
      lo <- hi <- rep(NA_real_,B)
      if(eligible && n==n_sim) {
        lo <- stats::qbinom(alpha,n,prob); hi <- stats::qbinom(1-alpha,n,prob)
        flag <- flag || any(obs<lo | obs>hi)
      }
      hist[[length(hist)+1L]] <- data.frame(method=m,quantity=q,bin=seq_len(B),
        observed=obs,null_probability=prob,expected=n*prob,lower=lo,upper=hi,n=n)
      hits <- sum(rr$rank>=tail & rr$rank<=M-tail)
      ci <- if(eligible && n==n_sim) stats::binom.test(hits,n,conf.level=level)$conf.int else c(NA_real_,NA_real_)
      cov[[length(cov)+1L]] <- data.frame(method=m,quantity=q,n=n,covered=hits,
        rank_coverage=if(n) hits/n else NA_real_,null_mass=null_mass,lower=ci[1],upper=ci[2],
        bias=if(n) mean(rr$posterior_mean-rr$truth) else NA_real_,
        rmse=if(n) sqrt(mean((rr$posterior_mean-rr$truth)^2)) else NA_real_)
    }
    screen[[length(screen)+1L]] <- data.frame(method=m,attempted=n_sim,
      ok=sum(led$status=="ok"),failed=sum(led$status!="ok"),warning_attempts=sum(led$warnings!=""),
      iid_declared=all(led$dependence=="iid"),
      status=if(!eligible) "incomplete_or_dependent" else if(flag) "rank_deviation" else "no_rank_deviation_flag")
  }
  list(histogram=if(length(hist)) do.call(rbind,hist) else data.frame(),
       coverage=if(length(cov)) do.call(rbind,cov) else data.frame(),screen=do.call(rbind,screen))
}

#' @rdname nl_sbc
#' @param x SBC result.
#' @param method Method name to plot.
#' @param ... Additional arguments to barplot.
#' @export
plot.nlr_sbc <- function(x, method, quantity, ...) {
  if (missing(method) || missing(quantity)) stop("Specify method and quantity.")
  h <- x$histogram
  if (!nrow(h)) stop("No available ranks.")
  h <- h[h$method==method & h$quantity==quantity,,drop=FALSE]
  if (!nrow(h)) stop("Unknown method or quantity.")
  top <- max(c(1,h$observed,h$expected,h$upper),na.rm=TRUE)
  at <- graphics::barplot(h$observed,names.arg=h$bin,ylim=c(0,top*1.05),
    xlab="Rank bin",ylab="Replicates",main=paste(method,quantity),...)
  graphics::points(at,h$expected,pch=19)
  if(all(is.finite(h$lower))) graphics::segments(at,h$lower,at,h$upper,lwd=2)
  invisible(h)
}
