# 03D | Cache, environments and artifacts

Development snapshot 0.3.2.9004. Runtime validation pending.

## Cache v2

Internal helpers only. No automatic reuse in any fit or scientific backend. Keys hash typed R serialization (version 3) including package/R/platform/RNG kind, data, parameters, settings, engine identity/version, method and explicit seed. A NULL seed is reserved for deterministic computations; the caller must capture all additional dependencies and effective settings. The key is order-sensitive, not a cross-language canonical encoding. Environments, functions, S4 and external pointers are not portable cache payloads. No native fitted object is automatically serialized by this cache.

`options(nlrFlow.cache_dir = "...")` selects a trusted local directory. The v2 envelope records schema, key, context and SHA-256 of serialized payload. Invalid, legacy, mismatched or unreadable entries are cache misses. A directory lock serializes cooperating writers and clear operations; contention returns FALSE for writes and an error for clear. Valid existing entries are immutable. Publish via temporary file and same-directory rename; readers may miss during clear/rebuild. No distributed filesystem, crash durability, untrusted RDS or hostile modification guarantee. SHA-256 is not authentication. If a process is interrupted, inspect the directory and verify no owner is active before removing `.write-lock` and orphan `.pending-*` files. `nl_cache_clear()` deletes only recognized v2/legacy SHA-256 entries. Never use an untrusted cache directory.

## Julia environment and artifacts

`nl_sciml_setup(install=FALSE)` is inspection only. First setup with `install=TRUE` resolves the full dependency list together in a dedicated directory, producing the actual Project.toml and Manifest.toml; no precomputed validated lock is shipped. Existing pairs are instantiated without deliberate resolution updates, with hashes checked; mismatches fail rather than silently pass. Incomplete or alternate/version-specific names are rejected. Use exactly the Julia version in Manifest.toml. A setup failure can leave partial changes; keep backups. Pkg and package scripts may change files; this is detected, not rolled back. The isolated runner excludes the global environment from LOAD_PATH and disables startup scripts. An environment lock excludes cooperating setup and executions in the same directory; no automatic stale-lock recovery. Do not remove the lock while a Julia process is still active.

Every real runner call records and checks Project, Manifest and optional LocalPreferences hashes, executable path, Julia version, threads, runner hash, data/config hashes, seed if supplied, dependencies and output hashes. A byte-identical copy of environment evidence is stored under the run directory. No automatic cache use. Control deserialization additionally checks source model, Julia version, environment and runner identity; old artifacts lacking new evidence require regeneration. Only load trusted artifacts. Keep the output parent persistent if needed; default temporary runs may disappear. The copy is evidence, not a portable model bundle; path dependencies, binary artifacts, external libraries, CPU/GPU and Julia executable binary identity are not fully locked. No scientific certification.

Timeout options (positive integer seconds): `nlrFlow.julia_timeout` (3600), `nlrFlow.julia_setup_timeout` (7200), `nlrFlow.julia_probe_timeout` (120). Nonzero exit fails; timeout status 124 or a thrown/interrupted subprocess call retains the environment lock for manual inspection. The timeout does not guarantee termination of every child process. Probe imports do not imply scientific validity. The former session memoization is removed.

## Python

PySR records active interpreter, version, prefix/base prefix, executable SHA-256 when readable, selected installed distribution versions, reticulate version, seed and settings hash for portable arguments. Metadata is not a dependency lock and does not prove loaded module source identity. Julia used internally by PySR is explicitly not verified. Python initialization remains opt-in through the existing function. No automatic environment creation or automatic cache reuse added by 03D.

## References consulted

- Julia Pkg: https://pkgdocs.julialang.org/v1/toml-files/ and https://pkgdocs.julialang.org/v1/environments/
- R system2: https://search.r-project.org/R/refmans/base/html/system2.html
- reticulate Python configuration: https://rstudio.github.io/reticulate/reference/py_config.html
- Python distribution metadata: https://docs.python.org/3/library/importlib.metadata.html
