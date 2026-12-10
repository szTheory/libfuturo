# Phase 14: Correlated Replay and CI Evidence — Research

**Researched:** 2026-12-08
**Domain:** macOS host replay instrumentation, bounded frame evidence, GitHub Actions artifact retention
**Confidence:** HIGH for existing repository seams and workflow; Phase 14 planning resolves the report schema, evidence caps, and retention policy below.

## User Constraints

- Use generated NROM content and the existing exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` route.
- Keep the relocated public consumer's independent fixture oracle and the installed player check independently attributable.
- Reuse the Phase 13 replay command/evidence contract; keep it internal to tests and diagnostics, not a public SDK/ABI.
- Capture software core output and LibFuturo app-rendered output only. Do not request ScreenCaptureKit/system recording permission, expand privacy, or claim display/physical latency.
- Keep operation local, bounded, explicitly replay-triggered, generated-content-only, and preserve test-owned cleanup behavior. No unrelated repository work.

## Phase Requirements

| ID | Description | Research support |
|---|---|---|
| TIME-01 | Record bounded monotonic timestamps for input, advance, output, invalidation, render, and audio submission with guest and host callback identities. | `LFHostSession` already exposes test-only observer events around input, advances, audio/frame completion, and invalidation; rendering and audio submission need timestamped callbacks correlated to these events. |
| FRAME-01 | Save selected core and app-rendered frames as bounded timestamped artifacts correlated to the event report. | Core frame is available from session observer; `LFHostView` already renders its production layer into in-memory RGBA under host testing. Add bounded serialization on the existing replay route. |
| CI-01 | Reuse canonical replay in CI and preserve compact redacted logs, events, and selected frames on failure without system capture permission. | `scripts/check-macos-player.sh --replay` is canonical, preserves task scratch on failure, and `.github/workflows/native.yml` currently runs the general check script but does not run replay or upload replay artifacts. |

## Summary

Phase 14 should add a bounded evidence collector to the existing Phase 13 replay flow. Timestamp observer events with a monotonic clock at the source seam, attach stable advance/frame sequence identifiers, and record render and audio-submission callbacks as distinct host events. The current observer already distinguishes input sampled, core advance start/finish, frame invalidation, and completed frame/audio, but the native smoke run currently emits only observations/results; it does not yet persist a correlated timeline or frames. [VERIFIED: `tests/installed-macos-host/LFHostSessionTesting.h:28-50`; `src/macos-host/LFHostSession.m:807-848,916-1010,1094`]

Save selected core output and app-owned render images from generated replay only. Keep the existing fixture expectations as correctness oracle; frame images are triage artifacts. Validate every event and artifact against explicit schema, ordering, identity, timestamp monotonicity, sequence links, and caps. Extend the canonical command so it retains only the intended compact diagnostics on failure and cleans scratch on success. Then add a focused native workflow step that invokes the same command and uploads the report, selected frames, and redacted logs on failure. Keep regular fast checks first and the native replay integration bounded. [VERIFIED: `.planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-RESEARCH.md`; `scripts/check-macos-player.sh:552-770`; `.github/workflows/native.yml`]

**Primary recommendation:** Extend the Phase 13 `--replay` bundle and native smoke test in place; use monotonic source timestamps and correlated sequence IDs, serialize selected in-memory core/app frames as metadata-free lossless PNG through existing ImageIO/CoreGraphics, validate caps before writing, and wire that canonical command into a dedicated macOS CI step with failure-only artifact upload.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Guest input/advance/frame/audio event timestamps | Host session test instrumentation | Replay evidence collector | Source-level times best represent when input was sampled and core work began/finished. |
| App-render timestamp and capture | macOS host view test seam | Replay evidence collector | Capture must describe LibFuturo's own render output, not WindowServer/display composition. |
| Evidence schema, limits, consistency checks | Replay test workflow | CI artifact step | One validator can enforce timestamp, identity, sequence, size, and file allowlist rules locally and in CI. |
| Failure artifact retention | GitHub Actions workflow | Canonical replay script | Script preserves compact failure scratch; workflow uploads only that run-owned directory. |

```text
Generated NROM + canonical scenario
   ├──> relocated public consumer ──> independent fixture oracle ──┐
   └──> installed player ──> sampled input / guest advances         │
                         ├──> core frame + audio output             ├──> versioned event report
                         └──> invalidation / app render + image     │    + selected frame files
                                                                    └──> local result / CI artifact on failure
```

## Existing Implementation Seams

- `scripts/check-macos-player.sh --replay REPORT_PATH [--scenario PATH]` is the canonical local entry. It validates and snapshots a scenario, generates the NROM fixture, runs relocated consumer first, runs `native_nes_playback` only after consumer pass, combines independently attributed evidence, deletes scratch on pass, and preserves scratch on failure. [VERIFIED: `scripts/check-macos-player.sh:552-770`]
- Replay evidence logic and pure contract tests live at `tests/installed-macos-host/replay_evidence.py` and `test_replay_evidence.py`; app replay context validation is in `test_replay_app_context.py`. Extend these rather than introducing a second command or report path. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:690-692,956-961`; `.planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-02-PLAN.md`]
- `LFHostSessionTesting.h` is guarded by `LF_HOST_SESSION_TESTING`; it exposes a test-only observer and clock seam. Existing event values include advance start/finish, input sampled, core advance start, and frame invalidation scheduled. [VERIFIED: `tests/installed-macos-host/LFHostSessionTesting.h:5-7,28-50`]
- `LFHostSession.m` calls observer around input sampling, core advance, completed frame/audio output and invalidation. The observer callback currently carries frame/audio payload and sampled buttons, but no explicit sequence identifier; add correlation fields in test-only event context or derive them from monotonic guest advance/frame counters at this seam. Avoid production public headers. [VERIFIED: `src/macos-host/LFHostSession.m:807-848,916-1010,1094`]
- `LFHostView.captureProductionViewForFrame` renders the app-owned layer to in-memory RGBA using CoreGraphics. It is an app-render boundary; it does not prove compositor or physical display output. [VERIFIED: `src/macos-host/LFHostApplication.m:392,559-629,1862`]
- The audio output schedule occurs after successful core result validation and before advance-finished observer delivery. Instrument the actual submit point so the report distinguishes output availability from audio submission. [VERIFIED: `src/macos-host/LFHostSession.m:986-1010`]

## Standard Stack

### Core

| Tool | Version | Purpose | Why standard |
|---|---|---|---|
| Existing C/Objective-C host and test targets | repository toolchain | Instrument source callbacks and capture app view | Phase scope is bounded to the current native test path; no new package needed. |
| Python 3 standard library | repository runtime | Evidence schema validation and frame/report contract tests | Existing replay helper is Python and already validates structured evidence. |
| CMake/CTest | project configuration | Focused native replay and test-only host checks | Existing native suite registers replay and app context tests. |
| GitHub Actions artifact action | workflow-pinned action already used or approved pin | Preserve failure evidence | Existing native workflow is the hosted macOS gate; artifact upload should be scoped to intended diagnostic files. |

No new third-party dependency is recommended. Avoid encoded video, logging libraries, and ScreenCaptureKit in this phase.

## Recommended Implementation Pattern

1. Keep the scenario snapshot as the single input to both independent boundaries. Derive the report identity from the exact build/package/profile/fixture and separate consumer/app run IDs already used by Phase 13.
2. In the test-only observer path, call a monotonic clock at event occurrence and associate events with a guest advance index and output frame sequence. Record host callback events separately (invalidation, render, audio submit) so coalesced render callbacks remain visible rather than fabricated as guest frames.
3. Capture core frames from observed `LFHostFrame` and app-rendered frames from `captureProductionViewForFrame`; select bounded checkpoints (not every frame by default). Store metadata-free lossless PNG images with dimensions, pixel format, timestamp, capture boundary, guest sequence, byte length and digest in the report.
4. Validate report schema, monotonic timestamps, legal event ordering, cross-references, exact file allowlist, image dimensions/length/digest, per-file and total bundle caps, and absence of path/content/private data before declaring success or packaging failure evidence.
5. Keep normal success scratch disposable. On failure preserve a compact task-owned directory with only redacted logs, structured event/report files, and selected frames. In CI upload that explicit directory with `if: failure()` and a short retention period; ensure the check remains failed even if upload succeeds.

## Common Pitfalls

- **Using wall clock:** clock adjustments can make event order appear negative. Use the existing monotonic clock seam and serialize integer nanoseconds/ticks with declared units.
- **Conflating guest frames and host callbacks:** a guest advance may produce a frame while multiple invalidations coalesce into fewer draws. Give guest progress and host callback events distinct identifiers and types.
- **Timestamping after callback delivery:** queue delay would be mistaken for source event time. Capture at input sampling, core boundary, render, and actual audio submission points.
- **Overcapturing:** saving every image can make CI artifacts large. Select checkpoints, enforce image count, dimension, per-file and total byte limits, and stop collection at the cap with explicit status.
- **Treating PNG bytes as correctness oracle:** encoding can vary while pixels match. Keep fixture-owned pixel checks independent; validate decoded pixels or deterministic raw-buffer digests as appropriate.
- **Uploading the whole scratch directory:** scratch can contain scenario input, fixture files, arbitrary logs, or paths. Build a dedicated allowlisted evidence directory and test its contents before upload.
- **Claiming display latency:** core/app timing excludes WindowServer, physical display, and input-to-photon timing.

## Validation Architecture

Cheapest checks first; no verification was run during this research step.

1. **Pure report/limit tests (<30s):** extend `python3 -B tests/installed-macos-host/test_replay_evidence.py` with timestamp ordering, event-to-sequence consistency, frame metadata/digest, file allowlist, cap boundary, redaction, and malformed/missing evidence controls. Extend `test_replay_app_context.py` for capture selection/cap context validation.
2. **Static/product boundary checks:** run the existing `check-product-boundary.py` and focused test-only CTest filters for host observer/render/audio seams. Confirm new collector symbols and capture paths remain testing-only and absent from product binary/interface.
3. **Canonical bounded native replay:** on macOS, build exact test app/package with `LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1` and `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1`; run `./scripts/check-macos-player.sh --replay <task-temp>/report.json [--scenario <scenario.json>]` once, then repeat once to prove run IDs differ while guest observations remain stable. Use task-owned temporary output and confirm app termination.
4. **Failure-retention control:** run a deliberately wrong but well-formed generated checkpoint through canonical replay; assert nonzero status, consumer/app stop ordering as appropriate, report failure, only allowlisted bounded diagnostics retained, and cleanup of test-owned app processes. This must not turn the failed replay into a passing CI job.
5. **Hosted integration:** add a dedicated native.yml replay step after existing cheap/preflight checks and before unrelated PAL qualification if that minimizes repeated setup. Upload the dedicated artifact directory with failure condition only; verify workflow artifact path and retention settings. Do not run a second independent replay implementation in YAML.

### Required validation coverage

| Requirement | Focused behavior | Evidence/command |
|---|---|---|
| TIME-01 | monotonic timestamps, event ordering, input/advance/frame/audio/render associations, host-vs-guest distinction | pure contract tests + bounded native replay |
| FRAME-01 | selected core and app images match metadata, bounds, and report correlations | pure image/evidence contract checks + native app capture |
| CI-01 | canonical command, generated-only replay, redacted failure artifact, remains failing | wrong-checkpoint control + native workflow artifact upload |

## Security and Privacy Boundaries

- Do not serialize fixture bytes, saves, source content paths, user identifiers, host paths, credentials, or unrelated machine facts. This phase only captures generated NROM replay data.
- Restrict frame/event instrumentation to the test replay route and test-only host seams. Phase 15 owns any user-triggered manual capture UI.
- No ScreenCaptureKit, system capture entitlement/permission, uploads outside GitHub's run artifact, network listeners, or persistent background capture.
- Keep the core consumer oracle independent from player visual evidence; screenshots cannot convert a failed expected-output assertion into success.

## Sources

### Primary — in-repository source of truth

- `.planning/workstreams/macos-player/ROADMAP.md` — Phase 14 success criteria and separation from Phase 15.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — TIME-01, FRAME-01, CI-01 and privacy/out-of-scope requirements.
- `.planning/workstreams/macos-player/research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md` — accepted capture boundaries, limits, local-only output, and CI recommendations.
- `.planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-RESEARCH.md` and `13-02-PLAN.md` — prior replay architecture and test contracts.
- `scripts/check-macos-player.sh:552-770` — canonical replay, independent boundary ordering, success cleanup/failure preservation.
- `tests/installed-macos-host/LFHostSessionTesting.h:28-50`, `src/macos-host/LFHostSession.m:807-848,916-1010,1094` — observer seam and event production.
- `src/macos-host/LFHostApplication.m:392,559-629,1862` — app-owned frame capture seam.
- `.github/workflows/native.yml` — current macOS job ordering; it runs `./scripts/check.sh` and package checks but has no explicit replay artifact step.
- `tests/installed-macos-host/replay_evidence.py`, `test_replay_evidence.py`, `test_replay_app_context.py` — evidence contract and focused validation seams.

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|---|---|---|
| A1 | Existing host test targets can expose render/audio-submit timestamps without changing production API/ABI. | Recommended implementation | If not, scope may require a minimal internal seam or reduce which callbacks can be timestamped. |
| A2 | A first-party image encoding or existing platform encoder is sufficient for selected frame artifacts without a new dependency. | Standard stack | If neither is practical within caps, planner should compare raw RGBA versus a built-in encoder, not immediately add a third-party codec. |
| A3 | A single bounded replay integration fits the existing 20-minute native workflow budget. | Validation architecture | If not, split CI replay into an appropriately bounded job while keeping the local command identical. |

## Resolved Planning Decisions (2026-12-08)

- **Report/timestamp schema:** Use `schema_version: 2` and monotonic integer nanoseconds (`monotonic_time_unit: ns`); event sequence numbers remain process-local and monotonic.
- **Frame encoding and evidence caps:** Serialize metadata-free lossless PNG through existing ImageIO/CoreGraphics. Capture three core/app image pairs. Bound replay to 15 seconds and 2,048 events; each image dimension is at most 1,024 pixels, each PNG at most 2 MiB, the report at most 512 KiB, and combined evidence at most 16 MiB.
- **CI retention:** Retain the native CI diagnostic artifact only on failure for 3 days. Successful run data remains ephemeral.

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|---|---|---|---|---|
| macOS/Xcode/AppKit | Native app build and render capture | Required in macOS CI; not probed here | CI runner `macos-15` | No substitute for app-render capture; run the same pure contract tests on other hosts. |
| Python 3 | Evidence helper and tests | Not probed here | Existing project command `python3` | None for schema/evidence checks. |
| CMake/CTest | Existing native test targets | Not probed here | Project-configured | None for native replay route. |

## Metadata

**Confidence breakdown:**
- Existing architecture/seams: HIGH — inspected current source and workflow.
- Recommended approach: HIGH — follows accepted due diligence and Phase 14 roadmap.
- Exact caps, image encoding, and CI retention duration: resolved by Phase 14 planning decisions above; native execution assumptions A1-A3 remain listed for validation during implementation.

**Research date:** 2026-12-08
**Valid until:** 2027-01-07 (stable project seams; recheck workflow before execution)
