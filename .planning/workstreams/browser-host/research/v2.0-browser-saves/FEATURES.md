# Feature Landscape: Browser Battery Saves

**Project:** libfuturo browser-host workstream  
**Scope:** BROWSER-01, one real Muhtari profile in pinned Chromium  
**Researched:** 2026-11-10  
**Confidence:** HIGH for project/profile facts; MEDIUM for browser storage limits (standards checked; implementation behavior remains target-specific).

## Recommendation

Implement BROWSER-01 as a small, automatic, browser-local save path for the selected profile. It makes a browser session useful beyond one open tab: a player can reload the page, select the same content, and continue from the last successfully saved battery media. The current v1.9 host discards in-memory battery changes on Stop and has no save path, which is suitable for proving the host boundary but not for ordinary continued play.

Use IndexedDB as host-owned storage. After a successful content load, identify the selected content and the loaded battery medium using the public profile/media records. If an exact matching save exists, validate it and import it before the first positive guest advance. When the core reports changed battery media, copy the complete bounded span and replace only that identity's record in a short read/write transaction. Show “Saved in this browser” only after the transaction `complete` event and exact readback. Keep the prior committed entry and its saved status on identity refusal, invalid data, quota error, or transaction abort.

Define “user-owned” as local to this host origin and browser profile, with no account, upload, or ROM copy. Store only battery bytes and the minimum identity needed to keep them with the right content/profile. Permit the user to delete the currently selected matching save. Explain that browser storage can be cleared or evicted; a completed IndexedDB transaction means the write completed under the browser API contract, not that the data is backed up or guaranteed forever.

Keep this a host feature using the existing public media copy/import API and a small browser bridge. Do not add snapshots, a save manager/library, cross-device sync, or a stable portable save-file format.

## Product Context and Evidence

- The selected row is Muhtari v0.11.1, API 8 / ABI 1 / behavior 6, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, and Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64. The current proof uses one generated 16,512-byte A78 fixture.
- The profile exposes one 34,816-byte `muhtari-battery-v1` HSC/SaveKey media span through public copy/import calls. Its host envelope already treats loaded-content digest, effective configuration, media identity, and exact extent as separate identity fields. `guest_generation` is a guest change signal, not a cross-session save identity.
- The v1.9 host deliberately keeps the media only in the live session. Its approved UI tells users Stop discards in-memory battery changes and that the ROM is not uploaded or saved. BROWSER-01 therefore adds a real user benefit, while changing the existing privacy rule narrowly: a content digest may be held only in local IndexedDB identity metadata, never in requests, URLs, logs, or qualification evidence. Do not store the selected filename, local path, or ROM bytes.
- This research supports only the named profile/fixture/browser row. The real-core route does not qualify arbitrary retail content, another core, or other browsers.

## User Flows and Boundaries

| Flow | Recommended behavior | Boundary to prove |
|---|---|---|
| First load, no save | User selects a local A78 file. The host loads it, finds no exact record, and starts from the core's initial battery state. The first changed battery span creates the record. | A missing record is a normal fresh start. Do not create an empty save before any battery change. |
| Save and replacement | On changed media generation, copy the exact loaded span and atomically replace that identity's prior record. Keep at most one write in flight per identity and coalesce newer pending copies safely. | Request success alone is not success. Saved status advances only after transaction completion and readback of the exact identity, extent, and bytes. Refusal and pre-commit failure leave the previous committed bytes intact; a post-commit readback mismatch withholds acknowledgment and reports an uncertain result. |
| Reload and continue | On a normal page reload at the same origin in the same browser profile, user selects the same content. The host validates and imports the exact matching record before any positive guest work, then continues the core session. | Test page A save → transaction completion → page reload/new page B → exact readback/import → independent continuation oracle. This does not test BFCache, browser restart, another profile, or power loss. |
| Different content or profile | A different content digest, effective profile/configuration, media identity, or extent must not import the saved bytes. Start fresh if no exact record exists; leave other records untouched. A malformed or internally inconsistent record is refused and preserved. | Include a same-length/different-content case; length alone is not identity. No silent overwrite, repair, or migration on mismatch. |
| Storage refusal/failure | Show a concise save error and keep the last acknowledged entry unchanged. The live session may continue, but indicate that newer progress is not saved and offer retry. Do not convert storage failure into success or clear the old entry. | Inject a deterministic transaction abort through a host storage seam; verify exact prior bytes remain readable and the saved acknowledgment does not advance. Do not simulate quota by filling CI disk. |
| Delete current save | Offer an explicit “Delete this browser save” action for the currently selected, exact-matching content/profile. Confirm the scoped action; later load starts fresh. Browser site-data settings remain the route for clearing all site storage. | Deletion affects one exact record only. No broad save-manager or “clear all games” control is needed for BROWSER-01. |

## Feature Landscape

### Table Stakes

| Feature | Why users need it | Complexity | Recommendation |
|---|---|---:|---|
| Exact identity-bound lookup | Avoid loading one game's battery data into different content or a different medium layout. | Medium | Bind to the loaded content digest, core/profile/configuration, public media identity, and exact returned extent. Validate the envelope and payload before import. |
| Restore before play | Battery state affects game behavior from the start; importing after a frame can produce the wrong state. | Low | Load content, query loaded media, validate the record, call public import, then enable Start/Resume. Preserve the currently loaded state if import is refused. |
| Commit-confirmed save status | Users need to know whether progress is actually stored. | Medium | Use one IndexedDB `readwrite` transaction. Treat only `complete` as commit; also perform a separate exact readback before advancing the user-visible saved acknowledgment. |
| Atomic replacement and refusal preservation | A failed update must not erase the last usable save. | Medium | Use a single-record atomic replacement. On failure, retain the prior bytes and acknowledgment; surface the unsaved current session. Never delete on failed validation. |
| Privacy-safe local ownership | The user is selecting private local content and progress. | Low | Persist no ROM, file name, or path. Do not upload the content digest or save. Keep identity metadata in origin-local storage only. |
| Honest storage status | Browser storage is not a backup service. | Low | Copy says “Saved in this browser,” not “permanent” or “backed up.” Explain that browser/site data clearing or storage eviction can remove it. |

### Useful, Narrow Differentiator

| Feature | Value | Complexity | Recommendation |
|---|---|---:|---|
| Delete current matching save | Lets a player intentionally reset progress and remove local data without clearing unrelated browser state. | Low | Include one scoped delete action; no collection/list view. |

### Defer

| Feature | Why defer | Promotion trigger |
|---|---|---|
| Save export/import | Enables manual backup/portability, but introduces a user-facing file format, versioning, validation, import refusal, and cross-build compatibility policy. Current save formats are experimental and exact-profile scoped. | A demonstrated user need for backup or moving saves between origins/devices. |
| Accounts or cloud sync | Adds identity, service operations, privacy/security, conflict resolution, and cross-device compatibility. | A named consumer requires cross-device continuation and accepts those costs. |
| Persistent-storage permission request | Browser persistence is permission/heuristic controlled and applies to a storage bucket, not only this one save. It does not prevent the user from clearing data. | Evidence that best-effort eviction materially harms users and a product decision accepts the permission prompt. |
| Save collection, multiple slots, rewind, or machine snapshots | These are separate data models and workflows; they are not required for reload continuity of one battery span. | A distinct user story with identity, migration, retention, and restore semantics. |

## Alternatives

| Approach | Pros | Cons | Decision |
|---|---|---|---|
| Keep session-only media | No persistent user data or storage code; simplest host. | Reload/Stop loses battery progress, so play is constrained to one live page session. | v1.9 proof behavior; insufficient for BROWSER-01. |
| IndexedDB local save | Native browser database, supports binary media and atomic read/write transactions, no server/account dependency. | Origin/profile scoped; quota and retention are browser managed; users can clear it. | **Recommend** for reload survival with explicit best-effort wording. |
| `localStorage` | Simple key/value access. | Synchronous string-oriented API is a poor fit for binary media and does not provide IndexedDB transaction semantics. | Do not use. |
| Download/upload a save file | User can move or back up a file; avoids depending on one browser profile. | Adds export/import UI and compatibility format policy; adds steps to routine play. | Defer as a separate portability feature. |
| Remote sync | Cross-device persistence. | Requires accounts/server security, authorization, conflicts, deletion policy, and stable compatibility semantics. | Out of scope. |

## MVP Acceptance Ideas

1. In the pinned Chromium route, save the generated fixture's exact 34,816-byte battery span after a known SaveKey mutation. The UI stays in “Saving” until the IndexedDB transaction completes and a fresh read returns the same identity, extent, and complete payload.
2. Reload the page with the same origin and isolated browser profile, select the same fixture bytes, and prove the saved media is imported before the first positive `lf_advance`. Check continuation with the existing independent literal oracle, not by comparing only browser output to itself.
3. Replace an existing matching save with a changed span. A successful transaction exposes the new full payload; a deterministic abort leaves the previous full payload and saved acknowledgment unchanged.
4. Try a different content digest with the same byte length and mismatched configuration/media identity controls. They must not import or overwrite the old record. Verify import refusal happens before guest progress and preserves the stored bytes.
5. Verify a missing record starts fresh; a valid retry after a rejected file still works; no ROM bytes, path, filename, or content digest leave the page or appear in logs/evidence. The content digest is permitted only in the local record identity.
6. Delete the exact current save through the explicit user action. Verify unrelated records remain, and the next matching load starts with no saved record.
7. Keep the test report bound to the source/core/profile/configuration, fixture, browser, and actual browser storage profile. The reload must use the same origin/profile; do not claim browser restart or another-browser survival.

## Open Decisions for Planning

- **Save cadence:** Recommend auto-saving only when `guest_generation` changes, serializing writes per identity and coalescing newer pending media. Measure this on the exact profile; do not write every frame when media is unchanged. A manual Save button is simpler but makes users responsible for remembering it and does not meet the expected battery-media flow as well.
- **Compatibility key across host updates:** Use existing public core/profile/configuration and `lf_media_info.identity`/extent, plus exact loaded-content digest. Record source/build provenance, but require exact artifact equality only if the existing media identity contract requires it; otherwise every host update could strand valid user saves. No cross-build compatibility claim is made without evidence.
- **Invalid stored record UX:** Recommend allowing the user to continue in a non-persistent session while preserving the record, with a clear retry or explicit delete path. Do not automatically start a fresh autosaving session over a refused record.
- **Status timing:** A reload during a pending transaction may leave only the last completed version. Show “Saving” until completion and never promise pending bytes. Whether to warn on page close can be decided after the implemented save cadence is measured; browser unload prompts are not a durability mechanism.
- **Deletion control:** Include delete-current-save in the small host UI; leave clearing the complete origin to browser settings. Revisit if the actual host later has a multi-content library.

## Evidence That Could Change This Recommendation

- If the actual profile does not provide a stable, bounded copy/import media span or rejects import before the first guest advance, keep persistence deferred until the public host boundary can preserve refusal safely.
- If the pinned Chromium route cannot reopen a completed IndexedDB write after an ordinary reload, investigate the implementation/browser route before making a product promise; transaction success alone does not fix origin/profile mismatch.
- If browser storage write/read latency makes automatic save materially disrupt guest pacing, use a bounded asynchronous write queue and reconsider save cadence. Do not move storage into core semantics.
- If users need saves across devices, origins, or browser-clearing events, local IndexedDB alone no longer meets the product story; treat export or sync as a separately scoped outcome with a format/service decision.

## Sources

### Project Evidence

- [v1.9 requirements archive](../../milestones/v1.9-REQUIREMENTS.md) — BROWSER-01 was deferred; v1.9 intentionally kept browser battery session-only.
- [v1.9 Phase 2 context](../../milestones/v1.9-phases/02-real-browser-host/02-CONTEXT.md), [approved UI contract](../../milestones/v1.9-phases/02-real-browser-host/02-UI-SPEC.md), and [UAT](../../milestones/v1.9-phases/02-real-browser-host/02-UAT.md) — current single-session flow, privacy boundary, Stop warning, and exact pinned-browser evidence.
- [v1.9 milestone audit](../../milestones/v1.9-MILESTONE-AUDIT.md) and [integration audit](../../milestones/v1.9-INTEGRATION.md) — completed public-consumer/browser scope and qualified limits.
- [v1.9 browser feature research](../v1.9-browser/FEATURES.md) and [pitfalls](../v1.9-browser/PITFALLS.md) — prior narrow IndexedDB recommendation and storage failure controls.
- [Muhtari profile contract](../../../../../docs/muhtari-profile.md) and [public API](../../../../../include/libfuturo/libfuturo.h) — media identity, exact extent, copy/import boundary, and host-owned save identity fields.

### Primary Browser Sources

- [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/) — a request's `success` event does not prove transaction success; the transaction `complete` event follows a successful commit. Read/write transaction changes are atomic; abort rolls them back. The optional `strict` durability hint can strengthen the commit boundary at performance/power cost, but this is not an eviction or user-deletion promise. **Confidence: MEDIUM** for product implications; HIGH for normative API semantics.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) — local buckets begin in best-effort mode; usage/quota are implementation-defined estimates; user agents under storage pressure may clear best-effort buckets; storage is keyed to the applicable storage key. Persistent mode requires permission and does not prevent explicit user clearing. **Confidence: MEDIUM**; standard describes platform behavior, not the exact eviction policy of every user/browser profile.
- [Chrome for Developers: Storage Buckets and persistence](https://developer.chrome.com/docs/web-platform/storage-buckets/) — Chromium's storage-persistence model and its all-or-nothing bucket boundary. **Confidence: MEDIUM**; this is first-party Chromium documentation, not qualification of the pinned test environment's eviction behavior.
