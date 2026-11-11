# Requirements: libfuturo

**Milestone:** v2.0 Browser Battery Save Persistence  
**Defined:** 2026-11-10  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v2 Requirements

### Browser Battery Persistence

- [ ] **BROWSER-01**: For the exact qualified Muhtari API 8 browser route, the host automatically persists changed battery media to same-origin IndexedDB using the public media-copy boundary, binding the record to content and core/profile/configuration/media identity. It reports a save only after the write transaction completes and an exact fresh readback succeeds.
- [ ] **BROWSER-05**: After a page reload, a user can reselect the same local content and the browser host validates and imports its matching battery save before the first positive guest advance; absent saves allow a fresh session, while invalid or incompatible records are refused without mutating the live instance or replacing the stored record.
- [ ] **BROWSER-06**: Open, write, quota, aborted-transaction, or stale-tab failures before commit leave the previously committed save intact and do not advance saved status; concurrent replacements are guarded by a host-owned revision check inside the IndexedDB transaction. If a transaction completes but exact fresh readback mismatches, the host withholds acknowledgment and reports an uncertain result; because the atomic replacement has committed, it does not claim that the previous row was preserved.
- [ ] **BROWSER-07**: A user can delete the save for the currently selected exact identity without deleting records for other identities.

### Verification and Documentation

- [ ] **VERIFY-03**: The canonical browser route exercises real IndexedDB save, readback, reload and restore in the existing pinned Chrome consumer, plus deterministic transaction-abort, identity/refusal, privacy, stale-writer, and scoped-deletion controls that preserve unrelated records; its required Linux CI job rejects missing, failed, skipped, cancelled or mismatched results without retrying the scenarios.
- [x] **DOC-02**: Consumer documentation explains the exact qualified save route, local content re-selection, storage identity and refusal behavior, deletion, and the limits of best-effort browser storage; it makes no crash/power-loss, eviction-resistance, backup, sync, cross-browser or snapshot claim.

## Out of Scope

| Feature | Reason |
|---------|--------|
| A new LibFuturo C API, ABI or core-owned storage function | The host already owns media bytes, persistence and user-data policy. This milestone qualifies a consumer implementation of that contract. |
| ROM/content byte or private filename/path storage | Only a content digest is allowed in local IndexedDB identity metadata; user media and private identifiers stay out of persistence, requests, URLs, evidence, logs and telemetry. |
| Export/import, sync, accounts, save library or cross-origin migration | These require separate user workflows, portability and compatibility policy. |
| Crash, power-loss, abrupt browser termination, or eviction resistance | IndexedDB transaction completion and readback qualify the scoped reload route; browser storage remains best-effort and user-clearable. |
| Machine snapshots, durable host revisions, or machine-state portability | Battery media saves remain distinct from machine snapshots and host-owned durable acknowledgments. |
| Other cores, games, browsers, operating systems, mobile, hardware audio, or broad Wasm claims | Qualification remains limited to the exact v1.9 Muhtari API 8 fixture and pinned Chrome Linux/amd64 browser row. |
| Nesturbator/NES gate changes, sibling-repository operations, or publication | The v1.3 external gate is independent and remains blocked; PR #1 is still draft/unmerged and no software release is selected. |

## Traceability

Every v2 requirement will be assigned to exactly one phase in the [v2.0 roadmap](ROADMAP.md). Status remains pending until implementation and verification establish completion.

| Requirement | Phase | Status |
|-------------|-------|--------|
| BROWSER-01 | Phase 4 | Pending |
| BROWSER-05 | Phase 4 | Pending |
| BROWSER-06 | Phase 4 | Pending |
| BROWSER-07 | Phase 4 | Pending |
| VERIFY-03 | Phase 5 | Pending |
| DOC-02 | Phase 5 | Complete |

**Coverage:** 6 v2 requirements; 6 mapped; 0 unmapped; 0 duplicate phase assignments.

---
*Requirements defined: 2026-11-10*  
*Research: [v2.0 browser-save synthesis](research/v2.0-browser-saves/SUMMARY.md)*
