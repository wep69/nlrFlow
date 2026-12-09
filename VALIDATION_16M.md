# 16M: native validation and the first correction cycle

## Scope

Second native validation of the Windows 11 local environment over the frozen
0.12.0.9040 snapshot, followed by a traceable correction cycle. Nothing in this
document closes a scientific gate, authorizes a release or replaces independent
review.

## Baseline (0.12.0.9040, unmodified)

| Mode | Exit | Result |
|---|---|---|
| preflight | 0 | SHA-256, internal manifest (1.500 rows) and identity accepted |
| targeted (15 files) | 0 | 88 blocks, 1.699 expectations, 0 failures, 0 errors, 2 reviewed warnings, 0 skips |
| native (full suite) | 2 | 492 blocks, 4.088 expectations, 0 failures, 0 errors, 5 reviewed warnings, 2 reviewed skips; NIST original 11/16 MATCH and NIST recovery 7/8 selected |
| docs / check / minimal / sciml | see `runs/16M_*` | recorded without reinterpretation |

Root-cause analysis of the two failing steps of the `native` mode produced two
defects and one criterion problem.

## Defect 16M-01 (P0, implementation): missing iteration budget for nlsLM

`nl_fit()` gave `stats::nls` an explicit `maxiter=500` but passed no `control`
to `minpack.lm::nlsLM`, so Levenberg-Marquardt ran with minpack's 50-iteration
default. A convergent NIST problem therefore returned non-converged and the
`vcov` adapter refused to report a covariance.

Correction: a single canonical provider `.nl_solver_control(engine)` returns the
solver-effort profile for both engines and is used by `nl_fit()`. The
scientific acceptance tolerances are untouched.

## Defect 16M-02 (P0, benchmark configuration): tol=1e-8 on stats::nls

The supplementary NIST recovery driver imposed `nls.control(tol=1e-8)`. R's
`nls` stops on a relative-offset test; at 1e-8 the step factor collapses to
`minFactor` before that test can be met, so solvable problems abort. Under the
frozen setting `nls` selected 1 of 4 cases; under the documented default it
selected 4 of 4, with the same certified RSS.

Correction: the driver consumes `.nl_solver_control(engine)`; no tolerance of
the scientific criterion was modified.

## Impediment M06 (not corrected at source, requires an owner decision)

Four of the sixteen original NIST attempts start where the model or its
Jacobian is degenerate:

| Case | Engine | Start | Evidence |
|---|---|---|---|
| Lanczos3 | nls | 2 | step factor stalls at minFactor; minFactor 2^-40 reaches maxiter=500 |
| BoxBOD | nls | 1 | model evaluation overflows for admissible trial steps |
| BoxBOD | nlsLM | 1 | singular gradient matrix at the initial estimates |
| Rat43 | nls | 1 | model evaluation overflows; `port` with infinite bounds converges |

No solver budget repairs these starts, and `port` repairs only Rat43. The
criterion "16 MATCH from the two prescribed starts" is therefore not reachable
by any implementation that honours those starts; it requires an explicit
scientific re-scoping, which this executor may not perform.
