---
phase: "07"
slug: silent-interactive-host
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-03"
---

# Phase 07 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Installed packages to native host | A separate macOS consumer resolves the moved libfuturo and exact-pinned core packages. | Package configs, archives, headers and executables |
| Caller content to selected core | The host bounds regular-file reads before load and passes owned bytes through the public API. | Caller-provided A78 content; absent from generated evidence |
| Guest output to presentation | Serial guest calls publish immutable snapshots consumed by AppKit. | INDEX8 pixels, bounded PCM scratch, logical input and timing |
| Child tests to canonical acceptance | The route accepts only fresh inventories, results, process facts and artifacts bound to the same run. | Sanitized relative references, hashes and exit facts |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-07-01 | Tampering | consumer package resolution | high | mitigate | Moved-path assertions, ambient decoys and blocked source/build/stage checks; installed consumer CMake and relocation report | closed |
| T-07-02 | Tampering | frame mailbox / queue owner | high | mitigate | Serial owner, immutable snapshots, coalesced invalidation and synchronized stop; tracer and display tests | closed |
| T-07-03 | Denial of service | trusted Muhtari call | low | accept | Trusted in-process model; no crash isolation or bounded cancellation claim | closed |
| T-07-04 | Denial of service | LFContentReader | high | mitigate | Same-descriptor regularity/extent checks, bounded exact read and boundary tests; `host_content` | closed |
| T-07-05 | Information disclosure | native errors and process output | high | mitigate | Generic errors, generated sentinels and sanitized retained reports; reader and route assertions | closed |
| T-07-06 | Tampering | failed-load retry lifecycle | high | mitigate | Stop barrier, single destruction, ownership counters and real retry; lifecycle and retry tests | closed |
| T-07-07 | Tampering | input publication | medium | mitigate | Fixed ten-control map from typed letters or US key positions, per-key alias hold tracking, synchronized sampling, and unmapped-event consumption; `host_input` and `host_input_session` | closed |
| T-07-08 | Denial of service | held controls after focus loss | medium | mitigate | Clear controls on all three focus-loss callbacks; native responder tests | closed |
| T-07-09 | Tampering | stop/reservation coordinator | high | mitigate | Shared linearization lock and both-order close/reservation tests; `host_timing` | closed |
| T-07-10 | Denial of service | deadline scheduling | medium | mitigate | Checked rational deadlines, one reservation and overdue skipping; scheduler controls | closed |
| T-07-11 | Tampering | late callbacks / snapshots | high | mitigate | Session generations and immutable coalesced mailbox; stale-callback tests | closed |
| T-07-12 | Tampering | pixel conversion and geometry | medium | mitigate | Literal channel oracle, native capture and raw/RGB mismatch controls; `host_display` | closed |
| T-07-13 | Denial of service | snapshot publication | high | mitigate | Latest-slot coalescing and one pending invalidation; stalled-delivery test | closed |
| T-07-14 | Tampering | host evidence validator | high | mitigate | Exact identity, inventory, marker, status and calibrated negative controls, including malformed PID | closed |
| T-07-15 | Repudiation | report provenance | medium | mitigate | Fresh process facts, hashes, source pins and sanitized relative paths; separate required result rows | closed |
| T-07-16 | Information disclosure | durable host records | high | mitigate | Generated fixtures only, output leak checks and relative report references | closed |
| T-07-17 | Tampering | production LFHostView pixel proof | high | mitigate | Matching generation/sequence capture, literal RGBA and actual-frame geometry oracle with corrupted-observation controls; relocated native smoke | closed |
| T-07-18 | Tampering | production-view report/log contract | high | mitigate | Exact marker required in report and digest-bound log, with missing/changed-marker controls; canonical evidence validator | closed |
| T-07-19 | Information disclosure | capture and diagnostics | medium | mitigate | Bounded in-memory capture, generated content and sanitized relative observations; relocated native smoke | closed |
| T-07-20 | Denial of service | smoke failure/exit | medium | mitigate | Bounded waits, owned-process cleanup and required child exit; relocated native smoke | closed |
| T-07-SC | Tampering | package installation | high | mitigate | Existing exact source pins only; no registry installs or new dependencies | closed |

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---|---|---|---|---|
| AR-07-01 | T-07-03 | Selected cores are trusted in-process libraries; a core fault can affect the host and a hung synchronous call can delay shutdown. Crash containment and bounded cancellation are explicitly deferred by project policy. | Approved Phase 7 threat model and maintainer project policy | 2026-11-03 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-03 | 17 | 17 | 0 | GSD security auditor; evidence review by orchestrator |
| 2026-11-03 | 17 | 17 | 0 | GSD security auditor; focused input-follow-up review |
| 2026-11-03 | 21 | 21 | 0 | GSD security auditor; Phase 07 Plan 07 review |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] The one accepted low-severity risk is documented above
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-03. The configured L1 audit closed 20 mitigations and documented one accepted low-severity risk. This is a tailored native-host level-1 reference, not an ASVS conformance claim. The ten spec-less assumptions and three descriptor-less prohibitions remain unresolved as directed by the Phase 7 plans.

## Security Audit 2026-11-03

| Metric | Count |
|---|---|
| Threats found | 21 |
| Closed | 21 |
| Open | 0 |

## Security Audit 2026-11-03

| Metric | Count |
|---|---|
| Threats found | 0 |
| Closed | 0 |
| Open | 0 |
