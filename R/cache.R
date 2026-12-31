# Versioned, opt-in internal cache for portable results. No fit uses it automatically.
.nl_cache_dir <- function() {
  path.expand(getOption("nlrFlow.cache_dir", "~/.nlrFlow/cache"))
}

.nl_cache_portable <- function(x) {
  if (isS4(x) || !(is.null(x) || is.atomic(x) || is.list(x))) return(FALSE)
  if (is.list(x) && !all(vapply(x, .nl_cache_portable, logical(1)))) return(FALSE)
  a <- attributes(x)
  is.null(a) || all(vapply(a, .nl_cache_portable, logical(1)))
}

.nl_cache_context <- function() {
  list(schema="nlrflow-cache-2", package=as.character(getNamespaceVersion("nlrFlow")),
       R=as.character(getRversion()), platform=R.version$platform,
       rng_kind=RNGkind())
}

#' Generate cache key from inputs
#' @param ... Named arguments to hash, including backend identity, settings and seed.
#' @return SHA-256 cache key
#' @keywords internal
.nl_cache_key <- function(...) {
  args <- list(...)
  if (!length(args) || is.null(names(args)) || anyNA(names(args)) ||
      any(!nzchar(names(args))) || anyDuplicated(names(args)) ||
      !.nl_cache_portable(args)) stop("Cache requires uniquely named portable inputs.",call.=FALSE)
  if (!all(c("data","parameters","settings","backend","method","seed") %in% names(args)) ||
      !is.list(args$backend) || !is.character(args$backend$engine) ||
      length(args$backend$engine)!=1L || is.na(args$backend$engine) || !nzchar(args$backend$engine) || is.null(args$backend$version) ||
      length(args$backend$version)!=1L || is.na(args$backend$version) ||
      !nzchar(as.character(args$backend$version)) ||
      !is.character(args$method) || length(args$method)!=1L || is.na(args$method) || !nzchar(args$method) ||
      !(is.null(args$seed) || (is.numeric(args$seed) && length(args$seed)==1L && is.finite(args$seed))))
    stop("Cache requires data, parameters, settings, backend engine/version, method and explicit seed (NULL only for deterministic work).",call.=FALSE)
  # Preserve types, names, attributes, order and numeric precision; no string flattening.
  digest::digest(serialize(list(context=.nl_cache_context(),inputs=args),NULL,version=3),algo="sha256",serialize=FALSE)
}

.nl_cache_path <- function(key) {
  if (!is.character(key) || length(key)!=1L || is.na(key) || !grepl("^[a-f0-9]{64}$",key))
    stop("Invalid cache key.",call.=FALSE)
  file.path(.nl_cache_dir(),paste0("v2-",key,".rds"))
}

#' Get cached result
#' @param key Cache key from .nl_cache_key()
#' @return Cached value or NULL
#' @keywords internal
.nl_cache_get <- function(key) {
  f <- .nl_cache_path(key)
  if (!file.exists(f)) return(NULL)
  tryCatch({
    e <- readRDS(f)
    if (!is.list(e) || !identical(e$schema,"nlrflow-cache-2") ||
        !identical(e$key,key) || !identical(e$context,.nl_cache_context()) ||
        !is.raw(e$payload) || !identical(e$sha256,digest::digest(e$payload,algo="sha256",serialize=FALSE))) return(NULL)
    v <- unserialize(e$payload)
    if (.nl_cache_portable(v)) v else NULL
  },error=function(e) NULL,warning=function(w) NULL)
}

#' Set cached result
#' @param key Cache key from .nl_cache_key()
#' @param value Portable value to cache (not NULL).
#' @return Invisibly TRUE on successful storage or existing valid entry, FALSE on lock contention or write failure. Invalid inputs raise an error.
#' @keywords internal
.nl_cache_set <- function(key, value) {
  f <- .nl_cache_path(key)
  if (is.null(value) || !.nl_cache_portable(value)) stop("Cache value must be portable and non-NULL.",call.=FALSE)
  if (!dir.exists(dirname(f))) dir.create(dirname(f),recursive=TRUE,showWarnings=FALSE)
  lock <- file.path(dirname(f),".write-lock")
  if (!dir.create(lock,showWarnings=FALSE)) return(invisible(FALSE))
  on.exit(unlink(lock,recursive=TRUE),add=TRUE)
  if (!is.null(.nl_cache_get(key))) return(invisible(TRUE))
  tmp <- tempfile(".pending-",tmpdir=dirname(f))
  on.exit(unlink(tmp),add=TRUE)
  payload <- serialize(value,NULL,version=3)
  envelope <- list(schema="nlrflow-cache-2",key=key,context=.nl_cache_context(),payload=payload,
                   sha256=digest::digest(payload,algo="sha256",serialize=FALSE))
  # Under exclusive writer lock: remove only unusable entry; same-directory rename publishes.
  ok <- tryCatch({
    saveRDS(envelope,tmp,version=3)
    if (file.exists(f) && unlink(f)!=0L) return(invisible(FALSE))
    isTRUE(file.rename(tmp,f))
  },error=function(e) FALSE,warning=function(w) FALSE)
  invisible(ok)
}

#' Clear all cached results
#' @details Clears recognized SHA-256 cache entries in the trusted local cache directory. The directory can be selected with \code{options(nlrFlow.cache_dir = ...)}. Refuses to clear during a cooperating write. No fit is automatically cached.
#' @return NULL invisibly.
#' @references
#' National Institute of Standards and Technology (2015). Secure Hash Standard
#' (SHS). FIPS PUB 180-4.
#'
#' Wickham, H. (2019). Advanced R (2nd ed.). Chapman and Hall/CRC.
#' @examples
#' # Example 1: clearing when the (temporary) cache directory does not exist yet.
#' library(nlrFlow)
#' options(nlrFlow.cache_dir = file.path(tempdir(), "nlrflow-cache-clear-1"))
#' nl_cache_clear()
#'
#' # Example 2: only recognized SHA-256 entries are removed; other files stay.
#' library(nlrFlow)
#' dir2 <- file.path(tempdir(), "nlrflow-cache-clear-2")
#' dir.create(dir2, showWarnings = FALSE, recursive = TRUE)
#' options(nlrFlow.cache_dir = dir2)
#' writeLines("placeholder", file.path(dir2, paste0("v2-", strrep("a", 64), ".rds")))
#' writeLines("keep me", file.path(dir2, "notes.txt"))
#' nl_cache_clear()
#' list.files(dir2)
#'
#' # Example 3: clearing an existing but empty cache directory.
#' library(nlrFlow)
#' dir3 <- file.path(tempdir(), "nlrflow-cache-clear-3")
#' dir.create(dir3, showWarnings = FALSE, recursive = TRUE)
#' options(nlrFlow.cache_dir = dir3)
#' nl_cache_clear()
#' list.files(dir3)
#' @export
nl_cache_clear <- function() {
  cache_dir <- .nl_cache_dir()
  if (!dir.exists(cache_dir)) { message("No cache directory found."); return(invisible(NULL)) }
  lock <- file.path(cache_dir,".write-lock")
  if (!dir.create(lock,showWarnings=FALSE)) stop("Cache is locked; no entries removed.",call.=FALSE)
  on.exit(unlink(lock,recursive=TRUE),add=TRUE)
  files <- list.files(cache_dir,pattern="^(v2-)?[a-f0-9]{64}\\.rds$",full.names=TRUE)
  files <- files[!dir.exists(files)]
  if (length(files) && unlink(files)!=0L) warning("Some cache entries could not be removed.",call.=FALSE)
  message("Remaining recognized entries: ",sum(file.exists(files)))
  invisible(NULL)
}

#' Show cache size
#' @details Reports v2 cache file counts and size, not verified hits or scientific validation. No fit is automatically cached.
#' @return NULL invisibly; prints cache information.
#' @references
#' National Institute of Standards and Technology (2015). Secure Hash Standard
#' (SHS). FIPS PUB 180-4.
#'
#' Wickham, H. (2019). Advanced R (2nd ed.). Chapman and Hall/CRC.
#' @examples
#' # Example 1: reporting when the (temporary) cache directory does not exist yet.
#' library(nlrFlow)
#' options(nlrFlow.cache_dir = file.path(tempdir(), "nlrflow-cache-info-1"))
#' nl_cache_info()
#'
#' # Example 2: reporting an existing but empty cache directory.
#' library(nlrFlow)
#' dir2 <- file.path(tempdir(), "nlrflow-cache-info-2")
#' dir.create(dir2, showWarnings = FALSE, recursive = TRUE)
#' options(nlrFlow.cache_dir = dir2)
#' nl_cache_info()
#'
#' # Example 3: counts include recognized entry files; contents are not verified.
#' library(nlrFlow)
#' dir3 <- file.path(tempdir(), "nlrflow-cache-info-3")
#' dir.create(dir3, showWarnings = FALSE, recursive = TRUE)
#' options(nlrFlow.cache_dir = dir3)
#' writeLines("placeholder", file.path(dir3, paste0("v2-", strrep("b", 64), ".rds")))
#' nl_cache_info()
#' @export
nl_cache_info <- function() {
  cache_dir <- .nl_cache_dir()
  if (dir.exists(cache_dir)) {
    files <- list.files(cache_dir,pattern="^v2-[a-f0-9]{64}\\.rds$",full.names=TRUE)
    files <- files[!dir.exists(files)]
    message("Cache directory: ",cache_dir)
    message("V2 cached entries (not individually verified): ",length(files))
    message("Total size: ",round(sum(file.info(files)$size,na.rm=TRUE)/1024/1024,2),"MB")
    invisible(list(directory=cache_dir,entries=length(files),bytes=sum(file.info(files)$size,na.rm=TRUE)))
  } else {
    message("No cache directory found.")
    invisible(list(directory=cache_dir,entries=0L,bytes=0))
  }
}
