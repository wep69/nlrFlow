# 03A: explicit design declarations. This is not a randomization audit or
# a covariance model; no independence is inferred from row or column names.
.nl_design_columns <- function(data, cols, role, required=FALSE) {
  if (is.null(cols) && !required) return(character())
  if (!is.character(cols) || !length(cols) || anyNA(cols) || any(!nzchar(cols)) || anyDuplicated(cols) || !all(cols %in% names(data)))
    stop("Invalid design columns for ", role, ".", call.=FALSE)
  cols
}
.nl_design_key <- function(data, cols) {
  if (!length(cols)) stop("An explicit nonempty unit key is required.",call.=FALSE)
  codes <- lapply(data[cols], function(x) {
    if (!is.atomic(x) || !is.null(dim(x)) || anyNA(x) || (is.numeric(x) && any(!is.finite(x))) ||
        (is.character(x) && any(!nzchar(trimws(x)))) || (is.factor(x) && any(!nzchar(trimws(as.character(x))))))
      stop("Design identifiers must be complete, finite, nonblank atomic columns.",call.=FALSE)
    match(x, unique(x))
  })
  # Integer codes within each column avoid delimiter collisions in labels.
  do.call(paste, c(unname(codes),list(sep=":")))
}
.nl_design_nested <- function(child,parent) {
  all(vapply(split(parent,child),function(z) length(unique(z))==1L,logical(1)))
}
.nl_design_contract <- function(data, design=NULL) {
  if (!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data)))
    stop("Design requires nonempty data with unique column names.",call.=FALSE)
  if (is.null(design)) return(list(schema_version=1L,status="undeclared", inference="not assessed"))
  roles <- c("experimental_unit","observational_unit","resampling_unit","treatment","block","row","column",
             "whole_plot","subplot","time","site","fixed","random")
  allowed <- c("type",roles,"assignment","nested","crossed","independence")
  if (!is.list(design) || is.data.frame(design) || is.null(names(design)) || anyNA(names(design)) || anyDuplicated(names(design)) || !all(names(design)%in%allowed))
    stop("Design must be a named list of supported fields.",call.=FALSE)
  type <- design$type
  types <- c("DIC","DBC","DQL","factorial","split_plot","repeated","multisite","custom")
  if (!is.character(type) || length(type)!=1L || is.na(type) || !type%in%types) stop("Unknown design type.",call.=FALSE)
  required <- c("experimental_unit","observational_unit","resampling_unit",switch(type,
    DIC="treatment",DBC=c("block","treatment"),DQL=c("row","column","treatment"),factorial="treatment",
    split_plot=c("whole_plot","subplot","treatment"),repeated="time",multisite="site",custom=character()))
  spec <- stats::setNames(lapply(roles,function(r) .nl_design_columns(data,design[[r]],r,r%in%required)),roles)
  if(length(intersect(spec$observational_unit,spec$treatment)) && !length(setdiff(spec$observational_unit,spec$treatment)))
    stop("Treatment columns alone cannot serve as observation identifiers.",call.=FALSE)
  if(type=="factorial" && length(spec$treatment)<2L) stop("Factorial design requires at least two treatment columns.",call.=FALSE)
  if(length(intersect(spec$fixed,spec$random))) stop("Declare distinct fixed/random column roles; mixed roles require a future adapter.",call.=FALSE)
  if(type=="DQL" && (length(spec$row)!=1L || length(spec$column)!=1L || length(spec$treatment)!=1L || length(unique(c(spec$row,spec$column,spec$treatment)))!=3L))
    stop("DQL requires distinct single row, column and treatment columns.",call.=FALSE)
  keys <- lapply(spec,function(cols) if(length(cols)) .nl_design_key(data,cols) else NULL)
  if(anyDuplicated(keys$observational_unit)) stop("Observational unit key must identify each input row uniquely.",call.=FALSE)
  assert_nested <- function(child,parent,label) {
    if(!.nl_design_nested(child,parent)) stop("Inconsistent nesting: ",label,".",call.=FALSE)
  }
  assert_nested(keys$observational_unit,keys$experimental_unit,"observation within experimental unit")
  assert_nested(keys$experimental_unit,keys$resampling_unit,"experimental unit within resampling unit")
  for(r in c("block","site","row","column")) if(length(spec[[r]])) assert_nested(keys$experimental_unit,keys[[r]],paste("experimental unit within",r))
  if(type=="split_plot") {
    assert_nested(keys$subplot,keys$whole_plot,"subplot within whole plot")
    assert_nested(keys$experimental_unit,keys$subplot,"experimental unit within subplot")
    assert_nested(keys$subplot,keys$experimental_unit,"subplot within experimental unit")
    assert_nested(keys$whole_plot,keys$resampling_unit,"whole plot within resampling unit")
  }
  if(type=="repeated" && anyDuplicated(.nl_design_key(data,unique(c(spec$experimental_unit,spec$time)))))
    stop("Repeated design requires unique experimental-unit/time cells; specify a custom design for additional subsampling.",call.=FALSE)
  # Each treatment factor has an explicit assignment stratum in split plots;
  # otherwise the declared experimental unit is the default assignment unit.
  assignment <- design$assignment
  if(is.null(assignment) && type=="split_plot") stop("Split-plot treatment assignment strata must be declared.",call.=FALSE)
  if(is.null(assignment)) assignment <- stats::setNames(rep(list(spec$experimental_unit),length(spec$treatment)),spec$treatment)
  if(!is.list(assignment) || (length(assignment) && (is.null(names(assignment)) || anyNA(names(assignment)) || anyDuplicated(names(assignment)))) || !setequal(names(assignment),spec$treatment))
    stop("Assignment must map every treatment column to its unit-key columns.",call.=FALSE)
  for(nm in names(assignment)) {
    ac <- .nl_design_columns(data,assignment[[nm]],paste("assignment",nm),TRUE)
    if(type=="split_plot" && !setequal(ac,spec$whole_plot) && !setequal(ac,spec$subplot)) stop("Split-plot assignment must use whole_plot or subplot keys.",call.=FALSE)
    ak <- .nl_design_key(data,ac)
    assert_nested(keys$experimental_unit,ak,paste("experimental unit within assignment of",nm))
    assert_nested(ak,.nl_design_key(data,nm),paste("constant treatment",nm,"within assignment unit"))
  }
  relations <- function(z,kind) {
    if(is.null(z)) return(list())
    if(!is.list(z) || is.data.frame(z)) stop("Relations must be a list.",call.=FALSE)
    lapply(z,function(pair) {
      if(!is.list(pair) || length(pair)!=2L) stop("Each relation must contain two column vectors.",call.=FALSE)
      a <- .nl_design_columns(data,pair[[1L]],kind,TRUE); b <- .nl_design_columns(data,pair[[2L]],kind,TRUE)
      ka <- .nl_design_key(data,a); kb <- .nl_design_key(data,b)
      if(kind=="nested") assert_nested(ka,kb,"declared child within parent")
      list(first=a,second=b,observed_pairs=length(unique(.nl_design_key(data,unique(c(a,b))))),
           possible_pairs=as.double(length(unique(ka)))*length(unique(kb)))
    })
  }
  nested <- relations(design$nested,"nested"); crossed <- relations(design$crossed,"crossed")
  independence <- design$independence
  if(is.null(independence)) independence <- "unknown"
  if(!is.character(independence) || length(independence)!=1L || is.na(independence) || !independence%in%c("unknown","declared_resampling_units"))
    stop("Independence must be unknown or declared_resampling_units.",call.=FALSE)
  flags <- character()
  if(type=="DQL") {
    keep <- !duplicated(keys$experimental_unit)
    rr <- keys$row[keep]; cc <- keys$column[keep]; tt <- keys$treatment[keep]
    nr <- length(unique(rr)); nc <- length(unique(cc)); nt <- length(unique(tt))
    if(nr!=nc || nr!=nt || length(rr)!=nr*nc || any(table(rr,cc)!=1L) || any(table(rr,tt)!=1L) || any(table(cc,tt)!=1L))
      flags <- c(flags,"Observed DQL is incomplete or not a Latin square; no balance claim.")
  }
  if(type=="DBC") {
    keep <- !duplicated(keys$experimental_unit)
    if(any(table(keys$block[keep],keys$treatment[keep])!=1L)) flags <- c(flags,"Observed DBC is not one unit per block-treatment cell.")
  }
  if(type=="factorial") {
    nlevels <- vapply(data[spec$treatment],function(x) length(unique(x)),integer(1))
    if(length(unique(keys$treatment)) < prod(as.double(nlevels))) flags <- c(flags,"Observed factorial has missing treatment combinations.")
  }
  if(length(crossed) && any(vapply(crossed,function(x) x$observed_pairs<x$possible_pairs,logical(1)))) flags <- c(flags,"Declared crossed relation has missing observed combinations.")
  if(length(unique(keys$resampling_unit))<2L) flags <- c(flags,"Fewer than two declared resampling units.")
  if(independence=="unknown") flags <- c(flags,"Independence of resampling units has not been declared.")
  structure(list(schema_version=1L,status="declared",type=type,spec=spec,assignment=assignment,nested=nested,crossed=crossed,
    independence=independence,counts=c(rows=nrow(data),experimental=length(unique(keys$experimental_unit)),
    observational=length(unique(keys$observational_unit)),resampling=length(unique(keys$resampling_unit))),
    row_keys=keys[c("experimental_unit","observational_unit","resampling_unit")],flags=flags,
    data_sha256=digest::digest(data,algo="sha256",serialize=TRUE),inference="not validated; declaration only"),class="nlr_design_contract")
}
.nl_attach_design <- function(object,contract) {
  if(!identical(contract$status,"declared")) return(object)
  object$design <- contract
  object$provenance$design_sha256 <- digest::digest(contract,algo="sha256",serialize=TRUE)
  object$provenance$design_status <- "declared; no design-aware inference adapter in 03A"
  object
}
.nl_check_design <- function(object) {
  h <- object$provenance$design_sha256
  if(is.null(h) && is.null(object$design)) return(invisible(TRUE))
  d <- object$design
  if(!inherits(d,"nlr_design_contract") || !identical(d$schema_version,1L) ||
     !identical(d$data_sha256,object$provenance$data_sha256) ||
     !identical(h,digest::digest(d,algo="sha256",serialize=TRUE))) stop("Design contract changed or is incompatible; refit.",call.=FALSE)
  invisible(TRUE)
}
.nl_require_design_adapter <- function(object) {
  .nl_validate_nlrfit(object)
  if(!is.null(object$design)) stop("Declared design: automatic inference/refitting is not supported until a design-aware adapter is implemented. Point estimates remain available.",call.=FALSE)
  invisible(TRUE)
}
