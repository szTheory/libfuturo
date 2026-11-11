# Browser Save Research Synthesis

**Status:** Advisory candidate for deferred BROWSER-01; this is not an accepted public commitment or implementation authorization.  
**Scope assessed:** One generated Muhtari API 8 battery save, restored across an orderly page reload through the installed browser consumer using identity-bound IndexedDB.  
**Research date:** 2026-11-10

## Executive Recommendation

For BROWSER-01, add a small host-owned IndexedDB save path around the existing public Muhtari battery media copy/import API. Bind each record to the selected content and exact core/profile/configuration/media identity; validate the entire envelope and bounded payload before import or replacement. Restore before the first positive guest advance. A refusal or pre-commit replacement failure must leave the previous committed save intact. If a completed transaction's fresh readback mismatches, withhold acknowledgment and report an uncertain result without claiming rollback. Keep “Saved in this browser” pending until the write transaction emits `complete` and a fresh read confirms the expected record. Use the default transaction durability for this reload-only promise; it does not imply backup, protection from browser eviction, or crash/power-loss recovery.

Recommend automatic saves after a verified battery-media change signal, with at most one write in flight per identity and newer copied bytes coalesced. Code inspection confirms `guest_generation` is returned by `lf_copy_media` itself, so the host must call that API into a reusable bounded buffer after serialized guest advances to observe it; only changed generations queue IndexedDB writes. Measure this copy path in the pinned browser before finalizing cadence. If it is too costly or unreliable, keep the same identity, transaction, refusal and reload contract but use an explicit “Save now” action. Include one scoped delete-current-save action. Defer export/import, sync, a save library, snapshots and a request for persistent-storage permission.

The tested claim should remain narrow: one generated A78 fixture, one named Muhtari profile/configuration, the existing pinned Chrome for Testing Linux row, and an orderly reload at the same origin in the same browser profile. IndexedDB is origin-local and best-effort. The browser specifications support transaction completion and rollback semantics, but cannot establish this profile's save cadence, retention in a particular environment, or compatibility across core builds. Validate those boundaries in the project-owned browser route before making a product claim.

## Recommended Package

| Decision | Recommendation | Reason and boundary |
|---|---|---|
| Storage | Native IndexedDB; one versioned database and one `battery-saves` store; no runtime package. | Binary payloads and atomic transactions fit this span. `localStorage` lacks the needed transaction boundary; OPFS adds file lifecycle without a demonstrated need. |
| Trigger | Call `lf_copy_media` into a reusable bounded buffer after each serialized guest advance to observe `guest_generation`; serialize/coalesce IndexedDB writes only when the returned generation changes. | The API returns the signal only with the copy, so checking first is impossible. Measure per-advance copy cost in the real pinned route. Avoid per-frame database writes and never rely on `unload`/`beforeunload`; use explicit Save now only if runtime evidence invalidates automatic detection. |
| Commit and readback | Prepare bounded bytes and digests before opening the short transaction. Replace one record atomically, await `complete`, then perform a fresh `readonly` read and compare identity, revision, extent and full payload before advancing saved UI state. | Request `success` is provisional. `complete` is the commit signal; readback is an additional small-record integrity check, not a stronger durability guarantee. The chosen Muhtari span is 34,816 bytes. |
| Identity | Include loaded-content SHA-256, public core/API/behavior, profile, effective configuration, media identity, exact extent, envelope version and host revision. For the initial narrow qualification, keep exact core build as a conservative compatibility gate unless the public media contract explicitly establishes cross-build compatibility. | Length or filename alone is insufficient. A strict build gate can orphan a save after an update, so preserve it and report unsupported compatibility instead of presenting it as absent or deleting it. Do not invent ABI fields absent from the public profile. |
| Privacy | Keep the selected content digest only in local IndexedDB identity metadata. Never store ROM bytes, filename or local path, and never place per-session content identity, save payload or payload digest in requests, URLs, logs, telemetry or new qualification fields. | A digest can still identify known content. Preserve the established fixed generated-fixture digest only in the existing fixture-provenance report field; it identifies the lawful deterministic test artifact, not a user's selected session. |
| Refusal/failure | Invalid, unknown-version, mismatched or corrupt records are refused before import and left unchanged. Failed writes do not advance the acknowledged revision or overwrite the prior committed row. A refused row is not permission to autosave a fresh session over it. | Allow a clearly labeled non-persistent session or retry. Delete is explicit. Do not treat failure handling as isolation or as a core/API change. |
| Concurrent tabs | Use a host revision compare-and-swap inside the same `readwrite` transaction. Abort a stale writer and preserve the newest row. | IndexedDB serializes transactions, but a read performed before a later write does not prevent a stale tab from replacing newer data. A one-writer rule is simpler but too easy to violate when same-origin tabs are open. |
| Durability and retention | Use the default transaction durability. Explain that the record is saved in this browser/origin and may disappear if site data is cleared or the browser evicts best-effort storage. Do not request `navigator.storage.persist()` in this scope. | `strict` adds a hint/cost but does not prevent eviction, user deletion or guarantee power-loss recovery. A persistent-storage request is origin-wide and heuristic/permission controlled. |
| User control | Include a confirmed “Delete this browser save” action scoped to the currently selected exact identity. | Useful data ownership control with small scope; unrelated identities remain intact. Browser settings remain the path to clear all site data. |
| Portability | Defer export/import. | A portable format introduces compatibility, versioning, file handling and recovery policy beyond reload continuity. Add it only for a concrete backup or origin/profile migration requirement. |

### Trigger Choice and Alternatives

The recommendation is auto-save on a verified battery-media change signal, not a database write on every frame. Because the public API returns that signal only with the copy, call `lf_copy_media` into a reusable bounded buffer after each serialized guest advance and compare `guest_generation`; queue a replacement only when it changes. Measure this route's cost before finalizing the cadence. Coalesce pending work so the newest copied bytes follow an in-flight commit without unbounded writes. Keep the UI in `Saving` until completion and readback. Never depend on a shutdown callback to finish the last transaction; a pending save may be lost and must not be shown as committed.

The fact that `guest_generation` changes does not itself prove it represents battery-byte changes at a useful frequency. A cheap profile-specific runtime probe is the decisive evidence. If the signal is unreliable, prefer an explicit Save now action as the fallback over polling/copying each frame. Manual-only saving is easier to reason about but puts save cadence on the player and is a weaker ordinary-play experience. This remains an implementation planning decision until the API behavior is measured.

### Facts Versus Inferences

**Documented facts:** IndexedDB write transactions are atomic; abort rolls changes back; transaction `complete` follows successful commit, while an individual request's success may occur before a later transaction failure. Transactions are short-lived and should not wait on unrelated asynchronous work. [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/#transaction-lifecycle) defines these semantics. Origin storage is best-effort by default; quota estimates do not reserve capacity, and user agents may clear best-effort data under storage pressure. [WHATWG Storage Standard](https://storage.spec.whatwg.org/#storage-buckets) describes those limits. Chrome changed its default IndexedDB durability to relaxed in Chrome 121; `strict` is not a guarantee against every power-loss event. [Chrome IndexedDB durability](https://developer.chrome.com/blog/indexeddb-durability-mode-now-defaults-to-relaxed). Browser termination callbacks are not a reliable asynchronous save boundary. [Chrome Page Lifecycle guidance](https://developer.chrome.com/docs/web-platform/page-lifecycle-api).

**Project facts recorded in the reports:** The candidate row is Muhtari v0.11.1, API 8 / ABI 1 / behavior 6, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, and Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64. The generated A78 fixture is 16,512 bytes; its exposed HSC/SaveKey span is 34,816 bytes. The public copy/import seam already provides media identity, exact extent and a `guest_generation` value. That value is a change signal, not a cross-session identity or persistence acknowledgment.

**Inferences and recommendations:** IndexedDB, transaction `complete`, exact post-commit readback, an identity-bound envelope, and compare-and-swap are the smallest credible package for reload continuity with refusal preservation. The generation signal's suitability, exact save compatibility across core builds, and actual browser latency/retention are not established facts. A passing same-profile reload is not evidence for a broader storage promise.

## Acceptance Evidence for a Future Plan

Use the actual installed public consumer and real IndexedDB in the pinned browser route. Use a generated, licensed fixture, fresh browser state and an independent continuation oracle. The minimum acceptance package is:

1. **Commit and reload:** Mutate a known SaveKey value, copy the exact 34,816-byte span, commit it, and verify `complete` plus exact readback. Reload a fresh page at the same origin/profile, select identical content, restore before any positive `lf_advance`, and confirm the expected continuation.
2. **Failure preservation:** Seed accepted R1. Let an R2 `put` request succeed, abort its transaction, and require no `complete`, no R2 acknowledgment, and an exact subsequent read of R1. Separately inject a deterministic storage failure/`QuotaExceededError` through a narrow test seam; do not fill CI disk to induce quota.
3. **Identity/refusal:** Try same-length different content, profile/configuration/media mismatch, unknown envelope version, and corrupt or truncated payload. Each must refuse before import or positive guest progress, preserve stored bytes and the live machine state, and avoid silently overwriting with a fresh session. A missing record remains a normal fresh start.
4. **Concurrent writer:** Open two pages from R1, commit R2 from page A, then attempt an R1-based write from B. Require a compare-and-swap conflict and exact retention of R2.
5. **Pending work:** Hold a write behind a deterministic test latch and request reload. The UI must not claim it saved; after reload, only the prior complete value or a fully committed replacement may exist, never a partial envelope. Do not use an arbitrary timing race as the only oracle.
6. **Deletion and privacy:** Delete the exact selected record and verify unrelated records remain. Use sentinel filename/path values and inspect requests, console, reports and captured artifacts; no user-specific digest, path, ROM or save bytes may escape. The fixed generated fixture digest may appear only in the existing source-provenance field.
7. **Failure to open and unsupported storage:** Inject open denial and unknown/newer schema conditions. Show storage unavailable/unsupported without false saved state or database reset. Handle `versionchange` by closing the old connection and surface `blocked` recoverably; never delete/recreate to bypass a blocked upgrade.

These tests establish only same-origin, same-profile orderly reload in the selected Chromium row. They do not establish crash recovery, browser process restart, power loss, eviction resistance, private-mode retention, other engines, cross-origin migration or arbitrary retail-media compatibility.

## CI Cost and Placement

Extend the existing canonical `./scripts/check-browser-package.sh` route with one serial `browser-saves` scenario on its already pinned Chrome for Testing Headless Shell. Reuse the relocated installed consumer and isolated profile. Put deterministic envelope/identity/CAS/refusal/report-mutation tests in the current Node contract suite before compilation. Keep one actual browser abort control for IndexedDB transaction semantics. Do not add a browser framework, workflow/job, retry, engine matrix, sharding or cache for this one claim.

The reports cite about 134 seconds for the existing hosted browser route, including about 47 seconds in serial scenarios. The save-path increment is unmeasured. Record per-scenario time in the existing report and compare before proposing CI optimization. Keep the required Linux browser row, native macOS gate, source/artifact identity and fail-closed handling of missing/skip/cancel evidence. Do not describe synthetic storage-error injection as actual quota exhaustion.

## Scope Limits and Gaps for Planning

- This remains a candidate for BROWSER-01, not a public commitment or source change. It applies only to the one generated fixture, named Muhtari profile/configuration, and pinned Chromium row; no arbitrary core, game, browser or platform claim follows.
- Page reload at the same origin and profile is the acceptance promise. IndexedDB remains best-effort. No crash/power-loss, browser-restart, private-mode-retention, eviction-protection, backup, sync or migration guarantee is included.
- Confirm by runtime evidence that API 8 generation is an effective battery-media change trigger. If not, select explicit Save now or another measured bounded cadence before implementation.
- Confirm the exact identity/compatibility rule for `build_id`. Initial conservative matching avoids importing under an unproven battery format but may make a prior save unsupported after a core update; preserve rather than delete it.
- Keep the source-provenance exception narrow: existing fixed generated-fixture digest only. If the new scenario/report format cannot maintain that distinction, revise the report contract before planning rather than leaking per-session identity.
- Verify open denial, `versionchange` and `blocked` handling in the actual helper implementation. The specs describe their semantics, but no runtime prototype or tests were run for these reports.

## Confidence Assessment

| Area | Confidence | Notes |
|---|---|---|
| IndexedDB transaction semantics | High | Grounded in W3C specification; request-vs-transaction completion and abort rollback are normative behavior. |
| Browser retention/quota | Medium | Standards and vendor docs describe best-effort eviction and permission behavior, but do not predict retention for every user/browser profile. |
| Existing project/API boundary | High for recorded facts | Reports cite the public API, Muhtari profile and v1.9 artifacts; this synthesis did not inspect other files. |
| Autosave trigger/cadence | Low to medium | A recommended direction only. No runtime evidence establishes that guest generation is a useful battery dirty signal or what write frequency costs. |
| CI increment | Low | Existing hosted route timing is known; added scenario time is unmeasured. |
| Overall package | Medium | Standards-backed persistence mechanics and project boundary are clear; product cadence and profile-specific runtime behavior remain to verify. |

## Sources

### Candidate Research Reports

- [STACK.md](STACK.md) — IndexedDB selection, durability and storage alternatives.
- [FEATURES.md](FEATURES.md) — user flows, identity, privacy, deletion and scope.
- [ARCHITECTURE.md](ARCHITECTURE.md) — record envelope, restore/save flow, conflict and failure handling.
- [PITFALLS.md](PITFALLS.md) — browser acceptance controls, failure modes and CI placement.

### Primary Browser References

- [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/) — transactions, completion/abort, durability, upgrades, `versionchange` and `blocked`.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) — best-effort/persistent storage, quota, estimates and eviction.
- [Chrome IndexedDB durability](https://developer.chrome.com/blog/indexeddb-durability-mode-now-defaults-to-relaxed) — relaxed default and strict-mode limits.
- [Chrome Page Lifecycle guidance](https://developer.chrome.com/docs/web-platform/page-lifecycle-api) — termination behavior and limits of unload-time work.
- [Chrome automation and testing](https://developer.chrome.com/docs/automation-and-testing) — version-pinned Chrome for Testing automation.
- [MDN: Storage quotas and eviction criteria](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria) — practical quota, private-mode and eviction notes.
- [WebKit storage policy](https://webkit.org/blog/14403/updates-to-storage-policy/) — browser-specific policy illustrating why the current Chromium row does not imply Safari retention.

### Project Evidence Referenced by the Reports

- [v1.9 requirements](../../milestones/v1.9-REQUIREMENTS.md), [v1.9 roadmap](../../milestones/v1.9-ROADMAP.md), and [v1.9 milestone audit](../../milestones/v1.9-MILESTONE-AUDIT.md) — BROWSER-01 deferral and existing qualification boundary.
- [`include/libfuturo/libfuturo.h`](../../../../../include/libfuturo/libfuturo.h), [`docs/muhtari-profile.md`](../../../../../docs/muhtari-profile.md), and [`scripts/check-browser-package.sh`](../../../../../scripts/check-browser-package.sh) — public media seam, profile and canonical browser route.
- [Project verification principles](../../../../../docs/bootstrap/verification.md) and [maintainer workflow](../../../../../.planning/WORKFLOW.md) — consumer-boundary evidence and bounded CI expectations.

---
*No product source was changed and no tests or runtime storage experiments were run for this synthesis.*
