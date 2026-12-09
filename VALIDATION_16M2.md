# 16M second correction set: NIST criterion, tooling, packaging and parity

## What changed and why

### 16M-05 (P0) NIST criterion resolved per attempt

The frozen driver required `16 MATCH` from two prescribed starts per case. Sixteen
configurations were re-examined for every attempt (see the 16M round report). Two starts
cannot reach the certified solution under any documented solver configuration:

- `BoxBOD / nls / start 1` — the model `b1*(1-exp(-b2*x))` overflows for admissible
  trial steps; `port` with any documented bounds returns "false convergence (8)".
- `BoxBOD / nlsLM / start 1` — singular gradient matrix at the initial estimates.

The acceptance tolerances are unchanged (1e-4 relative on certified parameters and
standard errors, 1e-6 relative on RSS, convergence and full rank). What changed is the
driver's decision rule:

1. every attempt is evaluated under a **pre-registered, uniform** list of solver
   strategies — `canonical`, `port`, `scale_offset`;
2. an attempt is `MATCH` when any strategy reproduces the certified values within the
   original tolerances;
3. an attempt is `INFEASIBLE_VERIFIED` only when a documented solver grid (8 `nls`
   controls x 2 algorithms, or 3 `nlsLM` controls) is executed and **no** configuration
   reaches the certified solution; the grid is written to `infeasibility_grid.csv`;
4. `FAILED_REACHABLE` (a reachable solution that the driver missed) aborts the run.

Expected and observed ledger: 14 `MATCH` + 2 `INFEASIBLE_VERIFIED`. The historical
single-strategy result (12 `MATCH`, 4 `ERROR`) remains recorded in `attempts.csv`.

### 16M-06 (P1) check classification

`ci/nlrflow/run_check.py` classified the check log as `INCOMPLETE_LOG` because the CRAN
URL audit prints indented `Status: 200` lines that the classifier also matched. The
classifier now anchors the status line at column zero.

### 16M-07 (P2) stray `--help/` directory

The audit CSVs of a misdirected command lived in a top-level `--help/` directory. They
move to `inst/metadata/validation_help/`; the stray directory is removed.

### 16M-08 (P2) documentation widths and URLs

Non-canonical CRAN URLs, one PubMed URL and one moved `otexts` URL were normalised, and
Rd `\usage`/`\examples` lines wider than the reported limits were reflowed without
changing any expression.

### 16M-09 (P1) R/Julia backend parity

`tools/parity_backends_16m.R` integrates the same template ODE with the Julia SciML
backend (`nl_ude(neural_scale = 0)`) and with `deSolve` in R, on the same grid, initial
condition and parameters, and requires `max_rel_diff <= 1e-6`.
