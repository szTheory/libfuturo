# Phase 4: GabbaBoy DMG Consumer Qualification - Context

**Gathered:** 2026-11-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Freshly qualify the selected GabbaBoy DMG MBC1 battery route through LibFuturo source and relocated installed consumers using the exact pinned core and a generated fixture. The evidence must describe the current LibFuturo source tree and tie it to the fixture, installed package, consumer binaries, and run results. A passing result is a hard prerequisite for Phase 5 app integration.

</domain>

<decisions>
## Implementation Decisions

### Exact source and profile
- Use GabbaBoy v0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6`.
- Select `gabbaboy-dmg-v1` with `gabbaboy-dmg-default`.
- Capture the exact LibFuturo commit and effective source-tree fingerprint for the fresh run; historical evidence does not satisfy this gate.

### Generated fixture and oracle
- Use the project-authored DMG MBC1 battery fixture, independently checking its 32 KiB size, type `$03`, 8 KiB battery RAM, and absence of RTC.
- Require the public source and relocated installed consumers to match the independent input, 160×144 video, and stereo PCM observations.
- Bind fixture bytes and both consumer binaries to the captured source/package identity and reports.

### Consumer isolation and gate
- Build and run an independent consumer against the relocated installed package while checkout, build, and original staging paths are denied.
- Reject a wrong source pin, fixture or artifact identity, oracle mismatch, missing evidence, or an isolation failure.
- Keep app integration out of this phase. Any qualification failure blocks Phase 5 until resolved.

### the agent's Discretion
- Reuse the existing source-consumer, relocation, fixture-check, fingerprint, and result-validation routes where they satisfy these requirements.
- Keep generated build artifacts and scratch data in their established ignored or temporary locations; preserve unrelated shared-worktree changes.
- Record fresh evidence in this phase's qualification report with links or hashes for the underlying machine-readable outputs.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/installed-consumer/gabbaboy_session.c` exercises the public API and prints the selected DMG route result.
- `tests/installed-consumer/relocate-gabbaboy.sh` stages the installed package, moves it, denies checkout/build/staging access, and validates a fixed installed test inventory.
- `tests/fixtures/gabbaboy/README.md` records the generated DMG battery fixture recipe and digest.
- `scripts/source-worktree-fingerprint.sh`, `cmake/ValidateGabbaBoyResults.cmake`, and the result-control tests provide source identity and fail-closed validation patterns.

### Established Patterns
- `scripts/check.sh` captures the LibFuturo commit and effective worktree fingerprint before building, runs canonical CTest routes, and records source/installed route identities.
- The relocation route requires the pinned upstream checkout to be clean and verifies isolation with per-process macOS sandbox rules.
- Existing route markers state the profile, configuration, source revision, video interval, and stereo signed-16 audio format.

### Integration Points
- CMake registers `gabbaboy_source_session` and `gabbaboy_installed_consumer` as separate required consumer routes.
- Phase-local evidence belongs under `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/`.
- The Phase 5 dependency is the current passing qualification, not the mere presence of DMG host code or historical reports.

</code_context>

<specifics>
## Specific Ideas

Follow the accepted v1.2 milestone context and Phase 4 roadmap criteria exactly. Keep the source/fixture/relocation gate ahead of any additional app integration.

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within the approved Phase 4 boundary.

</deferred>
