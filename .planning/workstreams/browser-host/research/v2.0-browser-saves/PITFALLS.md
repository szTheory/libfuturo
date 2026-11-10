# Browser Save Verification Pitfalls

**Scope:** BROWSER-01, one generated Muhtari API 8 battery save through the installed browser consumer and IndexedDB.  
**Researched:** 2026-11-10  
**Overall confidence:** MEDIUM — IndexedDB and Storage behavior is grounded in current W3C/WHATWG specifications; the cost and behavior of the proposed save scenario remain unmeasured because no tests were run.

## Recommendation

Extend the existing canonical `./scripts/check-browser-package.sh` route with one serial `browser-saves` scenario on the already pinned Chrome for Testing Headless Shell. Exercise the relocated public consumer, generated A78 fixture, real IndexedDB, and reload in the same isolated browser profile and localhost origin. Keep pure record/identity checks and report mutation controls in the existing Node contract suite that the script already runs before compilation. Do not add a browser framework, another workflow/job, retries, or an engine matrix for this one-route claim.

The browser scenario should prove: a known public SaveKey mutation is copied from the core; a single IndexedDB `readwrite` transaction completes; a fresh read returns the exact envelope and payload; and a reloaded document restores it before the first positive `lf_advance`, with the existing independent continuation oracle. The supported claim is orderly same-origin page reload in the same browser profile. It does not include eviction resistance, process restart, crash or power-loss recovery.

## Critical Pitfalls

### 1. Treating request success as a committed save

**What goes wrong:** The `put` request fires `success`, the UI changes to “Saved,” and the transaction subsequently aborts. A test that waits only for the request can pass while the old value remains stored. IndexedDB defines transaction `complete` as the successful-commit signal and requires abort to roll back transaction changes. [IndexedDB transaction lifecycle and abort](https://www.w3.org/TR/IndexedDB/#transaction-lifecycle), [commit and complete](https://www.w3.org/TR/IndexedDB/#committing-a-transaction)

**Prevention:** Keep the UI in `Saving` and do not advance the host’s accepted revision until the transaction `complete` event and a fresh readonly read verify the expected identity, revision, extent, and full payload. Prepare copied bytes and digests before opening the short transaction; do not `await` unrelated work while it is active.

**Acceptance:** Seed accepted record R1. Attempt R2, observe the real IndexedDB `put` request’s `success`, then call `transaction.abort()` in that request callback. Require `abort`, no `complete`, no R2 acknowledgment, and a new readonly transaction returning byte-for-byte R1. This actual-browser negative control calibrates the transaction oracle; a fake IndexedDB implementation alone is insufficient.

### 2. Making quota and storage denial tests depend on machine state

**What goes wrong:** Filling disk or IndexedDB to “force quota” is machine-dependent, slow, and can affect other work. `navigator.storage.estimate()` is advisory: quota varies and is not reserved for the next write. The Storage Standard starts local buckets in best-effort mode and allows user agents to clear best-effort buckets under storage pressure. [WHATWG Storage Standard: buckets and storage pressure](https://storage.spec.whatwg.org/#storage-buckets), [Chrome storage estimates](https://developer.chrome.com/blog/estimating-available-storage-space)

**Prevention:** Inject `QuotaExceededError` and open-denial failures through a narrow host storage-adapter seam. Keep that test explicitly labeled synthetic; it verifies error translation, unsaved UI, no acknowledgment advance, and preservation of R1, but does not claim actual quota exhaustion or eviction behavior. Do not silently fall back to `localStorage` or an unverified cache. A denied `persist()` request is not a failed transaction; BROWSER-01 does not need to request origin-wide persistent storage.

**Acceptance:** With R1 committed, inject one write rejection named `QuotaExceededError` and one database-open refusal. In each case require a visible non-saved/unavailable result, the prior accepted revision unchanged, and a fresh actual IndexedDB read returning R1 for the write-fault case. Do not fill the CI disk or report this as a real browser quota-limit test.

### 3. Restoring bytes by length or filename instead of exact identity

**What goes wrong:** A same-length different cartridge, changed profile/configuration, unsupported record format, or corrupted payload is imported as if it belonged to the current session. Updating or “repairing” the record during failed restore can destroy the only accepted save. BROWSER-01 remains a narrow host feature; v1.9 qualified one generated fixture and explicitly deferred persistent saves. [Archived v1.9 requirements](../../milestones/v1.9-REQUIREMENTS.md), [v1.9 roadmap](../../milestones/v1.9-ROADMAP.md)

**Prevention:** Validate the full key/envelope and payload before `lf_import_media`, and import before any positive guest advance. Keep content digest, core/build, profile, effective configuration, media identity, extent, envelope version, revision, and payload digest distinct. Refuse unknown/corrupt/inconsistent records without deleting or overwriting them; a missing record may start fresh.

**Acceptance:** In the browser route seed a valid record, then exercise (a) same byte length with different content identity, (b) a mismatched profile/media identity, (c) unknown format version, and (d) corrupt/truncated payload or digest. Each refusal must show zero battery-import calls and zero positive advances, leave the record unchanged, and allow a valid retry. Keep one test per materially distinct identity class rather than enumerating duplicate validation branches.

### 4. Depending on unload to finish the final write

**What goes wrong:** The page begins closing while a save is pending and its unload handler starts an asynchronous IndexedDB write that cannot be observed to completion. Chrome’s lifecycle guidance says termination callbacks are unreliable and in-progress work may be stopped; `unload` is deprecated and can also affect back/forward cache eligibility. [Chrome Page Lifecycle guidance](https://developer.chrome.com/docs/web-platform/page-lifecycle-api)

**Prevention:** Persist when the known battery generation changes, serialize/coalesce writes, and expose only the last transaction-complete revision as saved. Do not rely on `unload`/`beforeunload` as the write trigger or claim that an unload warning guarantees commit. Define pending-work behavior as “latest committed save survives; newer work may be lost.”

**Acceptance:** First commit R1. Use a test-only latch before opening the R2 transaction so CDP can assert `Saving`, reload the page, and confirm R1 is restored; then release the gate only in a separate non-reload control and prove R2 can commit. Independently use the real put-success/abort case above for a transaction already in flight. Do not make an arbitrarily timed reload race the only evidence; for a nondeterministic immediate-close probe, accept only exact R1 or exact committed R2, never a partial record, and never accept a false R2 acknowledgment.

### 5. Upgrades blocked by another open tab, or “fixed” by deleting the database

**What goes wrong:** A new connection requests a schema upgrade while another tab holds the old connection, leaving open pending or causing a reset/delete workaround to discard user saves. IndexedDB dispatches `versionchange` to old connections and `blocked` to the upgrade request if they remain open. Upgrade changes are transactional and roll back if the upgrade aborts. [IndexedDB upgrade algorithm](https://www.w3.org/TR/IndexedDB/#upgrade), [blocked event](https://www.w3.org/TR/IndexedDB/#open-a-database)

**Prevention:** Close the app’s connection on `versionchange`; surface a bounded, recoverable blocked state; never spin or delete/recreate the database. Keep BROWSER-01 schema version 1 minimal. Refuse a newer unknown database/envelope version without destroying records; put actual data migrations in a separately reviewed scope.

**Acceptance:** In a fresh test profile, keep the app’s v1 connection open and have a second same-origin page request a v2 upgrade. Verify the app connection observes `versionchange`, closes, the upgrade finishes, and the existing record remains. In a separate bounded control hold a non-cooperating connection open, require the requester to report `blocked`, then release it and verify progress without reset. If the first implementation has no forward migration behavior, treat v2 as an isolated protocol control and do not claim migration support.

### 6. Allowing a stale tab to overwrite the newer save

**What goes wrong:** Tab B reads R1, tab A writes R2, then B blindly writes its stale copy and silently loses the newer value. IndexedDB serializes overlapping readwrite transactions, but that alone does not protect an application-level read performed before its write transaction.

**Prevention:** Compare the expected host revision against the current record inside the same short `readwrite` transaction that conditionally writes. If BROWSER-01 supports concurrent tabs, report a conflict and preserve the newer row; otherwise explicitly constrain the feature to one active writer per identity.

**Acceptance:** Open two same-origin pages at R1. Commit R2 from A; make B attempt a write carrying its stale expected revision R1. Require B’s compare-and-write to refuse and a fresh read to return exact R2. This is one real browser scenario, not a stress test.

### 7. Leaking local content or save data through reports

**What goes wrong:** A filename, local path, content hash, save bytes, or IndexedDB dump is serialized into console/network output or the evidence report. A content digest can identify known content even though it is not the original bytes. The v1.9 host already checks private filename/path markers, request method/URL, browser storage, and generated report material; persistence must extend that boundary rather than logging raw records. [v1.9 browser qualification code](../../milestones/v1.9-phases/03-browser-qualification-and-linux-ci/03-05-SUMMARY.md), [save feature privacy boundary](FEATURES.md)

**Prevention:** Persist only battery bytes and minimum identity metadata in IndexedDB. Keep filenames, local paths, ROM bytes, per-session content identity, and save payloads out of requests, URLs, console, test reports, CI logs, and screenshots. Emit booleans, error classes, revision/length, generated fixture identity, and artifact digests only where needed to prove the test source/artifact.

**Acceptance:** Use the generated fixture with sentinel private filename/path values; instrument browser requests and console, then scan the final scenario report, aggregate, runner/browser logs, and captured artifacts for those sentinels and raw save bytes. Require no upload or non-GET content request, and no save envelope or per-session identity in emitted evidence. The existing report may retain the fixed generated fixture digest in its established fixture-provenance field; do not echo the save-key/content identity or payload digest elsewhere. Do not add real user files to fixtures. A passing synthetic privacy sentinel is evidence against tested leak paths, not a general security audit.

## Smallest Shift-Left Verification and CI Plan

1. **Before the Emscripten build:** Extend the existing Node contract-test discovery in `scripts/check-browser-package.sh` with envelope validation, exact-key mismatch/corruption cases, expected-revision/CAS logic, failure-state transitions, and aggregate/report refusal mutations. These tests stay deterministic and cheap and should fail before compilation.
2. **Inside the canonical pinned-browser route:** Add one serial `browser-saves` scenario to the existing aggregate. Reuse the already built/relocated public consumer and one isolated Chrome profile; use multiple same-origin pages inside that scenario for reload and stale-tab/upgrade controls. Keep actual IDB success/reload/abort separate from synthetic quota/open-denial injection. Record sanitized outcomes and per-scenario elapsed time; do not retry required scenarios.
3. **Hosted CI:** Continue one required Linux Chrome for Testing row running the same no-argument script and keep the native macOS gate separate. Current v1.9 evidence records about 134 seconds hosted browser time: 20.49 seconds browser setup and 46.86 seconds serial scenarios. The save-route increment is unmeasured. Add no extra job, browser matrix, sharding, or cache until a repeated timing comparison identifies a worthwhile improvement; preserve source and artifact identity, first-attempt failures, and fail-closed missing/skip/cancel reporting.

This extends the existing qualification boundary without repeating the existing frame/input/audio/lifecycle suite. `docs/bootstrap/verification.md` requires a real consumer/browser for browser claims, fresh state for persistence, a calibrated error control, and the same canonical command locally and in CI.

## Phase-Specific Decisions and Limits

- The draft [ARCHITECTURE.md](ARCHITECTURE.md) recommends `durability: "strict"`, while [STACK.md](STACK.md) recommends the browser default for the reload contract. Resolve this before implementation. For orderly reload only, default durability plus transaction `complete` and exact readback is the smaller contract; Chrome changed its default to `relaxed` in Chrome 121. `strict` is a hint with latency/power cost, not a power-loss guarantee. [Chrome IndexedDB durability](https://developer.chrome.com/blog/indexeddb-durability-mode-now-defaults-to-relaxed), [IndexedDB durability hints](https://www.w3.org/TR/IndexedDB/#transaction-durability)
- Privacy wording in the draft [FEATURES.md](FEATURES.md) says the selected content digest never appears in qualification evidence, while the established v1.9 route reports the fixed generated fixture digest as source provenance. Keep that known fixture-provenance field; do not expose any per-session save identity or payload digest in new evidence. If the exact raw digest must be absent even for the public fixture, revise the existing route’s report contract before planning BROWSER-01.
- The pinned browser row already uses a digest-pinned Chrome for Testing build, and Chrome documents version-pinned CfT as its reproducible automation path. This BROWSER-01 proof does not need a second engine or browser automation dependency. [Chrome automation and testing](https://developer.chrome.com/docs/automation-and-testing)
- Same-profile page reload is not browser-process restart, crash recovery, persistence against eviction, or cross-profile/origin migration. Storage remains best-effort unless the origin receives a persistent-storage grant; even that does not prevent user clearing. [WHATWG Storage Standard: persistence and pressure](https://storage.spec.whatwg.org/#persistence-permission)

## Sources

- Project requirements and boundaries: [v1.9 requirements archive](../../milestones/v1.9-REQUIREMENTS.md), [v1.9 roadmap](../../milestones/v1.9-ROADMAP.md), [v1.9 milestone audit](../../milestones/v1.9-MILESTONE-AUDIT.md), and [maintainer workflow](../../../../../.planning/WORKFLOW.md).
- [Project verification principles](../../../../../docs/bootstrap/verification.md) and [`scripts/check-browser-package.sh`](../../../../../scripts/check-browser-package.sh) — consumer boundary, pre-build tests, canonical CI route, identity controls, timing, and current host checks.
- [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/) — request versus transaction completion, abort rollback, transaction lifetime, quota errors, `versionchange`, and `blocked` upgrade behavior.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) — quota, best-effort/persistent modes, permission, and storage-pressure behavior.
- [Chrome Page Lifecycle API](https://developer.chrome.com/docs/web-platform/page-lifecycle-api) — termination/freeze limits and why unload is not a reliable save transaction boundary.
- [Chrome for Testing automation overview](https://developer.chrome.com/docs/automation-and-testing) — pinned browser binaries for reproducible browser automation.
- [Chrome IndexedDB durability change](https://developer.chrome.com/blog/indexeddb-durability-mode-now-defaults-to-relaxed) — relaxed default since Chrome 121 and the performance/durability trade-off.
- Local CI measurements: `../../milestones/v1.9-phases/03-browser-qualification-and-linux-ci/03-HOSTED-EVIDENCE.md` (about 134s hosted browser route; no cache/sharding opportunity was demonstrated).

---
*No source files were changed and no tests were run for this focused research task.*
