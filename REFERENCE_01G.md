# nlrFlow 0.3.1 | Frozen development reference (01G)

The 01F.8 snapshot (0.3.0.9008) is the direct parent. The analytical R sources, Julia runner, tests, namespace, Rd documentation and datasets are unchanged. Version/citation metadata and static validation rules are synchronized; this is a development reference, not a published or validated release.

## Evidence and restrictions

- 74 methodological blocks, 89 exports (88 local + one reexport), 24 registered model families, 43 vignettes, 14 datasets and 28 internal bibliographic records.
- 48 tracked mathematical/architecture findings: 16 addressed at source level, 25 partial, seven open. All require runtime/scientific acceptance; 32 require further source or methodological work.
- 122 test_that blocks, 65 added during 01F; none executed here. Three examples per export remain a 267-scenario plan, not an achieved gate.
- Runtime R, Julia, PySR, build/check, examples, rendering and scientific simulations: NOT RUN.
- Capability availability does not establish validity. See `inst/metadata/01G_capabilities.csv`, `01G_findings.csv`, `01G_block_acceptance.csv` and `VALIDATION_01G.md`.
- Original data (including the unverified extreme okra observation) are unchanged. Do not infer repeated-measure IDs from row order. Bibliographic verification is deferred to Phase 02.

## Gates for progression

01G closes a freeze only. Phase 02 may proceed with literature/ecosystem review without asserting scientific acceptance. Phase 03 must establish backend capability and cache contracts; later phases must satisfy each block-specific test and resolve or formally restrict all open/partial findings. No publication-ready release until installation, runtime tests, coverage/calibration, backend verification and documentation are completed with exact source hashes. See the accompanying archive of 01A–01F.8 evidence.
