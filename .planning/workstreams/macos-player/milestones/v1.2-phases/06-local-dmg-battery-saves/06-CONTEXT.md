# Phase 6: Local DMG Battery Saves - Context

**Gathered:** 2026-11-20  
**Status:** Ready for planning

<domain>
## Phase Boundary

Persist the selected GabbaBoy DMG profile's battery-backed cartridge RAM locally so a guest's progress survives orderly session shutdown and a fresh app process. Validate profile, configuration, cartridge content, media identity, and exact media extent before importing or replacing data. Preserve the last committed save when an existing record is invalid or a write fails. Update the player guide with the supported A78 and DMG routes, fixed DMG controls, local save behavior, full-screen use, and exact compatibility limits. Machine snapshots, rewind, save history, sync, CGB, and other platforms remain outside this phase.

</domain>

<decisions>
## Implementation Decisions

### Local save location and identity
- **D-01:** Store saves under the current user's `Application Support/org.libfuturo.player/Battery Saves` directory. Do not write beside a selected cartridge. Derive each save filename from a SHA-256 key over the selected profile, configuration, and exact cartridge bytes; keep those identity fields in a versioned save envelope and validate them again on read.
- **D-02:** Bind an imported/exported record to the exact media identity and extent reported by the public SDK, in addition to profile/configuration and cartridge content. Store only the DMG battery span; do not introduce a machine snapshot or a host save-history format.

### Restore refusal and write failures
- **D-03:** A missing save starts with the guest's default battery RAM. A mismatched, malformed, special-file, or incompatible existing save is never imported or overwritten. Read special files without blocking content open. Let the cartridge open from its default state, disable persistence for that identity during that session, and give one clear save-specific warning so refusal is visible without trapping the user at open.
- **D-04:** Serialize record writes across player processes and compare the exact version observed when a session opened before replacing the current record. A stale session cannot overwrite a newer save. Stage a complete new record in the same directory and replace the prior record atomically only after all identity, extent, and payload checks succeed. If final readback fails after rename, restore the previous committed bytes (or remove an unconfirmed first save). On write failure or version conflict, keep the previous committed bytes intact, report the outcome once, and honor the requested close or quit so a fresh process can still restore the last valid checkpoint.

### Save lifecycle and verification boundary
- **D-05:** Import only after successful guest load and before the first positive guest advance. Export on serialized orderly stop, including normal close, quit, and content replacement, after guest work is quiescent and before the instance is destroyed. Do not add continuous or periodic writes.
- **D-06:** Prove serialization, identity refusal, and injected write failure with headless checks first. Then run the smallest hidden/background AppKit journey that reaches an independently expected guest checkpoint, closes the first process, and proves a fresh process restores and continues it. Avoid repeating full-screen or unrelated Phase 5 UI journeys.
- **D-07:** Update `docs/native-macos-host.md` in the existing concise player-guide style. Explain the supported A78/DMG routes, the fixed DMG map, local battery-save behavior on orderly shutdown, full-screen, the selected DMG profile and generated-fixture evidence limits, and the distinction from machine snapshots.

### the agent's Discretion
- Choose internal save envelope fields, checksums, and the minimal injected filesystem seam required to make identity and atomic-write failures deterministic.
- Choose the specific native and headless test target names and exact progress oracle values while keeping generated guest expectations independent from the save/import implementation.
- Keep save-failure feedback specific and bounded; do not add a save browser, path picker, cloud storage, or a repeating alert loop.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and acceptance
- `.planning/workstreams/macos-player/milestones/v1.2-MILESTONE-CONTEXT.md` — approved local battery-save scope, exclusions, identity binding, and milestone verification direction.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — SAVE-07, VERIFY-05, and DOC-03 acceptance requirements.
- `.planning/workstreams/macos-player/ROADMAP.md` — Phase 6 success criteria and player-guide scope.
- `.planning/WORKFLOW.md` — focused test iteration, background native app execution, cleanup, and CI efficiency requirements.

### macOS host and public persistence contract
- `docs/native-macos-host.md` — current player controls, full-screen behavior, product limits, and guide to update.
- `docs/gabbaboy-profile.md` — selected DMG profile and battery-media contract.
- `include/libfuturo/libfuturo.h` — `lf_media_info`, `lf_copy_media`, and `lf_import_media` ownership, identity, extent, ordering, and generation semantics.
- `src/macos-host/LFHostApplication.m` — picker, profile-aware session ownership, content replacement, and orderly AppKit close/quit.
- `src/macos-host/LFHostSession.m` — serialized `lf_load`, first guest advance, session stop/drain, and instance destruction ordering.

### Generated guest and save verification patterns
- `tests/fixtures/gabbaboy/README.md` — generated DMG MBC1 battery fixture, exact digest, and independent progress-byte oracle.
- `tests/installed-consumer/gabbaboy_session.c` — public SDK battery media checks, identity refusal, and guest checkpoint expectations.
- `docs/muhtari-save-fixture.md` — host-owned save envelope, previous-file preservation, and injected pre-rename failure pattern.
- `tests/installed-macos-host/CMakeLists.txt` — installed host target, CTest registrations, and native test harness integration.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `LFHostSession` already owns all public SDK calls on a serialized dispatch queue and controls the load/advance/stop/destroy sequence; place imports and exports at those lifecycle seams.
- `LFHostApplication` already owns active and retiring sessions across close, quit, and content replacement; it can own the save-root policy and relay one save outcome.
- The public SDK exposes `lf_media_info`, `lf_copy_media`, and `lf_import_media`; use the reported media identity and exact extent rather than direct core APIs.
- `tests/installed-consumer/gabbaboy_session.c` and the generated DMG battery fixture already provide an independent 0→1→2 guest progress route with the full 8 KiB span checked.
- `docs/muhtari-save-fixture.md` records a host-side versioned save envelope and a controlled pre-rename failure that preserves prior bytes.

### Established Patterns
- Keep per-instance core calls serialized and do not destroy an instance before its final media copy is complete.
- Validate full metadata and exact lengths before interpreting or importing guest-owned media; guest generation is not a host durability revision.
- Use generated project-authored content and an independent literal oracle; keep ROM bytes and save artifacts in ignored build or scratch storage.
- Native app CTests use supervised hidden app processes and bounded result files. The maintainer prefers exact focused checks and headless preflights before longer GUI journeys.

### Integration Points
- Profile and configuration IDs plus the selected ROM bytes are available during `LFHostSession` load; capture the content digest before the temporary content buffer is released.
- Import belongs after `lf_load` succeeds but before the first positive `lf_advance`.
- Export belongs on the session owner queue during the ordered drain, after guest execution stops and before `lf_destroy`.
- The `native_lifecycle` and installed-host harness already control real app close/quit; extend them only for the one end-to-end restart case needed to prove normal app persistence.
- `docs/native-macos-host.md` is the existing supported-route and controls guide; avoid adding a new docs or settings subsystem.

</code_context>

<specifics>
## Specific Ideas

The generated battery guest is project-authored and independently expects its battery byte to progress from erased RAM to `0`, then `1`, and then `2` after a fresh-process restore. The save is local and tied to the actual cartridge bytes and selected profile. A failed or mismatched record must not replace the last valid bytes.

</specifics>

<deferred>
## Deferred Ideas

- Machine snapshots, rewind, run-ahead, rollback, and portable state files remain out of scope.
- Save browser/history, user-selected save directories, cloud sync, library management, CGB, controller/rebind support, and non-macOS qualification remain out of scope.
- Phase 4's current-source verification fingerprint refresh remains a milestone-closeout evidence task after Phase 6; it does not expand Phase 6 product scope.

</deferred>

---

*Phase: 6-local-dmg-battery-saves*  
*Context gathered: 2026-11-20*
