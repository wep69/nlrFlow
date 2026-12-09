# 07A: dedicated plug-in GNLS inference. Never routes through NLS resampling.
.nl_gnls_sample <- function(object,ans) {
  d <- object$data; f <- object$fit; sp <- object$fit_spec
  if(is.null(sp)||!is.null(object$metadata$engine_adapter)||!inherits(f,"gnls")||
     !is.null(sp$args$subset)||!is.null(sp$args$naPattern)||!is.null(f$na.action)||
     !isTRUE(ans$n_used==nrow(d))||anyDuplicated(names(d))||anyDuplicated(rownames(d))) return(ans)
  if(!inherits(object$formula,"formula")||!is.symbol(object$formula[[2L]])) return(ans)
  response <- as.character(object$formula[[2L]])
  if(!response%in%names(d)||!is.numeric(d[[response]])) return(ans)
  y <- d[[response]]; fv <- f$fitted; r <- f$residuals; sd <- attr(r,"std")
  if(!identical(names(fv),rownames(d))||!identical(names(r),rownames(d))||
     !is.numeric(sd)||length(sd)!=nrow(d)||any(!is.finite(sd)|sd<=0)) return(ans)
  pred <- tryCatch(stats::predict(f,newdata=d),error=function(e) NULL)
  if(!.nl_equal_numeric(as.numeric(fv),as.numeric(pred))||!.nl_equal_numeric(y-as.numeric(fv),as.numeric(r))) return(ans)
  ans$status <- "full_input_gnls"
  ans$reason <- "native named fitted and residual rows, response, prediction and residual scale agree"
  ans$used_rows <- seq_len(nrow(d)); ans$excluded_rows <- integer()
  ans$rows <- data.frame(input_row=ans$used_rows,row_id=rownames(d),response=y,
    fitted=as.numeric(fv),residual=as.numeric(r),residual_sd=as.numeric(sd),
    pearson=as.numeric(r)/as.numeric(sd),stringsAsFactors=FALSE)
  structures <- lapply(f$modelStruct,function(x) list(class=class(x),
    coefficients=stats::coef(x,unconstrained=FALSE),formula=deparse(stats::formula(x))))
  ans$native_sha256 <- digest::digest(list(f$coefficients,f$varBeta,f$sigma,f$logLik,
    structures,as.character(f$groups)),algo="sha256",serialize=TRUE)
  ans
}

# Only simple, explicit single grouping/time columns. No implicit observation order.
.nl_gnls_blocks <- function(cs,d,groups=NULL) {
  n <- nrow(d)
  if(is.null(cs)) return(list(indices=list(seq_len(n)),correlation="independent",parameter=NULL,time=NULL,group=NULL))
  kind <- class(cs)[1L]
  if(!kind%in%c("corAR1","corCAR1","corCompSymm")) stop("Unsupported GNLS correlation class.",call.=FALSE)
  rhs <- stats::formula(cs)[[2L]]; group <- NULL
  if(is.call(rhs)&&identical(rhs[[1L]],as.name("|"))&&length(rhs)==3L) {
    if(!is.symbol(rhs[[3L]])) stop("GNLS requires one explicit grouping column.",call.=FALSE)
    group <- as.character(rhs[[3L]]); rhs <- rhs[[2L]]
    if(!group%in%names(d)) stop("Missing GNLS group column.",call.=FALSE)
    g <- as.character(d[[group]])
    if(anyNA(g)||any(!nzchar(g))||!identical(g,as.character(groups))) stop("Native GNLS groups do not align.",call.=FALSE)
    idx <- split(seq_len(n),g,drop=TRUE)
  } else {
    if(!is.null(groups)) stop("Unexpected native GNLS grouping.",call.=FALSE)
    idx <- list(all=seq_len(n))
  }
  time <- NULL
  if(kind!="corCompSymm") {
    if(!is.symbol(rhs)) stop("GNLS AR correlation requires an explicit time column.",call.=FALSE)
    time <- as.character(rhs)
    if(!time%in%names(d)||!is.numeric(d[[time]])||any(!is.finite(d[[time]]))) stop("Invalid GNLS time column.",call.=FALSE)
    if(kind=="corAR1"&&any(d[[time]]!=floor(d[[time]]))) stop("AR1 requires integer time; use CAR1 for continuous time.",call.=FALSE)
    idx <- lapply(idx,function(i) {t <- d[[time]][i]; if(anyDuplicated(t)) stop("Duplicate time within GNLS group.",call.=FALSE); i[order(t)]})
  } else if(!identical(rhs,1)&&!identical(rhs,1L)) stop("GNLS compound symmetry requires ~1 or ~1 | group.",call.=FALSE)
  rho <- unname(stats::coef(cs,unconstrained=FALSE))
  if(length(rho)!=1L||!is.finite(rho)||abs(rho)>=1-1e-6||
     (kind=="corCAR1"&&rho<=1e-6)) stop("Correlation at or near a boundary.",call.=FALSE)
  if(kind=="corCompSymm"&&any(vapply(idx,function(i) length(i)>1L&&rho<=-1/(length(i)-1)+1e-6,logical(1)))) stop("Compound symmetry near singularity.",call.=FALSE)
  if(any(lengths(idx)>2000L)) stop("GNLS correlation block exceeds 2000 rows.",call.=FALSE)
  list(indices=idx,correlation=kind,parameter=rho,time=time,group=group)
}
.nl_gnls_whiten <- function(J,r,sd,blocks,d) {
  A <- J/sd; z <- r/sd; logdet_half <- sum(log(sd))
  if(blocks$correlation!="independent") for(i in blocks$indices) {
    rho <- blocks$parameter
    C <- if(blocks$correlation=="corCompSymm") {
      M <- matrix(rho,length(i),length(i)); diag(M) <- 1; M
    } else rho^abs(outer(d[[blocks$time]][i],d[[blocks$time]][i],"-"))
    U <- chol(C); logdet_half <- logdet_half+sum(log(diag(U)))
    A[i,] <- forwardsolve(t(U),A[i,,drop=FALSE]); z[i] <- as.numeric(forwardsolve(t(U),z[i]))
  }
  list(J=A,z=z,logdet_half=logdet_half)
}
.nl_gnls_report <- function(object,type="model",cluster=NULL) {
  .nl_validate_nlrfit(object); .nl_require_design_adapter(object)
  if(type!="model"||!is.null(cluster)) stop("GNLS supports only plug-in model covariance; HC/CR need a dedicated score adapter.",call.=FALSE)
  s <- object$provenance$sample; f <- object$fit; d <- object$data; b <- .nl_coef(object)
  if(!identical(s$status,"full_input_gnls")||!identical(object$engine,"gnls")) stop("GNLS requires verified complete estimation rows; refit explicitly selected data.",call.=FALSE)
  if(length(object$backend_record$warnings)||isTRUE(object$fit_spec$args$control$returnObject)) stop("GNLS warning or returnObject=TRUE prevents this inference contract.",call.=FALSE)
  .nl_finite_vector(b,"GNLS coefficients",named=TRUE)
  # Parameter regressions require a separate design-matrix derivative adapter.
  pp <- object$fit_spec$args$params
  if(!is.list(pp)||!length(pp)||!all(vapply(pp,function(x) inherits(x,"formula")&&length(x)==3L&&is.symbol(x[[2L]])&&
      (identical(x[[3L]],1)||identical(x[[3L]],1L)),logical(1)))||
     !setequal(vapply(pp,function(x) as.character(x[[2L]]),character(1)),names(b))) stop("GNLS inference currently requires constant mean parameters.",call.=FALSE)
  if(length(setdiff(all.vars(object$formula),c(names(d),names(b))))) stop("GNLS external variable bindings are not supported.",call.=FALSE)
  registered <- .nl_covariance_bounds(object,b,d)
  if(!.nl_equal_numeric(as.numeric(.nl_rhs_eval(object$formula,d,b)),s$rows$fitted)) stop("GNLS mean formula does not agree with fitted values.",call.=FALSE)
  v <- f$modelStruct$varStruct; cs <- f$modelStruct$corStruct
  vk <- if(is.null(v)) "constant" else class(v)[1L]
  if(!vk%in%c("constant","varFixed","varPower","varExp","varIdent","varConstPower")) stop("Unsupported GNLS variance class.",call.=FALSE)
  if(!is.finite(f$sigma)||f$sigma<=0) stop("Invalid GNLS residual scale.",call.=FALSE)
  blocks <- .nl_gnls_blocks(cs,d,f$groups)
  J <- if(registered) .nl_registered_jacobian(object$model,d[[object$metadata$model_predictor]],b) else .nl_local_jacobian(object$formula,d,b,1e-6)
  J <- J[,names(b),drop=FALSE]
  white <- .nl_gnls_whiten(J,s$rows$residual,s$rows$residual_sd,blocks,d)
  g <- .nl_covariance_geometry(white$J,white$z)
  if(g$stationarity>0.01) stop("GNLS mean score is not sufficiently stationary.",call.=FALSE)
  native <- stats::vcov(f)
  if(!is.matrix(native)||any(!is.finite(native))||!setequal(rownames(native),names(b))||!setequal(colnames(native),names(b))) stop("Invalid native GNLS covariance.",call.=FALSE)
  native <- native[names(b),names(b),drop=FALSE]; V <- tcrossprod(g$A); dimnames(V) <- list(names(b),names(b))
  norm <- tcrossprod(sqrt(diag(V)))
  if(any(!is.finite(norm)|norm<=0)||max(abs((native-V)/norm))>0.005) stop("Native GNLS covariance disagrees with whitened mean geometry.",call.=FALSE)
  # Compare the reconstructed Gaussian ML likelihood, not the order of native
  # normalized residuals (the native correlation factor uses grouped order).
  fixed <- isTRUE(attr(f$modelStruct,"fixedSigma"))
  rss <- sum(white$z^2); n <- nrow(d)
  if(!fixed && abs(rss-(n-length(b)))/n>0.005) stop("GNLS residual scale does not agree with reconstructed correlation.",call.=FALSE)
  ll <- if(fixed) -n/2*log(2*pi)-white$logdet_half-rss/2 else
    -n/2*(log(2*pi)+1+log(rss/n))-white$logdet_half
  native_ll <- as.numeric(stats::logLik(f))
  if(length(native_ll)!=1L||!is.finite(native_ll)||abs(ll-native_ll)/n>0.005) stop("Native GNLS likelihood disagrees with reconstructed covariance.",call.=FALSE)
  list(matrix=V,type="model",engine="gnls",estimand="constant mean parameters; estimated residual covariance treated as plug-in",
       n=g$n,p=g$p,reference_df=g$df,residual_df=g$df,rank=g$rank,condition_number=g$condition_number,
       scaled_score=g$stationarity,variance_class=vk,variance_parameters=if(is.null(v)) NULL else stats::coef(v,unconstrained=FALSE),
       correlation=blocks$correlation,correlation_parameter=blocks$parameter,groups=blocks$group,time=blocks$time,
       residual_sd=s$rows$residual_sd,normalized=white$z,blocks=blocks$indices,row_map=s$rows,
       native_covariance_relative_error=max(abs((native-V)/norm)),logLik_reconstructed=ll,logLik_native=native_ll,
       fit_id=object$provenance$fit_id,execution_evidence="warning-free native return and local mean-score/covariance checks; variance optimizer not independently certified",
       scientific_validation="not_established")
}
.nl_gnls_diagnose <- function(object,lag) {
  .nl_count(lag,"lag",1L); cv <- .nl_gnls_report(object); r <- cv$row_map$residual; f <- cv$row_map$fitted; z <- cv$normalized
  ac <- if(is.null(cv$time)) list() else lapply(cv$blocks,function(i) {
    t <- object$data[[cv$time]][i]
    if(length(i)<4L||!isTRUE(all.equal(diff(t),rep(diff(t)[1L],length(t)-1L)))) return(numeric())
    as.numeric(stats::acf(z[i],plot=FALSE,lag.max=min(lag,length(i)-1L))$acf[-1])
  })
  structure(list(residuals=r,fitted=f,row_map=cv$row_map,residual_type="raw response; normalized diagnostics in separate field",
    standardized=cv$row_map$pearson,normalized=z,rmse=sqrt(mean(r^2)),mean_residual=mean(r),
    normal_score_correlation=stats::cor(sort(z),stats::qnorm(stats::ppoints(length(z)))),
    residual_fitted_correlation=stats::cor(r,f),variance_log_slope=NA_real_,acf=numeric(),acf_by_group=ac,
    gnls=cv,warnings="ACF only within explicitly timed, equally spaced groups; plug-in covariance, not a formal model adequacy test."),class="nlrdiag")
}
