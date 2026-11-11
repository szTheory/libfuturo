# Browser Battery Save Architecture

**Project:** libfuturo — BROWSER-01  
**Researched:** 2026-11-10  
**Confidence:** MEDIUM overall; IndexedDB transaction facts are cross-checked against the W3C specification and MDN, while browser retention and future core save compatibility remain profile-specific.

## Recommendation

Use one origin-scoped IndexedDB database with a single `battery-saves` object store. Store one immutable, versioned record per exact save identity and slot. Validate the entire envelope and payload before importing or replacing it. Replace a record in one short `readwrite` transaction, compare a host-owned revision inside that transaction to reject stale tabs, and acknowledge a save only from the transaction's `complete` event.

Start with database schema version 1 and save-envelope format version 1. Do not migrate or discard unknown save formats in BROWSER-01: refuse restore, retain the stored bytes, and report that the running build cannot use them. Treat a completed transaction as “saved in this browser origin,” not as backup, protection from browser eviction, or a machine snapshot.

## Existing Boundary and Data Flow

The browser consumer currently loads a selected local file into a bounded Wasm buffer, uses public `lf_load`/`lf_advance`, and drops battery changes on stop. The UI and guide explicitly say there is no browser save path. The public API already has the needed media seam: `lf_copy_media` copies an exact loaded media span into caller-owned storage and returns `identity`, `extent_bytes`, and a profile-defined `guest_generation`; `lf_import_media` imports into the matching loaded span before the first positive advance. `guest_generation` is not a host revision or durability acknowledgment. See `include/libfuturo/libfuturo.h`, `src/muhtari_adapter.c`, `tests/web-consumer/consumer-host.js`, and `docs/browser-host.md`.

```text
selected content ── bounded read + SHA-256 ──> identity tuple
      │                                          │
      └── public lf_load                         ├── IndexedDB lookup
                                                 └── validate envelope/digest
                                                      │
                                               lf_import_media before advance

serialized guest advance ── lf_copy_media ── owned byte copy ── digest
                                                               │
                                  short readwrite transaction: revision check + put
                                                               │
                                            `complete` → acknowledge accepted revision
```

The C API is an in-process boundary, not sandboxing. IndexedDB is a browser storage mechanism, not a remote account or backup service. Keep battery media separate from snapshots and host-managed revisions, as required by `docs/bootstrap/architecture.md` and `.planning/PROJECT.md`.

## Identity and Record Schema

IndexedDB is already scoped to the browser's storage origin. Use a fixed database name such as `libfuturo-user-saves`, schema version `1`, and one store named `battery-saves`. Use a compound array key rather than a filename or user-visible path:

```text
[1, core_id, build_id, api_revision, behavior_revision,
 profile_id, effective_configuration_id, media_identity,
 media_extent_bytes, content_sha256, slot_id]
```

Populate core/profile/configuration/media fields from the selected public profile and successful `lf_copy_media` result. Hash the already size-checked, user-selected content bytes with SHA-256; do not use filename, file size, or a non-cryptographic checksum as the content identity. The public `lf_profile` exposes core/build/API/behavior/profile/configuration identity; it does not expose an ABI revision field, so do not invent one. The save key should be conservative: require exact `build_id` until a core/profile explicitly declares a stable battery-media compatibility identity. This can orphan saves after a core build update, but prevents silently importing bytes under an unproven format. A later explicit compatibility declaration can relax that rule.

Store one structured-clone record at that key:

| Field | Meaning |
|---|---|
| `formatVersion: 1` | Host envelope format; independent of the IndexedDB schema version. |
| `identity` | The full tuple above, repeated and checked against the key. |
| `revision` | Host-owned monotonically increasing accepted-save revision; used for multi-tab conflict detection. |
| `guestGeneration` | The core-reported token observed by `lf_copy_media`; diagnostic/change signal only, never an acknowledgment. |
| `payload` | An exact-length `ArrayBuffer` copy returned by `lf_copy_media`. |
| `payloadSha256` | Digest for corruption/mismatch detection, not proof of who wrote the record. |
| `savedAt` | Optional local timestamp for display/diagnostics; not part of identity or correctness. |

Keep the record bounded by the selected profile's declared media extent and an application maximum. Do not store the ROM bytes, local filename, path, or unrelated profile data. The selected Muhtari media extent is small, but the implementation must use the public reported extent rather than hard-code a size for all profiles.

## Restore, Save, and Replacement Rules

### Restore

1. Validate profile/build/configuration before content access, then read and hash the bounded content. Load it through `lf_load`.
2. Read only the exact matching save key in a `readonly` transaction. Keep a copy of the result and wait for the read transaction's `complete` event before deciding it is an accepted record.
3. Validate `formatVersion`, all identity fields, exact extent, configured maximum, payload type/length, and payload digest. Unknown versions, identity mismatches, corrupt/truncated payloads, or unavailable storage produce a refusal with no database write and no `lf_import_media` call.
4. Import only after full validation and before the first positive `lf_advance`. If `lf_import_media` refuses, preserve the stored candidate and live media/continuation state. Do not treat a rejected record as permission to clear it.

### Save

After each serialized guest advance, call `lf_copy_media` into a reusable bounded buffer because this API returns `guest_generation` only as part of the copy. Measure the per-advance copy cost in the pinned browser route; only a changed generation queues asynchronous persistence. Copy any changed bytes out of Wasm before starting asynchronous work; never retain a view into Wasm memory across an `await`. Compute the payload digest before opening the IndexedDB transaction. Then open one short `readwrite` transaction on `battery-saves`, read the current record, and compare its host `revision` with the session's expected revision. In the request success callback, issue `put(newRecord, key)` only when the revisions match; do not await unrelated promises while the transaction is active. Set the new revision in memory and show “Saved” only after `transaction.complete`.

If another tab has committed a newer revision, abort the stale writer and report a conflict; do not overwrite silently. If a `put` request succeeds but the transaction later aborts, do not acknowledge it. The IndexedDB specification says a successful request is provisional, `complete` follows a successful transaction commit, and abort reverts all changes. A single-record atomic replacement therefore leaves the prior accepted record intact on request/commit failure. Never delete the old save to make room before trying the replacement.

For active play, coalesce pending saves to the newest copied media while one write is in flight; expose `Saving…`/`Saved`/`Save failed`/`Conflict` state. Do not rely on `pagehide` or `beforeunload` to perform the last write: browsers can terminate pages before an unload-started transaction completes. Warn if a write is pending, and explain that sudden termination may lose changes since the last acknowledged revision. A user-visible manual “Save now” action is a useful way to let a user wait for an explicit acknowledgment.

## Transaction, Upgrade, and Storage Failure Behavior

| Condition | Required response |
|---|---|
| Request success, transaction still pending | Keep state `Saving`; no success message or updated accepted revision yet. |
| Transaction `complete` | Commit the host revision and acknowledge the exact envelope digest/revision written. |
| Request error, `abort`, disk/write error, or `QuotaExceededError` | Report unsaved; do not update accepted revision. An aborted transaction must leave the previous value untouched. Keep the live session usable only with a clear unsaved-state indicator. |
| Revision mismatch from another tab | Abort this write; preserve the stored revision and ask the stale session to reload/restore or choose a deliberate conflict action. |
| IndexedDB open denied/unavailable or unexpected connection close | Mark persistence unavailable. Never report a durable save; do not silently fall back to localStorage or an unverified cache. |
| `navigator.storage.persist()` denied | Continue with ordinary best-effort IndexedDB if transactions work; disclose that browser-managed eviction remains possible. Permission denial is not a transaction failure. |
| Browser storage quota reached | Handle the write/transaction error directly. `estimate()` is advisory, not a guarantee. Preserve the old record and require an explicit user choice before deleting any save to free space. |
| Browser eviction, site-data clearing, private-browsing teardown, or origin change | Explain that browser-local saves can disappear or be isolated to another origin/profile. BROWSER-01 only promises reload recovery within the same retained origin and browser storage profile. |
| Another tab keeps an old DB connection during a schema upgrade | On each connection, close on `versionchange`. Show a recoverable blocked message from the new open request's `blocked` event; do not spin or delete the database. |
| Upgrade transaction fails or the DB is newer than this code | Leave records intact; show unsupported/newer-storage status and require an updated app. Never catch `VersionError` by deleting/recreating the database. |

IndexedDB upgrade transactions are exclusive and wait for other open connections to close. A failed upgrade rolls back its schema/version changes. Keep the initial version-1 upgrade minimal (create the single store) and perform no crypto, network work, or unrelated `await` inside `upgradeneeded`. If a future release needs schema migration, add a separately reviewed forward migration that validates and copies old records atomically while preserving recoverable source data; do not silently migrate battery bytes into a different core format.

Use the browser's default transaction durability for this orderly-reload contract. The UI acknowledgment still comes only from `complete` plus exact fresh readback. Neither a durability hint nor completion protects against origin eviction, user deletion, device failure outside the browser's guarantees, or a malicious same-origin script. Do not promise crash/power-loss recovery in BROWSER-01.

## Digest, Authenticity, Privacy, and Trust

SHA-256 on the content and payload provides identity matching and accidental corruption detection. It is not a MAC/signature: same-origin script or a compromised dependency can replace both bytes and digest. IndexedDB follows same-origin access rules, so any injected or compromised script on the same origin can read or alter saves. The linked in-process core and Wasm module are likewise not a sandbox. Do not claim encryption at rest, isolation, or authenticity.

Keep file bytes and paths out of network requests, URLs, logs, telemetry, and test evidence. A content hash is less revealing than bytes but can still identify known content; keep it local and out of routine logs. The host should not upload IndexedDB records. No account, sync, server authority, service worker, or third-party frame is needed for this requirement.

## Dependency and Alternatives

Use the browser's native IndexedDB API with small project-owned `openDatabase`, `transactionDone`, and request helpers. A one-store, one-record save path does not justify a runtime dependency. A small promise wrapper such as `idb` could reduce event boilerplate if the host later accumulates many transactions, but it adds package/version/license maintenance and does not change transaction semantics. `localStorage` is synchronous, string-oriented and has a small fixed quota; it is a poor fit for caller-owned byte spans. OPFS adds file lifecycle and sync obligations without a demonstrated benefit for small battery media. Cloud sync would add accounts, conflicts, network privacy, and authority far beyond BROWSER-01.

## Concrete Verification Cases

Use the actual installed public C consumer and named Chromium browser route; mocks alone cannot prove the IndexedDB transaction boundary. The canonical browser route in v1.9 already exercises the real consumer/lifecycle and binds source/artifact identity; extend it with storage scenarios and preserve the exact report identity.

1. Save generated media, wait for `complete`, reload a fresh page/context on the same origin, select the same content, import before first positive advance, and verify restored media/continuation through the public consumer.
2. Change one identity field at a time (content hash, core build, profile, configuration, media identity, extent, format version); require refusal before import and unchanged stored bytes/revision.
3. Corrupt envelope digest, truncate/extend payload, exceed the selected bound, and supply an unknown envelope version; require no import and no replacement/deletion.
4. Establish accepted record R1, issue a replacement, allow the `put` request to succeed, then deliberately abort the transaction before completion. Assert no success acknowledgment and that a new read returns exact R1. This is the calibrated negative control for request-success-versus-transaction-completion.
5. Inject a deterministic `QuotaExceededError`/write failure through a narrow storage test seam and assert failure status, no revision acknowledgment, and R1 preserved. Do not allocate huge real browser storage as a flaky quota test; keep one actual-browser explicit-abort control for the native transaction semantics.
6. Open two same-origin tabs at revision R1, let tab A commit R2, then attempt a stale tab B write from R1. Require compare-and-swap conflict and exact R2 retention.
7. Keep an old connection open while requesting a schema upgrade. Verify `versionchange` closes the old connection, `blocked` is surfaced if closure is delayed, and failed upgrade does not lose records. Unknown newer schema must be refused without reset.
8. Exercise open denial, unexpected close, failed `persist()` request/denial, and private-mode or storage-cleared absence. UI must show no false “Saved” claim and explain that persistence is unavailable or no matching save exists.
9. Trigger reload while a write is pending. The UI must not acknowledge before `complete`; after restart, storage must contain either the previous accepted record or the fully committed replacement, never a torn envelope.

These cases follow `docs/bootstrap/verification.md`: fresh browser state, consumer-boundary proof, identity mismatch, storage failure, rollback preservation, and a negative control for the evidence harness. Do not use live user saves as fixtures; generate a deterministic licensed test media fixture and bind reports to its provenance/digest.

## Sources

- [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/) — transaction lifetime, atomic commit/abort, `complete`, durability hints, exclusive upgrades, `versionchange`, and `blocked`.
- [MDN: Using IndexedDB](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API/Using_IndexedDB) — request versus transaction completion, transaction lifetime, blocked upgrades, connection closure, and why unload is not a safe save trigger.
- [MDN: Storage quotas and eviction criteria](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria) — `QuotaExceededError`, best-effort versus persistent storage, private browsing, eviction, and the limitations of quota estimates.
- Project contracts: `include/libfuturo/libfuturo.h`, `src/muhtari_adapter.c`, `docs/bootstrap/architecture.md`, `docs/bootstrap/verification.md`, `.planning/PROJECT.md`, `.planning/workstreams/browser-host/milestones/v1.9-REQUIREMENTS.md`, `.planning/workstreams/browser-host/milestones/v1.9-ROADMAP.md`, and `.planning/workstreams/browser-host/milestones/v1.9-MILESTONE-AUDIT.md`.

---
*Research confidence uses the project research seam's `classify-confidence --provider websearch --verified` result (MEDIUM). Direct IndexedDB claims above are grounded in the primary W3C spec and cross-checked with MDN; conclusions about this product's exact save compatibility and autosave cadence are recommendations, not existing implementation behavior.*
