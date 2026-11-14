# Phase 3: DMG Battery Save Consumer Proof - Context

**Gathered:** 2026-11-13
**Status:** Ready for planning

<domain>
## Phase Boundary

Extend the existing optional/default-off GabbaBoy DMG-CPU-B profile to one project-generated 32 KiB MBC1 battery-backed type `$03` cartridge with 8 KiB RAM. Expose its complete battery span through the existing LibFuturo media-copy/import API and prove host-owned save, orderly exit, fresh-process import-before-advance, continued guest progress, and pre-rename save-write failure recovery through source and relocated-installed public consumers on local macOS arm64. Preserve ROM-only DMG and existing CGB/API 7/API 8 behavior.

This phase does not add a LibFuturo save-file format or file I/O. CGB battery media, RTC/timer cartridges, other mapper families, snapshots, ABI changes, crash/power-loss guarantees, other platforms, hosted qualification, release, publication, hardware, and sibling-repository operations remain out of scope.

</domain>

<decisions>
## Implementation Decisions

### Fixture progress oracle
- **D-01:** Use project-authored generated cartridge content with a deterministic per-frame/VBlank progress byte. The public consumer records literal checkpoints `0 → 1`, then a fresh process imports `1` before guest work and continues to `2`. This proves the selected frame-level save journey without adding an input feature or claiming a commercial game.
- **D-02:** Initialize the selected battery byte deterministically when the generated cartridge first sees erased `$FF` RAM; keep the expected byte values and full 8,192-byte media-span literals independent of the fixture builder.

### Host save identity and import
- **D-03:** Keep the save envelope consumer-owned and test-only. Bind it to the exact content digest, selected profile/configuration, media identity, exact 8,192-byte extent, and payload integrity. Validate the complete envelope before calling `lf_import_media`; do not define a LibFuturo save-file format.
- **D-04:** Import only after the matching cartridge has loaded and before its first positive `lf_advance`. Treat `guest_generation` as the pinned core's media-change token; keep it distinct from host revision and durable acknowledgment. Check full media bytes as well as the fixture's progress byte.
- **D-05:** Wrong content/profile/media identity, malformed/truncated envelope, wrong extent, and import refusal controls must leave the current media and guest continuation available. Host-envelope rejection happens before native import.

### Failed host replacement
- **D-06:** Inject the host-write failure after partial staging but before final atomic rename. Verify the previous selected file, its acknowledgment, and exact prior payload remain unchanged, then restore that save in a fresh process. This matches `LC-HOST-01`; do not claim post-rename uncertainty, crash recovery, or power-loss durability.

### Agent's Discretion
- Keep the existing profile/configuration identifiers and API revision. Increment only the adapter behavior revision if needed to identify the newly declared DMG media behavior.
- Select the smallest clear test-only envelope encoding and reuse existing local SHA-256 and atomic-replacement test patterns where they fit; do not add a dependency.
- Use separate public consumer process modes and CMake orchestration consistent with the existing Nesturbator save/restart path.
- Keep profile-level media extent content-dependent: ROM-only content has no battery span; the selected MBC1 cartridge reports exactly 8,192 bytes.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Approved scope and project contract
- `.planning/workstreams/gabbaboy/ROADMAP.md` — v1.2 phase goal, success criteria, exclusions, and verification boundaries.
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` — the ten v1.2 requirements and traceability.
- `.planning/workstreams/gabbaboy/MILESTONE-CONTEXT.md` — selected cartridge topology, host ownership, evidence limits, and milestone rationale.
- `.planning/workstreams/gabbaboy/STATE.md` — accepted scope, workstream sequencing, verification expectations, and shared-tree constraints.
- `.planning/PROJECT.md` § Context and § Constraints — game-save persistence as core acceptance; host owns save identity, writes, and acknowledgment.
- `docs/contract.md` § LC-HOST-01 — caller-owned media copies, host identity/extent validation, pre-rename failure behavior, and the limit that media access does not promise crash safety.

### Existing GabbaBoy contract and fixture boundary
- `docs/gabbaboy-profile.md` — current DMG profile admission, output/input contract, local qualification, and unsupported media boundary.
- `tests/fixtures/gabbaboy/README.md` — current generated fixture provenance and lawful-content requirements.
- `tests/installed-consumer/gabbaboy_fixture.h` — current project-owned generated ROM fixture and independent-source pattern.
- `build/gabbaboy/_deps/gabbaboy-src/docs/cartridge-and-saves.md` — exact configured GabbaBoy v0.3.0 MBC1 type `$03` battery contract; use only while it remains the configured pinned source.
- `build/gabbaboy/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h` — exact pinned battery-size/copy/import/generation signatures and errors.

### Public API and adapter seams
- `include/libfuturo/libfuturo.h` — public profile, media record, `lf_copy_media`, and `lf_import_media` contracts.
- `src/gabbaboy_adapter.c` — current DMG/CGB content admission and profile declaration; candidate ROM is probed before replacement.
- `src/synthetic.c` — public media-operation dispatch; GabbaBoy currently returns unsupported.
- `src/libfuturo_internal.h` — core-adapter media dispatch declarations.
- `src/nesturbator_adapter.c` — existing content-selected media copy/import and generation-baseline pattern.

### Consumer and evidence patterns
- `tests/installed-consumer/nesturbator_session.c` — public consumer's test-owned save envelope, exact identity checks, and writer/restorer process modes.
- `cmake/ExpectNesturbatorSaveRestart.cmake` — generated fixture digest check, distinct-process restart, controlled pre-rename failure, and prior-save recovery.
- `scripts/check.sh` — canonical required-result and artifact identity path; extend only with evidence that catches this recurring project-owned behavior.
- `.planning/workstreams/gabbaboy/milestones/v1.0-phases/01-dmg-public-consumer-qualification/01-CONTEXT.md` — prior DMG profile decisions and qualification limits.
- `.planning/workstreams/gabbaboy/milestones/v1.1-phases/02-cgb-public-consumer-qualification/02-CONTEXT.md` — current CGB profile boundaries and persistence deferral.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/nesturbator_adapter.c` already copies caller-owned battery spans and applies a load-time generation baseline; follow its status and ownership discipline where it matches GabbaBoy's semantics.
- `tests/installed-consumer/nesturbator_session.c` and `cmake/ExpectNesturbatorSaveRestart.cmake` already prove host envelope identity, fresh-process restore, and prior-save recovery after a pre-rename failure.
- `tests/installed-consumer/gabbaboy_fixture.h` and `tests/fixtures/gabbaboy/README.md` establish a project-owned generated-ROM pattern without packaging upstream demo or commercial content.

### Established Patterns
- `src/gabbaboy_adapter.c` calls `gbb_probe_rom` and checks `info_is_selected_rom` before `gbb_load_rom`; preserve that preflight ordering when adding the single selected MBC1 topology.
- `src/synthetic.c` owns public `lf_copy_media` / `lf_import_media` dispatch and currently routes GabbaBoy to `LF_UNSUPPORTED`; new calls belong in the adapter boundary, not the public API struct layout.
- `docs/contract.md` defines media generations as core tokens, while host save identity, revision, writes, and acknowledgment remain separate.
- Installed GabbaBoy tests run against a relocated package; preserve per-process path isolation and never change live checkout/build permissions.

### Integration Points
- The new admitted MBC1 cartridge must update DMG profile declaration, load validation, media dispatch, generated source fixture, both public consumers, canonical required-result validation, and the GabbaBoy guide/support record together.
- The CGB path must continue to reject media and retain its ROM-only admission; default-off, API 7, and Muhtari API 8 regressions remain the compatibility baseline.
</code_context>

<specifics>
## Specific Ideas

- Use exact 32 KiB ROM-only and MBC1 battery fixtures at the installed public API boundary. The selected MBC1 header is type `$03`, ROM-size code `$00`, RAM-size code `$02`, with an 8 KiB media span.
- The host envelope is test-only; do not prescribe application save locations, user-facing autosave policy, or a stable save format.
- Run automated commands in the background. Before the long canonical route, use short fixture-generation and focused source/installed preflights. Do not change checkout/build permissions to demonstrate isolation.
</specifics>

<deferred>
## Deferred Ideas

- CGB battery media and additional mapper/RAM topologies require separate accepted content matrices and evidence.
- MBC3 RTC catch-up needs an explicit wall-clock, rollback, pause, and replay policy.
- Crash/power-loss recovery, `fsync` guarantees, portable saves, snapshots, broader game support, and other platforms remain separate outcomes.
</deferred>

---

*Phase: 3-DMG Battery Save Consumer Proof*
*Context gathered: 2026-11-13*
