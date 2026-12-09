# Environment identity and cooperative local filesystem locking.
.nl_timeout <- function(name, default) {
  value <- getOption(name,default)
  if (!is.numeric(value) || length(value)!=1L || !is.finite(value) || value<1 || value>.Machine$integer.max || value!=floor(value))
    stop("Invalid positive integer timeout: ",name,call.=FALSE)
  as.integer(value)
}

.nl_julia_environment <- function(project, required=TRUE) {
  root <- normalizePath(project,mustWork=FALSE)
  alternate <- list.files(root,pattern="^(JuliaProject\\.toml|JuliaManifest.*\\.toml|Manifest-v.*\\.toml)$")
  if (length(alternate)) stop("Alternate Julia project/manifest names are not supported by this contract.",call.=FALSE)
  files <- file.path(root,c("Project.toml","Manifest.toml","LocalPreferences.toml"))
  present <- file.exists(files) & !dir.exists(files)
  if (required && !all(present[1:2])) stop("Julia Project.toml and Manifest.toml are required; run nl_sciml_setup(install=TRUE).",call.=FALSE)
  h <- vapply(seq_along(files),function(i) if(present[i]) .nl_bridge_hash(files[i]) else "NONE",character(1))
  list(project=root,project_sha256=h[1],manifest_sha256=h[2],preferences_sha256=h[3],complete=all(present[1:2]))
}

.nl_julia_lock <- function(project) {
  lock <- file.path(project,".nlrflow-env-lock")
  if (!dir.create(lock,showWarnings=FALSE)) stop("Julia environment locked or inaccessible; retry after the owner finishes.",call.=FALSE)
  lock
}

.nl_julia_manifest_check <- function(environment, manifest) {
  if (!identical(normalizePath(manifest$project %||% "",mustWork=FALSE),
                 normalizePath(file.path(environment$project,"Project.toml"),mustWork=FALSE)) ||
      !identical(manifest$environment_project_sha256,environment$project_sha256) ||
      !identical(manifest$environment_manifest_sha256,environment$manifest_sha256) ||
      !identical(manifest$environment_preferences_sha256,environment$preferences_sha256))
    stop("SciML environment identity mismatch.",call.=FALSE)
  invisible(TRUE)
}

.nl_python_environment <- function(pycfg) {
  # Query the already initialized interpreter, not a shell-selected Python.
  sys <- reticulate::import("sys")
  meta <- tryCatch(reticulate::import("importlib.metadata"),error=function(e) NULL)
  packages <- c("pysr","numpy","pandas","sympy","scikit-learn","juliacall","juliapkg")
  versions <- setNames(vapply(packages,function(p) tryCatch(as.character(meta$version(p)),error=function(e) NA_character_),character(1)),packages)
  exe <- as.character(sys$executable)
  list(schema_version="1",python=exe,version=as.character(pycfg$version),prefix=as.character(sys$prefix),
       base_prefix=as.character(sys$base_prefix),packages=versions,
       executable_sha256=tryCatch(if(file.exists(exe)) .nl_bridge_hash(exe) else NA_character_,error=function(e) NA_character_),
       reticulate_version=.nl_backend_version("reticulate"),
       julia_environment_status="not_verified",dependency_lock_status="not_established")
}

.nl_julia_archive_environment <- function(environment, directory) {
  names <- c("Project.toml","Manifest.toml","LocalPreferences.toml")
  hashes <- unlist(environment[c("project_sha256","manifest_sha256","preferences_sha256")],use.names=FALSE)
  dst <- file.path(directory,"environment")
  if (!dir.create(dst,showWarnings=FALSE)) stop("Cannot reserve environment evidence directory.",call.=FALSE)
  for (i in which(hashes!="NONE")) {
    if (!file.copy(file.path(environment$project,names[i]),file.path(dst,names[i]),overwrite=FALSE) ||
        !identical(.nl_bridge_hash(file.path(dst,names[i])),hashes[i])) stop("Environment evidence copy mismatch.",call.=FALSE)
  }
  dst
}

# Presence/shape of native provenance is separate from numerical acceptance.
.nl_julia_runtime_evidence <- function(manifest) {
  scalar_string <- function(x) is.character(x) && length(x)==1L && !is.na(x) && nzchar(trimws(x))
  if (!scalar_string(manifest$julia_version) ||
      !is.numeric(manifest$threads) || length(manifest$threads)!=1L ||
      !is.finite(manifest$threads) || manifest$threads<1 || manifest$threads!=floor(manifest$threads))
    stop("Invalid Julia runtime provenance.",call.=FALSE)
  pkgs <- manifest$packages
  required <- .nl_sciml_packages()
  if (!is.list(pkgs) || anyDuplicated(names(pkgs)) || !all(required %in% names(pkgs)) ||
      !all(vapply(pkgs[required],scalar_string,logical(1))))
    stop("Incomplete Julia package version evidence.",call.=FALSE)
  invisible(TRUE)
}

.nl_julia_probe <- function(exe,project,expr) {
  before <- .nl_julia_environment(project)
  lock <- .nl_julia_lock(before$project)
  release <- TRUE
  on.exit(if(release) unlink(lock,recursive=TRUE),add=TRUE)
  before <- .nl_julia_environment(project)
  timeout <- .nl_timeout("nlrFlow.julia_probe_timeout",120)
  # Keep lock on timeout or uncertain process-launch failure, as for execution.
  release <- FALSE
  status <- suppressWarnings(system2(exe,c("--startup-file=no",paste0("--project=",shQuote(before$project)),"-e",shQuote(expr)),stdout=FALSE,stderr=FALSE,timeout=timeout))
  release <- !identical(as.integer(status),124L)
  identical(as.integer(status),0L) && identical(before,.nl_julia_environment(project))
}
