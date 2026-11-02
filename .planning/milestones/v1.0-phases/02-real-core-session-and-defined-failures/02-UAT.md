---
status: complete
phase: 02-real-core-session-and-defined-failures
source:
  - 02-01-SUMMARY.md
  - 02-02-SUMMARY.md
  - 02-03-SUMMARY.md
  - 02-04-SUMMARY.md
  - 02-05-SUMMARY.md
  - 02-06-SUMMARY.md
  - 02-07-SUMMARY.md
  - 02-08-SUMMARY.md
started: 2026-11-01T23:12:07.846Z
updated: 2026-11-01T23:12:10.019Z
---

## Current Test

[testing complete]

## Tests

### 1. 02-01-D1 automated coverage
expected: >-
  A public-only consumer loads generated NROM data, samples both controller ports, advances the exact pinned core, and checks literal RGB24 and silent PCM output.
result: pass
source: automated
coverage_id: 02-01-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — nesturbator_session; source 2338608ab184f040620a30d17756f5e06a42d4e3; marker reports load,input,frame,av,close result=pass"

### 2. 02-01-D2 automated coverage
expected: >-
  Frame budget, zero-work behavior, two-port sampling, padded output stride, audio tails/counts, tick units, per-instance state, and retained host copies are checked at the public boundary.
result: pass
source: automated
coverage_id: 02-01-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — nesturbator_session boundary assertions"

### 3. 02-02-D1 automated coverage
expected: >-
  The pinned Nesturbator core runs through the public consumer and reports real-frame output.
result: pass
source: automated
coverage_id: 02-02-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — nesturbator_session (pinned source 2338608ab184f040620a30d17756f5e06a42d4e3)"

### 4. 02-02-D2 automated coverage
expected: >-
  Named refused-load cases preserve the active session, pending input, metadata, and caller storage against a same-history control, including forwarded allocation failure.
result: pass
source: automated
coverage_id: 02-02-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — nesturbator_load_failures"

### 5. 02-02-D3 automated coverage
expected: >-
  Frame preflight rejection preserves state and buffers; JAM remains latched without publishing partial frame output, and successful reload recovers.
result: pass
source: automated
coverage_id: 02-02-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — nesturbator_frame_failures"

### 6. 02-02-D4 automated coverage
expected: >-
  The measured real-core profile and seam document report current behavior, source facts, and unrun claims separately.
result: pass
source: automated
coverage_id: 02-02-D4
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: docs/nesturbator-profile.md and docs/nesturbator-seams.md reviewed against the local consumer results"

### 7. 02-03-D1 automated coverage
expected: >-
  Synthetic public-boundary checks distinguish invalid, unsupported, limit, output-pressure and controlled allocation failures while checking canaries and unchanged continuation.
result: pass
source: automated
coverage_id: 02-03-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — synthetic_boundaries"

### 8. 02-03-D2 automated coverage
expected: >-
  The normal pinned real-session literal RGB comparison passes, and the same comparison rejects a single wrong expected byte with exit 1 and its exact mismatch diagnostic.
result: pass
source: automated
coverage_id: 02-03-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — nesturbator_session and nesturbator_oracle_negative_control"

### 9. 02-03-D3 automated coverage
expected: >-
  The canonical local route requires all scoped synthetic, real-session, load-failure, frame-failure and oracle-calibration tests and records the generated fixture identity.
result: pass
source: automated
coverage_id: 02-03-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh — final local run, nine required CTests; docs/development.md — explicit fixture emission, deterministic regeneration, SHA256 e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"

### 10. 02-04-D1 automated coverage
expected: >-
  A refused H01-01 replacement preserves the loaded battery session before and after three matched continuation frames.
result: pass
source: automated
coverage_id: 02-04-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh: nesturbator_load_corpus --admission, H01-01"

### 11. 02-04-D2 automated coverage
expected: >-
  The 66 fixed A/H admission descriptors return their literal statuses across unloaded and warmed public-instance histories.
result: pass
source: automated
coverage_id: 02-04-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh: nesturbator_load_corpus executed=66/expected=66; build/check/nesturbator_load_corpus --manifest: 66 rows and canonical SHA-256"

### 12. 02-04-D3 automated coverage
expected: >-
  The exact pinned Nesturbator source remains exercised through the public consumer route.
result: pass
source: automated
coverage_id: 02-04-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh: exact source marker 2338608ab184f040620a30d17756f5e06a42d4e3"

### 13. 02-05-D1 automated coverage
expected: >-
  The fixed 307 A/H/S/B/R/I/E/X classifications execute with literal statuses, and the inventory rejects missing, duplicate, malformed, unknown, or unrecognized-status records.
result: pass
source: automated
coverage_id: 02-05-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/nesturbator_load_corpus --all; marker executed=307/expected=307; ./scripts/check.sh; required nesturbator_load_corpus CTest"

### 14. 02-05-D2 automated coverage
expected: >-
  The focused S/E/X size, trainer, extent, and interaction partition executes 62 cases without advancing classification payloads.
result: pass
source: automated
coverage_id: 02-05-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/nesturbator_load_corpus --layouts; marker executed=62/expected=62"

### 15. 02-05-D3 automated coverage
expected: >-
  The manifest emits all 307 unique IDs in canonical order with a reproducible SHA-256 over the complete literal inventory.
result: pass
source: automated
coverage_id: 02-05-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/load-matrix-manifest-final.log; 307-row uniqueness/order/hash check; SHA-256 a0ab6fbfea293088c18f415c3a39085d075bc52690b890e2289c02d1976f6b11"

### 16. 02-05-D4 automated coverage
expected: >-
  Relevant pinned size, RAM, board, iNES implicit-RAM, trainer, and extent branches are mapped to rows; selected-profile unreachable boundaries are stated explicitly.
result: pass
source: automated
coverage_id: 02-05-D4
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: 02-LOAD-MATRIX.md B00-B50/R01-R08/I01-I03/S01-S09/E01-E05/X01-X04; verified Nesturbator cartridge.c size, RAM, board_profile_ok, and validate_image branches"

### 17. 02-05-D5 automated coverage
expected: >-
  The canonical local route requires the complete corpus and preserves the existing installed consumer and other required regression checks.
result: pass
source: automated
coverage_id: 02-05-D5
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/scripts-check-task2.log; ./scripts/check.sh; 15/15 CTests, relocated installed consumer, required results 16/16"

### 18. 02-06-D1 automated coverage
expected: >-
  All 21 valid allocation layouts are measured after a successful load, then every observed candidate allocation failure is checked against unloaded and battery-history state with ownership balance.
result: pass
source: automated
coverage_id: 02-06-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#nesturbator_load_allocations; build/check/ctest-output.log allocation_baseline and allocation_observation rows; ./scripts/check.sh; required result inventory build/check/required-results.tsv"

### 19. 02-06-D2 automated coverage
expected: >-
  Known executable battery content passes default and explicit configuration, replacement/reset, and the declared trainer variant with three literal frames.
result: pass
source: automated
coverage_id: 02-06-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#nesturbator_load_positives; build/check/ctest-output.log; P01, P03 and P05 assertion-complete markers"

### 20. 02-06-D3 automated coverage
expected: >-
  The normal H01-01 tracer passes; the wrong-status child reports expected 0 versus actual 1, and a real subject-only advance is detected as a media-byte change at offset 0.
result: pass
source: automated
coverage_id: 02-06-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#nesturbator_load_oracle_controls; cmake/ExpectNesturbatorLoadFailure.cmake; build/check/ctest-output.log; normal=pass, wrong-status=ordinary-mismatch, divergence=media-bytes offset=0"

### 21. 02-06-D4 automated coverage
expected: >-
  The canonical local route retains all regressions and verifies the relocated installed consumer and save/restart path on the selected macOS arm64 profile.
result: pass
source: automated
coverage_id: 02-06-D4
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: ./scripts/check.sh; build/check/ctest-output.log: 18/18 CTests and build/check/required-results.tsv: 19/19 required rows; build/check/relocation-reports/relocate-libfuturo-relocate.tNi3kP.txt; installed-consumer save/restart"

### 22. 02-07-D1 automated coverage
expected: >-
  The exact pinned parser/core and CPU object, both libfuturo test-library units, and the corpus consumer compile with ASan/UBSan and frame pointers; the corpus links the private instrumented archives.
result: pass
source: automated
coverage_id: 02-07-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#instrumentation_scope; build/check/instrumentation-scope.txt; ./scripts/check.sh; build/check/ctest-results.junit.xml#nesturbator_load_corpus"

### 23. 02-07-D2 automated coverage
expected: >-
  Normal libfuturo and Nesturbator compile records and archives have no sanitizer requirements or runtime references; the relocated installed consumer still links and runs.
result: pass
source: automated
coverage_id: 02-07-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#instrumentation_scope; build/check/instrumentation-scope.txt; build/check/required-results.tsv; build/check/relocation-reports/relocate-libfuturo-relocate.u85FCr.txt"

### 24. 02-07-D3 automated coverage
expected: >-
  The required local route retains the exact-pin public consumer, full parser corpus, and relocated installed save/restart proof.
result: pass
source: automated
coverage_id: 02-07-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#nesturbator_load_corpus; build/check/ctest-results.junit.xml#nesturbator_load_positives; build/check/required-results.tsv#installed_consumer_save_restart"

### 25. 02-08-D1 automated coverage
expected: >-
  The fixed selected-pin load matrix, allocation layouts, executable positives, and calibrated controls have passing evidence; the finite corpus does not itself close CORE-03.
result: pass
source: automated
coverage_id: 02-08-D1
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#nesturbator_load_corpus; build/check/ctest-output.log; build/check/ctest-results.junit.xml#nesturbator_load_allocations; #nesturbator_load_positives; #nesturbator_load_oracle_controls"

### 26. 02-08-D2 automated coverage
expected: >-
  The relocated installed public consumer checks seven selected refusals, immediate full-media preservation, three matched continuation frames, and P03 replacement/reset.
result: pass
source: automated
coverage_id: 02-08-D2
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/required-results.tsv#installed_consumer_load_refusal; build/check/relocation-reports/relocate-libfuturo-relocate.vfvy6W.txt"

### 27. 02-08-D3 automated coverage
expected: >-
  The required route retains serialized synchronous contract checks, separately proven installed rows, actual instrumentation scope, and fail-closed result controls.
result: pass
source: automated
coverage_id: 02-08-D3
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; source SUMMARY verification: build/check/ctest-results.junit.xml#contract_traceability; #required_result_controls; #instrumentation_scope; build/check/required-results.tsv"

### 28. 02-08-D4 automated coverage
expected: >-
  The source audit and phase verifier account for the accepted finite exact-pin parser partitions without claiming exhaustive parser safety.
result: pass
source: automated
coverage_id: 02-08-D4
verification: "Fresh ./scripts/check.sh; evidence/verify-2026-11-01/ctest-results.junit.xml and evidence/verify-2026-11-01/required-results.tsv; .planning/phases/02-real-core-session-and-defined-failures/02-SOURCE-AUDIT.md#verifier-closure-reconciliation; 02-VERIFICATION.md#core-03-and-real-01-probe-reconciliation"

## Summary

total: 28
passed: 28
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

None reported by UAT.

## Known Limits

- CORE-03 is verified for the accepted finite exact-pin parser scope. The finite 307-case corpus does not establish exhaustive parser safety.
- The hosted current-profile row is unsupported and was not run. No hosted allowance was renewed.
