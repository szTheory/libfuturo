# Phase 7 — Plan Source Audit

Planning uses the current pinned code and tracked analogs. Discovery level 0 applies to established C, CMake, shell, save-envelope, installed packaging and reporting seams, with no added dependencies or external integrations. Estimate calibration returned factor 1, confidence low, with no samples. Source plans precede installed and canonical plans because the consumer, CMake registrations and actual route evidence are shared prerequisites. The seven tasks touch at most five owned files each. Preserve the broadly dirty checkout, prior captures and existing user changes throughout execution.

| Source | ID | Behavior or constraint | Coverage |
|---|---|---|---|
| GOAL | Phase 7 | Across-process selected CGB MBC1 persistence with live guest and prior-record preservation | 01 T1, 02 T1–2, 03 T3 |
| GOAL | Success 1 | Exact profile revision and admission/refusal | 01 T1–2 |
| GOAL | Success 2 | Caller-buffered, whole-span exact/timed media copy/import | 01 T1–2 |
| GOAL | Success 3 | Independent checkpoints, bad-envelope refusal and orderly recovery | 01 T1, 02 T1–2 |
| GOAL | Success 4 | Real current source/relocated evidence and strict canonical gate | 02 T2, 03 T1/T3 |
| GOAL | Success 5 | Existing compatibility, immutable API/ABI/pins, bounded documentation | 01 T2, 02 T2, 03 T1–3 |
| REQ | PROFILE-11 | Revision 3 and profile/configuration | 01 T1–2 |
| REQ | CONTENT-05 | Exact tuple, unsupported neighbors, preserved active guest | 01 T1–2 |
| REQ | MEDIA-07 | Separate caller-owned extent/identity, full export and generation | 01 T1–2 |
| REQ | MEDIA-08 | Exact timed import and caller/guest preservation | 01 T2 |
| REQ | SAVE-10 | Complete source record, distinct restorer, pre-advance import and literal continuation | 01 T1, 02 T1 |
| REQ | SAVE-11 | Corrupt/foreign record refusal before import and preserved guest/record | 02 T1–2 |
| REQ | SAVE-12 | Failed pre-rename replacement, retained previous record and fresh reader | 02 T1–2 |
| REQ | CONS-07 | Independently built source/install consumers, per-process denial and exact evidence | 02 T2, 03 T1/T3 |
| REQ | COMPAT-07 | Default-off, GabbaBoy and Muhtari compatibility checks, immutable interface/pin | 02 T2, 03 T1/T3 |
| REQ | CHECK-03 | Canonical CTest and report inventory, missing/failed/skipped/stale/mismatch refusals, existing CI | 03 T1/T3 |
| REQ | DOC-07 | Guide, support record and fixture provenance, limited local qualification | 03 T2–3 |
| RESEARCH | Admission and identity | Exact CGB mode/type/extents/flags, revision 3 before admission, probe before replacing | 01 T1–2 |
| RESEARCH | Standalone fixture | Separate builder/checker/oracle/output identity, literal digest, full span and checkpoints | 01 T1–2, 03 T2 |
| RESEARCH | Compile ordering | Cheap header and digest, configured pin/build identity, changed source and installed objects, then longer route | 01 T1–2, 02 T2, 03 T1/T3 |
| RESEARCH | Save helpers | Shared host envelope, separate refusal/bad-oracle/recovery controls and fresh PIDs | 01 T1, 02 T1–2 |
| RESEARCH | Installed inputs and denial | Stage exact sources under moved package, compile against installed headers and preserve parent access | 02 T2 |
| RESEARCH | Evidence and timing | Actual emitted bytes, exact current input/core/artifact/target binding, adversarial validation, historical separation, background checks and timing | 02 T2, 03 T1–3 |
| RESEARCH | Stop and evidence limits | Pinned-core refusal stops route, no widening claim, no code outside the scoped repository work | 01 T1, 03 T2–3 |
| CONTEXT | D-01 | Exact native tuple and pre-replacement rejection | 01 T1–2, 03 T2 |
| CONTEXT | D-02 | Distinct identity, revision 3, same API/ABI and envelope | 01 T1–2, 03 T1–2 |
| CONTEXT | D-03 | Independent core-free fixture and full-span byte oracle | 01 T1–2, 02 T1, 03 T2 |
| CONTEXT | D-04 | Host record validation and atomic replacement, fresh import before positive advance | 01 T1, 02 T1–2, 03 T2 |
| CONTEXT | D-05 | Current exact source/install, target and child path isolation | 02 T2, 03 T1–3 |
| CONTEXT | D-06 | Existing default-off, mapper, compatibility and sequential API routes, no new pin or CI topology | 01 T2, 02 T1–2, 03 T1–3 |
| CONTEXT | D-07 | Fixture-level result and exact pinned-core stop | 01 T1, 03 T2–3 |
| CONTEXT | D-08 | Ordered preflights, background runs, bounded diagnosis/retry | 01 T1–2, 02 T1–2, 03 T1–3 |

All source items are covered. Deferred/out-of-scope work does not appear as a deliverable.

## SPEC-less probe disposition

The fallback supplied 18 rows from 11 requirements, including five unclassified rows. Nine typed edges have explicit acceptance criteria. The remaining nine rows are flagged assumptions in plan must-haves. No unclassified row was inferred from unrelated behavior, and no backstop is needed for explicit checks.

| Requirement | Probe row | Acceptance or flagged-assumption location |
|---|---|---|
| PROFILE-11 | concurrency | 01 T2 and must-haves, compare separately owned serialized instances |
| CONTENT-05 | unclassified | 01 must-haves assumption, alongside exact-mode and neighboring tuple checks |
| MEDIA-07 | adjacency | 01 T2 and must-haves, exact and off-by-one capacity with sentinels |
| MEDIA-07 | empty | 01 T2 and must-haves, zero capacity preserves contractual outputs |
| MEDIA-07 | ordering | 01 T2 and must-haves, retained copy and generation across ordered writes, zero-work and imports |
| MEDIA-08 | unclassified | 01 must-haves assumption, where capacity and timing are allocated explicitly to the public calls |
| SAVE-10 | unclassified | 01 must-haves assumption, with actual distinct processes and literal checkpoints |
| SAVE-11 | idempotency | 02 T1 and must-haves, repeated refused import attempt preserves prior bytes and guest |
| SAVE-11 | concurrency | 02 must-haves assumption, serialized instance and private save-directory contract |
| SAVE-12 | idempotency | 02 T1 and must-haves, repeated fresh reads leave the retained record and acknowledgment unchanged |
| SAVE-12 | concurrency | 02 must-haves assumption, failed writer exits before a fresh reader resumes |
| CONS-07 | boundary | 02 T2 and must-haves, parent access and child denial over three exact path classes |
| CONS-07 | precision | 03 T1 and must-haves, exact source/fixture/artifact identity and wrong-source/hash controls |
| CONS-07 | idempotency | 03 T1 and must-haves, repeated validation is read-only and returns the same result |
| CONS-07 | concurrency | 02 must-haves assumption, sequential routes and source drift detection |
| COMPAT-07 | concurrency | 02 must-haves assumption, sequential runs and preserved serialized public contract |
| CHECK-03 | unclassified | 03 must-haves assumption, with missing/failed/skipped/stale and exact-source controls |
| DOC-07 | unclassified | 03 must-haves assumption, with evidence-bound documentation assertions |

Prohibition recall asked per requirement what the feature could silently become beyond the user's stated bounds. It raised revision overclaim, silent wider mapper eligibility, replay under another mapper's identity, acceptance of partial records, a misleading exactness or durability claim, shared-process evidence passed off as restart, unacknowledged overwrite, non-relocated binary substitution, republishing preexisting evidence as current, package enablement drift, hidden fixture acquisition, and implicit retail/hardware support. Precision found these were already explicit locked constraints or normal guard/oracle correctness covered above. Disclosure of save bytes or path escape falls under established repository data policy and the threat model's caller/save/path boundaries. No additional bespoke prohibition survived precision, so no descriptor or verification claim was minted.

## Planning hooks and baselines

The API detector fired on local API compatibility wording. See the reasoned [coverage declaration](COVERAGE.md). The assumption-delta scan fired on “second” checkpoint and existing “optional” packaging. Plan 03 records why the primary profile/configuration and loaded content/media identity model stays intact. No database schema-push surface exists. ASVS level 1 and blocking-high security register entries are phase-unique except for the reserved dependency row.

The existing configured `build/gabbaboy` cache matches this checkout, uses Unix Makefiles and has the named adapter/source-consumer object rules. GabbaBoy and Muhtari are enabled, with API 7. Plans require checking current actual native identity before running. Read-only source inspection found no Phase 7 MBC1 identity or qualification link in the public documentation and no registered CGB MBC1-specific test case. New positive checks must fail without those deliverables. Current aggregate controls and old CGB report markers require careful synchronization with shared behavior revision 3. No product checks were run during planning.
