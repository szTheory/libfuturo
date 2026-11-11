# Phase 4 Plan Source Audit

All in-scope sources are assigned to executable plans. Real IndexedDB reload/failure qualification, CI aggregation and consumer documentation are explicitly Phase 5 (`VERIFY-03`, `DOC-02`), not omitted Phase 4 work.

| Source | ID | Feature / decision | Plan | Status | Notes |
|---|---|---|---|---|---|
| GOAL | — | Continue the exact API 8 browser session after orderly same-origin reload, with truthful save status and refusal/failure behavior | 04-01, 04-02, 04-03 | COVERED | Copy seam, matching restore/autosave, then failure and deletion expansion |
| REQ | BROWSER-01 | Automatically persist changed battery media through public copy boundary with exact identity and completion/readback acknowledgment | 04-01, 04-02, 04-03 | COVERED | Probe/copy, happy path, transaction and status rules |
| REQ | BROWSER-05 | Validate and import matching record before positive advance; missing starts fresh; incompatible record is preserved/refused | 04-02, 04-03 | COVERED | Full identity and pre-start restore gate |
| REQ | BROWSER-06 | Pre-commit failure preservation and in-transaction stale-writer revision check; post-commit readback mismatch withholds acknowledgment | 04-03 | COVERED | Deterministic contract tests; real IDB abort/stale-tab proof is Phase 5 |
| REQ | BROWSER-07 | Delete only the selected exact identity | 04-03 | COVERED | Explicit control, transaction completion, unrelated-record assertion |
| RESEARCH | — | `guest_generation` arrives with `lf_copy_media`; bound per-advance copy path and coalesce writes only on generation change | 04-01, 04-02 | COVERED | Early targeted pinned-Chrome measurement; no extra scenario/job |
| RESEARCH | — | Identity-bound bounded record, restore ordering, native IndexedDB, default durability, transaction `complete` plus exact fresh readback | 04-02 | COVERED | No ROM/path persistence, runtime dependency, or false ack |
| RESEARCH | — | Preserve prior record on refusal and pre-commit open/quota/write/abort/stale-revision failure; withhold acknowledgment on post-commit readback mismatch | 04-03 | COVERED | Single-row atomic replacement; no false acknowledgment for an uncertain readback; real transaction abort/stale-tab proof is Phase 5 |
| RESEARCH | — | Scoped delete, truthful user-visible status, best-effort storage limits | 04-03 | COVERED | No retention or recovery promise beyond accepted scope |
| CONTEXT | — | Inspect media after successful guest advances with reusable bounded buffer; keep storage out of guest timing | 04-01, 04-02 | COVERED | Directly grounded in public API behavior |
| CONTEXT | — | Restore exact matching identity before Start; refusal does not mutate or overwrite | 04-02, 04-03 | COVERED | Missing record remains a fresh session |
| CONTEXT | — | Native IndexedDB, transaction-complete/readback status, CAS, failure preservation and scoped delete | 04-02, 04-03 | COVERED | No new SDK API/dependency |
| CONTEXT | — | Cheap Node contract tests in Phase 4; recurring pinned-Chrome IDB acceptance in Phase 5 | 04-01, 04-02, 04-03 | COVERED | Phase boundary retained |
| CONTEXT | — | Agent discretion limited to internal helper and accessible control details | 04-02, 04-03 | COVERED | No generic storage abstraction |

## Explicitly Deferred or Later-Phase Items

- Actual same-origin IndexedDB reload, request-success-then-abort, two-tab stale-write, privacy sentinel and delete integration route belongs to Phase 5 `VERIFY-03`.
- Consumer guidance and best-effort storage wording belongs to Phase 5 `DOC-02`.
- Export/import, sync, snapshots, crash/power-loss recovery, eviction resistance, other browsers/cores/platforms, and release/publication are explicitly out of v2.0 scope.
