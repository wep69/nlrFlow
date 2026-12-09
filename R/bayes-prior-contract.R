# 08A: prior provenance and scalar change-of-measure reference.
.nl_bayes_prior_input <- function(prior, require_prior, dots) {
  if (!is.logical(require_prior) || length(require_prior)!=1L || is.na(require_prior))
    stop("require_prior must be a nonmissing scalar logical.", call.=FALSE)
  if (!is.null(prior) && !inherits(prior,"brmsprior"))
    stop("prior must be NULL or a brmsprior object.", call.=FALSE)
  explicit <- !is.null(prior) && nrow(prior)>0L && "prior" %in% names(prior) &&
    any(!is.na(prior$prior) & nzchar(trimws(prior$prior)))
  if (require_prior && !explicit) stop("Explicit priors are required for nonlinear Bayesian fitting.",call.=FALSE)
  nm <- names(dots)
  if(length(dots) && (is.null(nm) || anyNA(nm) || any(!nzchar(nm)) || anyDuplicated(nm)))
    stop("Name every additional brms argument uniquely.",call.=FALSE)
  # Do not permit partial names for controls that determine inference identity.
  protected <- c("sample_prior","fit","file","empty","algorithm")
  if(any(vapply(nm,function(x) any(startsWith(protected,x) & protected!=x) && !x %in% c("file_refit","file_compress"),logical(1))))
    stop("Use full names for brms sampling and reuse controls.",call.=FALSE)
  mode <- if(is.null(dots[["sample_prior"]])) "no" else dots[["sample_prior"]]
  if(!is.character(mode) || length(mode)!=1L || is.na(mode) || !mode %in% c("no","yes","only"))
    stop("sample_prior must be 'no', 'yes', or 'only'.",call.=FALSE)
  if(identical(mode,"only")) stop("Prior-only draws are not posterior fits; use brms::brm(sample_prior='only') directly.",call.=FALSE)
  if(!is.null(dots[["fit"]]) || !is.null(dots[["file"]]) || isTRUE(dots[["empty"]]))
    stop("Cached, reused or empty brms fits are outside the audited nl_bayes contract; call brms directly.",call.=FALSE)
  list(explicit=explicit,sample_prior=mode)
}

.nl_bayes_prior_table <- function(x) {
  fields <- c("prior","class","coef","group","resp","dpar","nlpar","lb","ub","source")
  if(!is.data.frame(x) || !nrow(x) || !all(c("prior","class","coef","nlpar","source") %in% names(x)))
    stop("Native prior table unavailable or incompatible.",call.=FALSE)
  tab <- as.data.frame(x,stringsAsFactors=FALSE)
  # Empty entries may be class-level placeholders; do not equate every blank to an improper prior.
  density <- trimws(as.character(tab$prior))
  flat <- which(!is.na(density) & density %in% c("(flat)","flat"))
  blank <- which(is.na(density) | !nzchar(density))
  list(table=tab,missing_fields=setdiff(fields,names(tab)),flat_label_rows=flat,blank_rows=blank,
       proper_joint_prior="not established",scale="native model coefficient coordinates")
}

# A scalar continuous reference, NOT applied to native Stan or RTMB densities.
# The target is theta=g(z); log Jacobian is log|d theta/dz|.
.nl_bayes_map <- function(z, type=c("identity","positive","bounded"), lower=0, upper=1) {
  type <- match.arg(type)
  if(!is.numeric(z) || !length(z) || any(!is.finite(z))) stop("Finite numeric coordinates required.",call.=FALSE)
  if(type=="identity") return(list(theta=z,log_jacobian=rep(0,length(z))))
  if(type=="positive") {
    theta <- exp(z)
    if(any(!is.finite(theta) | theta<=0)) stop("Positive map outside representable interior.",call.=FALSE)
    return(list(theta=theta,log_jacobian=z))
  }
  if(!is.numeric(lower)||length(lower)!=1L||!is.finite(lower)||!is.numeric(upper)||length(upper)!=1L||!is.finite(upper)||upper<=lower||!is.finite(upper-lower))
    stop("Finite ordered scalar bounds required.",call.=FALSE)
  theta <- lower+(upper-lower)*stats::plogis(z)
  if(any(theta<=lower | theta>=upper)) stop("Bounded map outside representable interior.",call.=FALSE)
  list(theta=theta,log_jacobian=log(upper-lower)+stats::plogis(z,log.p=TRUE)+stats::plogis(z,lower.tail=FALSE,log.p=TRUE))
}

.nl_bayes_pullback <- function(z, log_density, type=c("identity","positive","bounded"), lower=0,upper=1) {
  if(!is.function(log_density)) stop("Supply a vectorized log density on the physical scale.",call.=FALSE)
  m <- .nl_bayes_map(z,match.arg(type),lower,upper)
  ld <- log_density(m$theta)
  if(!is.numeric(ld)||length(ld)!=length(z)||anyNA(ld)||any(ld==Inf)) stop("Invalid physical log density.",call.=FALSE)
  ld+m$log_jacobian
}
