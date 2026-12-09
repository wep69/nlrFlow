# 06B: sampling plans for exchangeable whole units and nested random stages.
# Original data/labels are never rewritten. Occurrence keys are separate.
.nl_sampling_spec <- function(object,type,cluster,strata,hierarchy,design_confirmed) {
  if(!is.logical(design_confirmed)||length(design_confirmed)!=1L||is.na(design_confirmed))
    stop('design_confirmed must be TRUE or FALSE.',call.=FALSE)
  d <- object$data; dc <- object$design
  structured <- type %in% c('cluster','stratified','hierarchical')
  if(!structured) {
    if(!is.null(cluster)||!is.null(strata)||!is.null(hierarchy)||design_confirmed||!is.null(dc))
      stop('Declared design or sampling structure requires cluster, stratified or hierarchical bootstrap.',call.=FALSE)
    return(NULL)
  }
  if(type!='hierarchical'&&!is.null(hierarchy)) stop('hierarchy requires type=hierarchical.',call.=FALSE)
  if(type=='cluster'&&!is.null(strata)) stop('Use type=stratified for stratified clusters.',call.=FALSE)
  if(type=='hierarchical'&&!is.null(cluster)) stop('Declare hierarchical unit keys through hierarchy, not cluster.',call.=FALSE)
  if(!is.null(dc)) {
    .nl_check_design(object)
    if(!design_confirmed||dc$independence!='declared_resampling_units'||length(dc$flags))
      stop('Declared design requires explicit confirmation, independent resampling units and no structural flags.',call.=FALSE)
    if(!is.null(cluster)||!is.null(strata)||!is.null(hierarchy)) stop('Declared design uses its own unit and stratum keys; no overrides.',call.=FALSE)
    s <- dc$spec
    if(length(dc$crossed)||length(s$random)) stop('Crossed or random-effect structures require a dedicated adapter.',call.=FALSE)
    if(!all(s$treatment %in% all.vars(object$formula[[3L]]))) stop('All treatment variables must occur in the mean formula.',call.=FALSE)
    if(dc$type %in% c('DIC','factorial')) {
      if(type!='stratified'||length(s$block)||length(s$site)||length(s$time)||
         !.nl_design_nested(dc$row_keys$resampling_unit,dc$row_keys$experimental_unit))
        stop('DIC/factorial adapter requires unblocked treatment-stratified experimental units.',call.=FALSE)
      strata <- s$treatment
    } else if(dc$type %in% c('DBC','split_plot','repeated','multisite')) {
      if(type!='cluster') stop('This design requires whole independent clusters; internal stages are not supported.',call.=FALSE)
      required <- switch(dc$type,DBC=s$block,split_plot=s$whole_plot,repeated=s$experimental_unit,multisite=s$site)
      if(length(s$block)&&!.nl_design_nested(.nl_design_key(d,s$block),dc$row_keys$resampling_unit)) stop('Resampling unit would split an intact declared block.',call.=FALSE)
      if(!.nl_design_nested(.nl_design_key(d,required),dc$row_keys$resampling_unit))
        stop('Resampling unit would split an intact block, plot, trajectory or site.',call.=FALSE)
    } else stop('No bootstrap adapter for this declared design.',call.=FALSE)
    levels <- list(s$resampling_unit)
  } else if(type=='hierarchical') {
    if(!is.list(hierarchy)||length(hierarchy)<2L||length(hierarchy)>5L) stop('hierarchy must list 2 to 5 ordered unit column vectors.',call.=FALSE)
    levels <- lapply(hierarchy,function(x) .nl_design_columns(d,x,'hierarchy',TRUE))
  } else {
    levels <- if(is.character(cluster)&&length(cluster)==1L&&cluster %in% names(d)) list(cluster) else NULL
    if(is.null(cluster)&&type=='stratified') levels <- list(character())
  }
  if(is.null(dc)&&design_confirmed) stop('design_confirmed requires a declared design.',call.=FALSE)
  if(type=='stratified'&&is.null(strata)) stop('stratified bootstrap requires strata columns.',call.=FALSE)
  if(!is.null(strata)) strata <- .nl_design_columns(d,strata,'strata',TRUE)
  sk <- if(is.null(strata)) rep('all',nrow(d)) else .nl_design_key(d,strata)
  keys <- if(is.null(levels)) list({z <- .nl_cluster_ids(d,cluster); if(!is.null(dim(z)) || (is.numeric(z)&&any(!is.finite(z))) || (is.character(z)&&any(!nzchar(trimws(z))))) stop("Invalid cluster labels.",call.=FALSE); as.character(match(z,unique(z)))}) else lapply(levels,function(cols) if(length(cols)) .nl_design_key(d,cols) else as.character(seq_len(nrow(d))))
  # Parent-scoped keys permit locally reused child labels. Explicit composite keys
  # are recommended; a child level must represent a strict refinement somewhere.
  if(length(keys)>1L) for(j in 2:length(keys)) {
    keys[[j]] <- paste(keys[[j-1L]],keys[[j]],sep='/')
    if(length(unique(keys[[j]]))==length(unique(keys[[j-1L]]))) stop('Hierarchy level does not refine its parent.',call.=FALSE)
  }
  if(!.nl_design_nested(keys[[1L]],sk)) stop('A top unit crosses strata.',call.=FALSE)
  counts <- vapply(split(keys[[1L]],sk),function(x) length(unique(x)),integer(1))
  if(any(counts<2L)) stop('Need at least two independent top units per stratum are required.',call.=FALSE)
  if(length(keys)>1L) for(j in 2:length(keys)) {
    if(any(vapply(split(keys[[j]],keys[[j-1L]]),function(x) length(unique(x)),integer(1))<2L))
      stop('Each sampled parent needs at least two child units at every random stage.',call.=FALSE)
  }
  # Unit labels are not re-fit as fixed group effects: duplicates would have
  # ambiguous coefficient identity. Stratum/treatment predictors may remain.
  forbidden <- setdiff(unique(c(unlist(levels,use.names=FALSE),if(!is.null(dc)) c(dc$spec$block,dc$spec$site,dc$spec$experimental_unit,dc$spec$observational_unit,dc$spec$whole_plot,dc$spec$subplot) else NULL)),c(strata,if(!is.null(dc)) dc$spec$treatment else NULL))
  if(length(intersect(forbidden,all.vars(object$formula[[3L]])))) stop('Sampled unit identifiers cannot be fixed group predictors in this adapter.',call.=FALSE)
  list(schema_version=1L,type=type,keys=keys,stratum=sk,levels=levels,strata_columns=strata,top_counts=counts,design_type=if(is.null(dc)) NULL else dc$type,design_confirmed=design_confirmed,design_keys=if(is.null(dc)) NULL else dc$row_keys,
       assumptions='exchangeable independent top units within strata; each additional sampled stage is random and conditionally exchangeable; leaf rows kept intact; original row-weighted estimand')
}
.nl_structured_plan <- function(dat,spec) {
  K <- length(spec$keys)
  walk <- function(pool,j,path) {
    ids <- unique(spec$keys[[j]][pool]); draw <- sample.int(length(ids),length(ids),replace=TRUE)
    pieces <- lapply(seq_along(draw),function(i) {
      r <- pool[spec$keys[[j]][pool]==ids[draw[i]]]; p <- c(path,i)
      if(j<K) return(walk(r,j+1L,p))
      # Occurrence paths are unique within the replicate, even for repeated source units.
      a <- data.frame(row=as.integer(r),stringsAsFactors=FALSE)
      for(k in seq_len(K)) a[[paste0('unit_',k)]] <- paste(p[seq_len(k+1L)],collapse=':')
      a
    })
    do.call(rbind,pieces)
  }
  st <- unique(spec$stratum)
  ledger <- do.call(rbind,lapply(seq_along(st),function(i) walk(which(spec$stratum==st[i]),1L,i)))
  rownames(ledger) <- NULL; ledger$observation_instance <- seq_len(nrow(ledger))
  rows <- ledger$row
  for(k in seq_len(K)) ledger[[paste0("source_unit_",k)]] <- spec$keys[[k]][rows]
  if(!is.null(spec$design_keys)) {
    ledger$experimental_instance <- paste(ledger$unit_1,spec$design_keys$experimental_unit[rows],sep="/")
    ledger$observational_source <- spec$design_keys$observational_unit[rows]
  }
  list(data=dat[rows,,drop=FALSE],rows=rows,draw=NULL,noise=NULL,unit_instances=ledger)
}
