# Phase 4: Browser Battery Save Lifecycle - Context

**Gathered:** 2026-11-10  
**Status:** Ready for planning

<domain>
## Phase Boundary

Implement host-owned IndexedDB battery-save persistence for the exact v1.9 Muhtari API 8 browser consumer. The session resumes a valid matching save before its first positive guest advance, automatically records later battery-media changes, preserves the last committed save on refusal or pre-commit storage failure, and lets the user delete only the selected identity. Keep the public LibFuturo API unchanged. Phase 4 adds only focused copy-cost diagnostics to the existing host-lifecycle evidence; Phase 5 adds actual IndexedDB save/reload/failure qualification and consumer documentation.

</domain>

<decisions>
## Implementation Decisions

### Media change detection and guest timing
- The public `lf_copy_media` call returns `guest_generation`; the host cannot query that signal before copying. After each successful positive guest advance, inspect through `lf_copy_media` into a reusable bounded buffer, then compare generations.
- Measure the call/copy path in the pinned browser route before finalizing the implementation. Only changed generations schedule IndexedDB writes. Do not write every frame, await IndexedDB during guest advancement, or depend on unload/pagehide to finish a save.
- Keep one write in flight per identity and coalesce newer copied bytes. If measured copy cost makes this trigger unusable, stop before claiming autosave and reassess the narrow trigger choice using that evidence.

### Restore, identity, and refusal
- After content selection/load, compute its SHA-256 and read the exact same-origin save identity before enabling Start. Validate the full bounded record before `lf_import_media`; restore before the first positive advance.
- Bind the record to content digest, exact core/build/API/behavior identity, profile and effective configuration, media identity and extent, envelope version, and host-owned revision. Keep the selected-content digest only in local IndexedDB metadata; never store content bytes or private filename/path.
- Missing records start a normal fresh session. A corrupt, unknown, mismatched, or failed restore must not import data, replace the stored record, or falsely enable autosave over it. Show a clear refusal and offer a retry or explicitly non-persistent fresh session; deletion of the refused record is a separate, scoped user action.
- Preserve the established fixed generated-fixture digest only in the existing public test-source provenance field. Do not add the selected session's digest, save identity, or payload digest to logs, requests, URLs, reports, telemetry, or captured artifacts.

### Storage transaction and user status
- Use native IndexedDB with no runtime dependency and default transaction durability for the orderly same-origin reload promise. Keep transactions short and use an in-transaction host-revision compare-and-swap to reject stale tabs.
- Report a replacement as saved only after the write transaction completes and a fresh read verifies exact identity, revision, extent, and bytes. Request success alone never advances saved status.
- Open denial, quota/write failure before commit, transaction abort, stale revision, and unsupported/corrupt-record refusal must leave the last committed record and acknowledged revision intact. If a transaction completes but exact fresh readback mismatches, withhold acknowledgment, report an uncertain save result, and do not claim that the prior row remains; the single-row atomic replacement has already committed. Keep the session usable only with accurate visible persistence state.
- Reuse the existing accessible live status UI for saving, saved, unavailable, refused, and conflict states. Provide explicit deletion for only the selected exact identity; unrelated records remain untouched.
- Browser storage is best-effort and user-clearable. Do not request persistent-storage permission or claim crash/power-loss recovery, eviction resistance, private-mode retention, backup, sync, migration, snapshots, or support beyond the selected browser route.

### Verification boundary
- Extend cheap Node contract tests so malformed envelopes, identity/refusal rules, revision conflicts, status transitions, and report mutation fail before the Emscripten build.
- Use the existing relocated public consumer and pinned Chrome route in Phase 5 for actual IndexedDB commit/readback, orderly reload/restore, transaction abort, scoped deletion, stale writer, and privacy sentinels. Reuse the current Linux job and strict aggregator; add no browser matrix, retry, new CI job, or test dependency.
- Record per-scenario runtime and compare it with the existing route timing before proposing CI optimization. Verification is agent-run; no user UAT is needed for these deterministic behaviors.

### the agent's Discretion
- Choose internal module/function boundaries and record key encoding, provided the full identity is validated and deletion is narrowly scoped.
- Choose concise state labels and confirmation details that fit the existing page controls and accessibility patterns.
- Keep format bounds and error codes consistent with current C/web-consumer conventions. Do not create a public LibFuturo API or a generic browser-storage abstraction.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/web-consumer/consumer-host.js` owns file selection, guest scheduling, and status. `advanceGuestFrame()` is the serialized point after a successful public advance to inspect media generation.
- `tests/web-consumer/consumer.c` owns the installed public C consumer and can expose thin `EMSCRIPTEN_KEEPALIVE` wrappers around `lf_copy_media` and `lf_import_media`; no such browser wrapper or IndexedDB path exists yet.
- `include/libfuturo/libfuturo.h` already defines media identity, exact extent, generation, and the import-before-first-positive-advance contract. `src/muhtari_adapter.c` implements the selected API 8 media span and generation.
- `tests/browser/qualification.mjs` already records serial scenario timing. `scripts/check-browser-package.sh` runs `*-contract.test.mjs` Node tests before compilation.

### Established Patterns
- The page uses one bounded Wasm memory area for selected content, serialized guest advancement, generation-guarded animation callbacks, and an accessible live status region.
- The canonical browser suite consumes relocated installed artifacts in pinned Chrome, runs scenarios serially, and fails closed on missing, failed, skipped, cancelled, retried, or mismatched evidence.
- Current content is intentionally session-only and is not stored in browser persistence. Preserve that boundary; only the battery span and minimal local identity metadata belong in IndexedDB.

### Integration Points
- File selection currently loads content then exposes Start; add asynchronous digest, save lookup/validation, and optional import to that gap before enabling guest advancement.
- After each successful `lf_advance`, invoke the media-copy wrapper using reusable storage and enqueue changed generations without blocking the next frame.
- Add one IndexedDB helper/module for bounded envelope validation and transaction handling; keep the canonical route's reporting sanitized.
- Add the delete control beside existing session controls and scope it to the currently resolved identity.

</code_context>

<specifics>
## Specific Ideas

Keep the experience narrow and truthful: selecting the same local content after an orderly page reload restores the matching battery save; missing data starts fresh; refused or failed persistence never claims a save. A user should always be able to distinguish the last committed revision from changes that are still pending or could not be saved.

</specifics>

<deferred>
## Deferred Ideas

Save export/import, cloud sync, save libraries, snapshots, general core/browser support, more browser rows, machine-state persistence, durable crash/power-loss recovery, and software release/publication remain outside this phase and milestone.

</deferred>
