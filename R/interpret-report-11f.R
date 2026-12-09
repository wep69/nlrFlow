# Reporting adapters only: no statistical recomputation or automated conclusions.
.nl_interpret_report_spec <- function(object) {
  specs <- list(
    nlr_parameter_interpretation=list(primary="canonical",tables=c("canonical","alternative","locations"),
      metadata=c("model","equation","alternative_name","support"),limits=c("model_caution","contract_limitation","teaching_note","inference")),
    nlr_curve_features=list(primary="audit",tables=c("audit","landmarks","curve","refined_curve","refined_at_grid","difference"),
      omit=c("curve","refined_curve","refined_at_grid","difference"),
      metadata=c("model","parameters","support","units","threshold","grid_integrals","refined_integrals","integral","sampled_maximum","exact_growth","growth_phases"),limits="inference"),
    nlr_curve_contrast=list(primary="contrasts",tables=c("contrasts","wald"),
      metadata=c("analysis_scale","predictor","support","reference","targets","joint_test"),limits="note"),
    nlr_practical_effect=list(primary="summary",tables="summary",
      metadata=c("method","scale","alpha","adjustment","family_size","prespecified","status"),limits="note"),
    nlr_sciml_interpretation=list(primary="metrics",tables=c("metrics","contributions","seed_comparisons","sampled"),omit="sampled",
      metadata=c("native_diagnostics","optimizer_status"),limits="limitations"))
  keys <- intersect(names(specs),class(object))
  if(!length(keys)) return(NULL)
  if(length(keys)!=1L || !is.list(object)) stop("Ambiguous or invalid interpretation class.",call.=FALSE)
  spec <- specs[[keys]]; spec$class <- keys; spec
}
.nl_interpret_report_table <- function(object,spec,section=NULL) {
  if(is.null(section)) section <- spec$primary
  if(!is.character(section)||length(section)!=1L||is.na(section)||!section %in% spec$tables)
    stop("Unknown interpretation section. Available names: ",paste(spec$tables,collapse=", "),call.=FALSE)
  z <- object[[section]]
  if(!is.data.frame(z)) stop("Requested interpretation section is unavailable: ",section,call.=FALSE)
  z
}
.nl_report_indented <- function(x) {
  # Indented Markdown code blocks protect literal values, labels and user context.
  paste0("    ",unlist(strsplit(as.character(x),"\n",fixed=TRUE),use.names=FALSE))
}
.nl_interpret_report <- function(object,spec,file,title,include_session,context) {
  scalar_text <- function(x) is.character(x)&&length(x)==1L&&!is.na(x)&&nzchar(x)
  if(!scalar_text(file)||!scalar_text(title)||grepl("[\r\n]",title)) stop("file and a single-line title are required.",call.=FALSE)
  if(!is.logical(include_session)||length(include_session)!=1L||is.na(include_session)) stop("include_session must be TRUE or FALSE.",call.=FALSE)
  if(!is.null(context)&&(!is.character(context)||!length(context)||anyNA(context)||is.null(names(context))||
     anyNA(names(context))||any(!nzchar(names(context)))||anyDuplicated(names(context))))
    stop("context must be a named character vector with unique names and no missing values.",call.=FALSE)
  .nl_interpret_report_table(object,spec) # primary evidence must exist before opening a file
  lines <- c(paste0("# ",title),"",paste0("Result class: `",spec$class,"`"),"",
    "This report reproduces selected stored results; retain the original object for full numerical precision, covariance and provenance. It does not certify assumptions, causality, calibration or scientific acceptance.")
  if(!is.null(context)) lines <- c(lines,"","## Researcher-supplied context (not verified)","",
    .nl_report_indented(capture.output(dput(context))))
  lines <- c(lines,"","## Evidence tables")
  for(nm in setdiff(spec$tables,spec$omit)) {
    z <- object[[nm]]
    lines <- c(lines,"",paste0("### ",nm),"")
    if(is.null(z)) {lines <- c(lines,"Not available for this result."); next}
    z <- .nl_interpret_report_table(object,spec,nm)
    # Explicit NA/Inf and enough significant digits; no rounded claims or truncated rows.
    lines <- c(lines,.nl_report_indented(capture.output(print(z,row.names=FALSE,digits=17,max=max(1,nrow(z)*ncol(z))))))
  }
  if(length(spec$omit)) lines <- c(lines,"","Detailed grids omitted from this report; export with nl_table(section = ...):", "",.nl_report_indented(spec$omit))
  lines <- c(lines,"","## Settings and diagnostic metadata", "")
  for(nm in spec$metadata) lines <- c(lines,paste0("### ",nm),"",.nl_report_indented(capture.output(dput(object[[nm]]))),"")
  lines <- c(lines,"## Scientific limitations","")
  for(nm in spec$limits) lines <- c(lines,paste0("### ",nm),"",.nl_report_indented(capture.output(dput(object[[nm]]))),"")
  if(include_session) lines <- c(lines,"## Reporting-session reproducibility","",
    "Session at report creation, not necessarily the original fitting session.","",.nl_report_indented(capture.output(utils::sessionInfo())))
  writeLines(enc2utf8(lines),file,useBytes=TRUE)
  invisible(normalizePath(file,mustWork=TRUE))
}
