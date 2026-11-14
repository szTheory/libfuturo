---
phase: 02-cgb-public-consumer-qualification
milestone: v1.1
researched: 2026-11-13
source_revision: a3f3390451f9a893aa47475f15a722ada86daaa6
---

# Phase 2 Research: CGB Public Consumer Qualification

## Summary

The pinned GabbaBoy v0.3.0 CGB-CPU-E profile already provides the needed CGB execution mode, header-selected DMG compatibility mode, master-half-dot frame timing and RGB555 frame access. LibFuturo already exposes byte-oriented `LF_VIDEO_RGB24`; implementation therefore belongs in the optional GabbaBoy adapter and existing public-consumer evidence route. No public ABI or dependency change is needed.

The qualification should remain limited to the generated 32 KiB ROM-only fixtures and the exact local macOS arm64 source and relocated installed routes. It does not establish CGB game compatibility, hardware behavior, color or audio perception, persistence, other platforms or hosted qualification.

## Pinned core contracts

- `GBB_PROFILE_CGB_CPU_E` is creatable. The loaded ROM's `$143` byte selects CGB or DMG compatibility mode. PGB-marked values are rejected by probe and load with `GBB_UNSUPPORTED_EXECUTION_MODE`. The core's broader MBC and ROM-size support exceeds this phase's no-save 32 KiB ROM-only admission boundary. See `build/check/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h` and `docs/native-integration.md` in the pinned source.
- CGB guest KEY1/STOP may switch CPU speed, but `gbb_run` budgets and reports master half-dots at both speeds. A frame is 140,448 half-dots. The modeled speed-switch pause consumes budget across calls; a budget too small for one operation may return zero consumed half-dots. Keep frame timing in LibFuturo's existing `LF_TIME_FRAME` unit and verify CGB instruction-tail and output bounds before reusing DMG maxima.
- `gbb_run_audio` emits 48 kHz signed 16-bit interleaved stereo; its capacity and output count are complete audio frames. LibFuturo reports scalar channel counts, so the adapter must convert frames to pairs without mixdown. The exact CGB maximum and the existing 804-frame DMG scratch capacity must be checked against the pinned implementation as part of the implementation task; do not treat the prior DMG bound as already proven for CGB.
- `gbb_copy_frame_rgb555` produces a 160x144 frame of native-endian `uint16_t` values `R | G << 5 | B << 10`. Its destination must be two-byte aligned, pitch must be even and at least 320 bytes, and capacity must cover `143 * pitch + 320`. The core applies no color correction; each 5-bit channel expands with `(c << 3) | (c >> 2)`. The caller-owned LibFuturo RGB24 destination has a byte-oriented stride, so per-instance aligned native scratch followed by row conversion preserves the existing public contract.

## Existing implementation and test seams

| Concern | Existing seam | Planning implication |
|---|---|---|
| Profile creation and metadata | `src/synthetic.c` profile dispatch and `src/gabbaboy_adapter.c` DMG profile constants | Add a separately identified optional CGB profile/configuration. Preserve DMG identity and behavior; do not change public structs or enum values. |
| Timing and audio | `src/gabbaboy_adapter.c` currently bounds native request, instruction debt and audio storage with DMG constants | Derive and document CGB-safe bounds from the pinned source and generated fixture, including double-speed and switch-pause cases, before relying on shared constants. |
| Video output | Adapter currently copies one-byte DMG shade frames; `src/nesturbator_adapter.c` already publishes caller-owned RGB24 | Add aligned RGB555 scratch, checked RGB24 extent/capacity, explicit R/G/B channel expansion, and padding preservation. Reject short spans before guest advancement or caller writes. |
| Consumer oracle | `tests/installed-consumer/gabbaboy_session.c`, `gabbaboy_fixture.h`, and `gabbaboy_oracle.h` | Add native-CGB and DMG-compatibility generated fixtures and independent literal color, progress, input and audio assertions. Keep the DMG consumer's CGB-header refusal control. |
| Evidence and relocation | `CMakeLists.txt`, `cmake/ValidateGabbaBoyResults.cmake`, `cmake/ExpectGabbaBoyOracleFailure.cmake`, `tests/installed-consumer/relocate-gabbaboy.sh`, and `scripts/check.sh` | Extend the existing paired source/installed result rows with distinct CGB profile/configuration identities. Preserve package/source/fixture hashes and prove the installed consumer cannot reach checkout/build paths. Do not add a parallel job or validator. |

## Failure cases the plan must cover

1. Header-selected native CGB and DMG compatibility modes load and report the expected profile; PGB and out-of-matrix cartridges are rejected without replacing a loaded session.
2. The RGB24 oracle detects wrong channel expansion/order, incorrect dimensions/progress, overwritten row padding, insufficient capacity, and arithmetic overflow. Rejected preflight preserves caller spans and guest continuation.
3. A frame advance reports exact frame-level input, bounded complete stereo output and correct time while checking the CGB speed-switch/tail cases against the pinned contract.
4. Source and relocated installed consumers pass the same CGB fixtures and independent oracle. Altered profile/configuration, source, fixture or package identity and a deliberately wrong oracle are rejected.
5. Existing DMG, default-off/API 7 and Muhtari API 8 NTSC/PAL checks remain required regressions.

## Validation Architecture

- During implementation, build and run only the focused GabbaBoy source-consumer tests relevant to the current task, together with the new CGB fixture/oracle and its deliberate wrong-oracle control. Retain CTest's explicit failure output; do not rerun the full canonical route after every task.
- Before phase close, run one final `./scripts/check.sh` route for API 7/default-off, both GabbaBoy profiles, source and relocated installed evidence, then run `./scripts/check-muhtari-api8.sh` for the preserved API 8 NTSC/PAL compatibility route. Record timings if the canonical run exposes a clear critical-path opportunity; current evidence does not justify new jobs, caching or sharding.
- All acceptance behavior is agent-verifiable through public consumers and identity-bound local reports. No maintainer UAT is needed for this fixture-level software-profile claim.
- This research performed source inspection only; no implementation or tests were run. Exact CGB sample maxima, RGB fixture literals and consumer result rows remain implementation-time checks.

## Evidence limits

The checked source is GabbaBoy v0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6`. Its CGB-CPU-E implementation and generated fixtures support only the scoped software-profile evidence. The core's release support record says CGB game-level compatibility is not established. Physical hardware accuracy, perceptual output, save/RTC behavior, snapshots, hosted execution and other platforms remain unqualified.
