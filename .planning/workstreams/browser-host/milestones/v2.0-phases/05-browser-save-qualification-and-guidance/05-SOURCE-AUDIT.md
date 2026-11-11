# Phase 5 Plan Source Audit

Every Phase 5 goal, requirement, research recommendation, and locked decision is assigned to one of the three plans. Deferred ideas remain excluded per `05-CONTEXT.md`.

| Source | ID | Item | Plan | Status | Notes |
|---|---|---|---|---|---|
| GOAL | — | Reproduce and assess save/reload through relocated public consumer and required pinned Chrome Linux route with strict aggregation and accurate guidance | 05-01, 05-02, 05-03 | COVERED | End-to-end route, failure/aggregate controls, guide, full current-source run |
| REQ | VERIFY-03 | Real IndexedDB save/readback/reload/restore, abort, identity/refusal, privacy, stale writer, selected-save deletion, strict required Linux aggregation | 05-01, 05-02, 05-03 | COVERED | Browser scenario, Node mutations, canonical full route |
| REQ | DOC-02 | Exact route, reselection, identity/refusal/deletion, and best-effort storage guidance | 05-03 | COVERED | Existing single consumer guide and executable docs contract |
| RESEARCH | — | Native IndexedDB transaction completion/readback and reload oracle | 05-01 | COVERED | Actual browser path with pinned MIT battery fixture, 1/1 restore, and 2/2 continuation |
| RESEARCH | — | Browser-native abort rollback and same-origin stale writer | 05-02 | COVERED | One-shot put wrapper and two-page R1/R2 control |
| RESEARCH | — | Real refusal/deletion and privacy sentinels; retain broad storage error injection in Node contracts | 05-02 | COVERED | Selected-row preservation, no quota exhaustion, no production test interface |
| RESEARCH | — | Exact serial scenario identity, fail-closed aggregate, and timing validation | 05-01, 05-02 | COVERED | Inventory registration followed by strict mutations |
| RESEARCH | — | Current-source relocated consumer and existing Linux workflow route | 05-01, 05-03 | COVERED | Focused tracer plus canonical no-argument build/route |
| RESEARCH | — | Consumer guide and measured CI critical-path review | 05-03 | COVERED | Documentation contract and timing evidence review |
| CONTEXT | D-01 | Dedicated serial `host-saves` within existing inventory/consumer/browser/job; no job/dependency/row/retry | 05-01 | COVERED | Inventory, selector, canonical path, one-attempt execution |
| CONTEXT | D-02 | Verify pinned battery-fixture manifest, license, size, and digest; commit/readback before same-target reload; reselect the same diagnostic | 05-01 | COVERED | Dedicated real-browser tracer; existing generated input/audio fixture remains unchanged |
| CONTEXT | D-03 | Restore full-span 1/1 before positive advance, continue to 2/2, and emit sanitized output only | 05-01 | COVERED | Explicit restore ordering, independent oracle checks, and privacy allowlist |
| CONTEXT | D-04 | One-shot actual IndexedDB put abort and prior-row fresh-read preservation | 05-02 | COVERED | Browser-child-only test wrapper; no production API |
| CONTEXT | D-05 | Two same-origin pages, stale R1 conflict after R2; refusal does not mutate | 05-02 | COVERED | Native IndexedDB concurrency and refusal assertions |
| CONTEXT | D-06 | Delete selected save while preserving another identity | 05-02 | COVERED | Explicitly closes Phase 4 browser acceptance gap; BROWSER-07 implementation stays Phase 4 |
| CONTEXT | D-07 | Privacy sentinels and fixed fixture digests only in their public provenance fields | 05-02 | COVERED | Browser surface checks plus aggregate allowlist mutation |
| CONTEXT | D-08 | Broad open/write/quota faults remain fast Node controls; no quota exhaustion | 05-02 | COVERED | Existing consumer contracts retained |
| CONTEXT | D-09 | Exact-order strict aggregation rejects invalid/missing results and covers timing/count | 05-01, 05-02 | COVERED | Registration then mutation tests and timing schema |
| CONTEXT | D-10 | Existing guide is single source; exact claims and explicit exclusions | 05-03 | COVERED | Guide and docs contract |
| CONTEXT | D-11 | Measure route before optimization; keep existing one-job route, no unmeasured CI changes | 05-03 | COVERED | Full-route timing review and no-infrastructure-change boundary |

No planned item is missing. The CONTEXT deferred ideas are excluded from the plans.
