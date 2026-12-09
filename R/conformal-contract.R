# 09B: exchangeable-unit split conformal contracts.
.nl_conformal_labels <- function(data, column) {
  if(!is.character(column)||length(column)!=1L||is.na(column)||!column %in% names(data))
    stop("Identifier must name a column in the data.",call.=FALSE)
  z <- data[[column]]
  if(!is.atomic(z)||!is.null(dim(z))||length(z)!=nrow(data)||anyNA(z)||
     (is.numeric(z)&&any(!is.finite(z)))||any(!nzchar(trimws(as.character(z)))))
    stop("Identifiers must be complete, finite and nonblank.",call.=FALSE)
  as.character(z)
}
.nl_conformal_predict <- function(fit,data) {
  response <- .nl_response_name(fit$formula)
  if(response %in% all.vars(fit$formula[[3L]])) stop("Response on RHS is not permitted in conformal prediction.",call.=FALSE)
  .nl_validation_predict(fit,data[,setdiff(names(data),response),drop=FALSE])
}
.nl_conformal_scale <- function(data,scale,response) {
  if(is.null(scale)) return(rep(1,nrow(data)))
  if(!is.character(scale)||length(scale)!=1L||is.na(scale)||scale==response||!scale %in% names(data))
    stop("scale must name a prespecified positive predictor-only scale column, not the response.",call.=FALSE)
  s <- data[[scale]]
  if(!is.numeric(s)||!is.null(dim(s))||length(s)!=nrow(data)||any(!is.finite(s)|s<=0))
    stop("Scale values must be finite and positive.",call.=FALSE)
  as.numeric(s)
}
.nl_conformal_group_scores <- function(row_scores,id,target,seed) {
  if(!is.numeric(row_scores)||!is.null(dim(row_scores))||!is.atomic(id)||!is.null(dim(id))||
     length(row_scores)!=length(id)||!length(id)||anyNA(id)||
     (is.numeric(id)&&any(!is.finite(id)))||any(!nzchar(trimws(as.character(id))))||
     any(!is.finite(row_scores)|row_scores<0))
    stop("Invalid group calibration scores or identifiers.",call.=FALSE)
  if(!is.character(target)||length(target)!=1L||is.na(target)||!target %in% c("joint","random_row"))
    stop("Invalid group calibration target.",call.=FALSE)
  rows <- split(seq_along(id),as.character(id))
  chosen <- if(target=="random_row") .nl_with_seed(seed,vapply(rows,function(j) j[sample.int(length(j),1L)],integer(1))) else NULL
  scores <- if(is.null(chosen)) vapply(rows,function(j) max(row_scores[j]),numeric(1)) else stats::setNames(row_scores[chosen],names(chosen))
  list(scores=scores,chosen=chosen,sizes=lengths(rows))
}
.nl_conformal_interval <- function(pred,q,scale) {
  if(!is.numeric(pred)||!is.null(dim(pred))||!length(pred)||any(!is.finite(pred))||
     !is.numeric(scale)||!is.null(dim(scale))||length(scale)!=length(pred)||any(!is.finite(scale)|scale<=0)||
     !is.numeric(q)||!is.null(dim(q))||!length(q)||!length(q) %in% c(1L,length(pred))||anyNA(q)||any(q<0))
    stop("Invalid conformal predictions, radius or scale.",call.=FALSE)
  w <- q*scale
  lo <- pred-w; hi <- pred+w
  if(any(is.finite(q)&(!is.finite(lo)|!is.finite(hi)))) stop("Finite conformal interval overflow; rescale the response.",call.=FALSE)
  data.frame(.prediction=pred,.lower=lo,.upper=hi)
}
.nl_conformal_evaluation <- function(interval,observed,id,stratum=NULL) {
  if(!is.numeric(observed)||!is.null(dim(observed))||length(observed)!=nrow(interval)||any(!is.finite(observed)))
    stop("External evaluation requires complete finite observed responses.",call.=FALSE)
  covered <- observed>=interval$.lower & observed<=interval$.upper
  width <- interval$.upper-interval$.lower
  groups <- split(seq_along(id),id)
  unit <- data.frame(cluster=names(groups),n=lengths(groups),
    stratum=if(is.null(stratum)) rep(NA_character_,length(groups)) else vapply(groups,function(j) stratum[j[1L]],character(1)),
    row_coverage=vapply(groups,function(j) mean(covered[j]),numeric(1)),
    joint_coverage=vapply(groups,function(j) all(covered[j]),logical(1)),
    mean_width=vapply(groups,function(j) mean(width[j]),numeric(1)),
    finite_fraction=vapply(groups,function(j) mean(is.finite(width[j])),numeric(1)),row.names=NULL)
  summary <- function(u,label) data.frame(stratum=label,n_clusters=nrow(u),n_rows=sum(u$n),
    row_coverage=stats::weighted.mean(u$row_coverage,u$n),equal_cluster_coverage=mean(u$row_coverage),
    joint_cluster_coverage=mean(u$joint_coverage),mean_width=stats::weighted.mean(u$mean_width,u$n),
    equal_cluster_width=mean(u$mean_width),finite_fraction=stats::weighted.mean(u$finite_fraction,u$n))
  list(overall=summary(unit,NA_character_),by_stratum=if(is.null(stratum)) NULL else do.call(rbind,lapply(split(unit,unit$stratum),function(u) summary(u,u$stratum[1L]))),
       by_cluster=unit,covered=covered,width=width,scope="descriptive external test; independence and representativeness not certified")
}
