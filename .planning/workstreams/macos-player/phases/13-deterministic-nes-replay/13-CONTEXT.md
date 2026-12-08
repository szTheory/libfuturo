# Phase 13: Deterministic NES Replay - Context

**Gathered:** 2026-12-07
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver the generated NROM replay and reusable versioned evidence contract through both a relocated public LibFuturo consumer and the installed macOS player, using the exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` profile. This phase establishes deterministic input and independent output checks; timestamp correlation, saved app-render frames, CI failure retention, and user-triggered diagnostic UI remain in later phases.

</domain>

<decisions>
## Implementation Decisions

### Replay harness
- Reuse the existing project-generated Nesturbator NROM fixture and native macOS NES playback/interaction smoke paths; do not add another emulator, player process protocol, or remote-control surface.
- Keep the relocated public consumer and installed-player checks independent. The consumer proves the exact public package/profile result; the player check proves scripted input reaches the installed app and playback ends cleanly.
- Use generated content only. Do not test or claim behavior for the reported retail title as part of this phase.

### Evidence contract
- Define one local, versioned structured evidence bundle that later profiles can reuse. Include the exact player/core/package/profile identity, generated fixture identity, input script, expected checkpoints, consumer/app run identities, and pass/fail outcome.
- Keep the evidence format internal to the test and diagnostic workflows; this phase does not introduce or freeze a public SDK API or ABI.
- Treat fixture expectations as the correctness oracle. Images and app presentation evidence in later phases help locate a mismatch but do not replace the oracle.

### Verification boundaries
- Pin Nesturbator v0.1.20 and `nesturbator-ntsc-v1`; fail on identity, fixture, expected-output, or evidence mismatch and on any dependency on the checkout/build tree from the relocated consumer.
- Run the installed app only through the task-owned smoke harness and its bounded scratch area. Preserve user-launched applications and wait for test-owned app processes to exit before another native run.
- Do not require app installation into the maintainer's Applications folder for replay verification; use the exact test-built app bundle.

### Decided autonomously
- [Replay harness] Q: "Should Phase 13 add a separate runner or reuse existing fixtures and host smoke paths?" → Selected: "Reuse the generated NROM fixture, relocated consumer, and native smoke paths" — undoing this local harness choice is cheap and avoids duplicating established coverage.
- [Evidence contract] Q: "How should the reusable result be represented?" → Selected: "A compact versioned structured bundle containing run identities, script, expected checkpoints, and outcome" — it is a test artifact, not a public SDK contract, and can evolve under its version field.
- [Verification boundary] Q: "Which content and player boundary should the first replay exercise?" → Selected: "The generated NROM fixture through the relocated public consumer and installed macOS player" — this is the exact accepted scope and can be repeated without rights or compatibility assumptions about retail content.

### the agent's Discretion
- Choose the specific report filename, fixture/script descriptor layout, test names, and internal helper boundaries while keeping the evidence versioned and the consumer/app results attributable.
- Select deterministic output checkpoints and failure controls from the existing fixture's observable behavior; retain strict independent expectations.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/installed-consumer/nesturbator-package/session.c` builds a project-authored NROM fixture and checks the exact Nesturbator profile, generated video, and audio behavior through the public C API.
- `tests/installed-macos-host/run-native-smoke.sh` already has `nes-playback` and `nes-interaction` modes, invokes the build-only fixture emitter, supervises the installed app, and owns bounded scratch cleanup.
- `scripts/check-macos-player.sh` is the canonical macOS player check entry point and already coordinates exact-package consumer and native player paths.

### Established Patterns
- `tests/installed-macos-host/LFHostSessionTesting.h` exposes a test-only `LFHostSessionObserver` for input, advance, frame, and audio events; production headers exclude it.
- `LFHostView.captureProductionViewForFrame` in `src/macos-host/LFHostApplication.m` captures the app-owned layer in memory under `LF_MACOS_HOST_TESTING`; it does not prove WindowServer or physical-display output.
- Existing package and host checks bind generated fixtures, package/profile identities, run-owned processes, and temporary artifact cleanup separately.

### Integration Points
- Extend the installed-consumer and native smoke evidence from the canonical check script rather than creating a parallel acceptance command.
- Keep package/profile verification at the public relocated consumer boundary, and keep player input/presentation verification at the installed app boundary.
- Phase 14 can add timestamps and saved frame artifacts to the same versioned evidence contract; Phase 15 can use it for opt-in manual sessions.

</code_context>

<specifics>
## Specific Ideas

- Begin with the existing generated NROM route that changes expected output in response to scripted controller input.
- Tie each script action to an explicit guest advance/checkpoint so repeated runs can assert the same input effect and output.
- Preserve exact package and profile identity in the evidence and avoid any broad NES or retail-title compatibility claim.

</specifics>

<deferred>
## Deferred Ideas

- Phase 14 adds monotonic timing events, selected core/app-render frame artifacts, and CI failure evidence retention.
- Phase 15 adds user-triggered local diagnostics, report inspection/redaction, and recovery of already-written events after an abnormal exit.
- System-level window capture, encoded video, another core, and live player control remain outside this phase.

</deferred>
