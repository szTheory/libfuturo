---
phase: 12-experimental-nes-playback-in-the-macos-player
plan: "01"
subsystem: macos-player
tags: [macOS, AppKit, Nesturbator, NES, CMake, arm64, experimental]

requires:
  - phase: 11-exact-nesturbator-package-consumer
    provides: Exact v0.1.15 package identity and relocated public-consumer evidence
provides:
  - Combined SDK route for the exact Nesturbator v0.1.15 macOS arm64 release package
  - Experimental NES host-session tracer and focused RGB24/timing checks
affects: [12-02, 12-03, macos-player]

actuals:
  tokens: 15126
  tasks: 2
  commits: 1
plan_head_before: 52c4c9af73436459e193c50a6ae3caa38ce951cd
plan_head_after: fd6769b47e4fc37ec967d2ea546ec4e3704bd667

tech-stack:
  added: []
  patterns:
    - Exact pinned provider archive admitted through the existing CMake trust gate
    - NES host cadence uses a 60/1 rational policy when provider cadence is undeclared

key-files:
  created: []
  modified:
    - CMakeLists.txt
    - cmake/NesturbatorReleasePackage.cmake
    - src/macos-host/LFDisplayAdapter.h
    - src/macos-host/LFDisplayAdapter.m
    - tests/installed-consumer/nesturbator-package/session.c

key-decisions:
  - Use only Nesturbator v0.1.15 macOS arm64, source 9bc313fcf4e128fb1655ec2d68759f0f33a82734, archive SHA-256 886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c.
  - Keep this local player path experimental; v0.1.15 has no provider receipt, so formal NES support remains gated on a later immutable receipt-bearing release and LibFuturo qualification.
  - Keep app installation suppressed and use dedicated experimental build paths.

requirements-completed: [PLAYER-01, PLAYER-02, PLAYER-04]
coverage:
  - id: D1
    description: Installed public SDK session loads the generated NES fixture and verifies first-frame RGB and PCM output.
    requirement: PLAYER-01
    verification:
      - kind: integration
        ref: build/macos-player-nes/host_tracer --nes-session build/macos-player-nes/nesturbator-fixture-emitter/nesturbator_package_consumer
        status: pass
    human_judgment: false
  - id: D2
    description: Production RGB24 conversion and the independent 60/1 NES host pacing policy pass focused tests.
    requirement: PLAYER-02
    verification:
      - kind: unit
        ref: ctest --test-dir build/macos-player-nes --no-tests=error --verbose -R '^(host_display|host_timing)$'
        status: pass
    human_judgment: false
  - id: D3
    description: Experimental AppKit candidate builds with the local NES picker path and installation suppressed.
    requirement: PLAYER-04
    verification:
      - kind: other
        ref: LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build
        status: pass
    human_judgment: false
    rationale: Plan 12-05's final host-capable native suite verified the product launch, installed bundle, and the same picker/playback route.

duration: 6h 15m
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 01: Experimental NES Playback in the macOS Player Summary

**The experimental macOS candidate builds against the exact Nesturbator v0.1.15 package, with installed-session RGB and PCM output plus focused display and timing checks.**

## Performance

- **Duration:** 6h 15m
- **Started:** 2026-12-07T00:19:21Z
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files modified:** 13 plan-owned files

## Accomplishments

- Added the exact Nesturbator package route to the combined SDK while retaining the existing package identity checks and relocated-consumer proof.
- Built the experimental macOS candidate with the NES picker wired to the production host session. The generated fixture passed the installed public API tracer, including first-frame RGB24 output and mono 48 kHz signed 16-bit PCM.
- Added focused display and timing checks. The 256 by 240 image conversion matched literal expected pixels, malformed rows were rejected, and the host scheduler followed the 60/1 NES policy while provider cadence remained 0/0.
- Kept the build in dedicated local paths, retained the existing A78 and DMG build path, and suppressed app installation. No ROM was added to tracked files.

## Task Commits

1. **Task 1: Add the exact combined Nesturbator package route and RGB24 display adapter** — fd6769b (feat)
2. **Task 2: Verify the exact player image and host cadence** — checks passed; task-specific test and host changes remain in the working tree because their hunks overlap preserved maintainer edits.

The plan commit ledger at summary creation measured one task commit from 52c4c9af73436459e193c50a6ae3caa38ce951cd through fd6769b47e4fc37ec967d2ea546ec4e3704bd667. A separate summary-only commit follows.

## Files Created/Modified

- CMakeLists.txt and cmake/NesturbatorReleasePackage.cmake — exact combined provider package selection and identity gate.
- src/macos-host/LFDisplayAdapter.h and src/macos-host/LFDisplayAdapter.m — validated RGB24 surface conversion.
- tests/installed-consumer/nesturbator-package/session.c — generated NROM fixture emitter used by the installed consumer.
- scripts/check-macos-player.sh, src/macos-host/CMakeLists.txt, src/macos-host/LFHost.h, src/macos-host/LFHostSession.m, and src/macos-host/LFHostApplication.m — experimental build and host-session/picker path.
- tests/installed-macos-host/LFHostTests.m, tests/installed-macos-host/LFDisplayTests.m, and tests/installed-macos-host/LFHostTimingTests.m — installed session, display and timing evidence.

## Decisions Made

- The provider archive is pinned to version, source commit and SHA-256. No floating “latest” package or upstream source checkout is used.
- Nesturbator reports no declared cadence (0/0). The host uses the agreed nominal 60/1 schedule and keeps guest tick measurements distinct from host deadlines.
- This build does not make a formal NES support claim. Qualification still requires a later immutable provider release with its receipt and LibFuturo's own acceptance evidence.
- The AppKit launch and picker interaction remain for Plan 12-02; this plan builds the candidate and proves the installed session and media boundaries.

## Verification

- bash -n scripts/check-macos-player.sh — passed.
- bash scripts/check-nesturbator-package.sh --smoke — passed exact-package and moved-prefix public-consumer checks.
- LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build — passed; exact package identity, notices and content-free bundle checks passed, and installation was suppressed.
- build/macos-player-nes/host_tracer --nes-session build/macos-player-nes/nesturbator-fixture-emitter/nesturbator_package_consumer — passed installed-session profile admission, first-frame RGB, PCM, ticks and mutation refusal checks.
- cmake --build build/macos-player-nes --target host_display host_timing --parallel 2 — passed.
- ctest --test-dir build/macos-player-nes --no-tests=error --verbose -R '^(host_display|host_timing)$' — passed both focused cases. The first managed-sandbox attempt hit a CoreAudio component exception in the existing audio-history case; the same required command passed once via the approved host-capable route.
- git diff --check — passed.

## Deviations from Plan

The implementation and test hunks in the player build script, host/session/app files, and installed-host tests could not be separated safely from pre-existing maintainer changes. They remain in the working tree and were not included in task commits. Only the five independently reviewed task-owned files above were committed; the focused build, tracer and test runs exercised the working-tree candidate. This preserves the supplied staged and unstaged maintainer changes while keeping the source limitation explicit.

## Known Stubs

None found in the plan-owned changes.

## Threat Flags

None beyond the trust boundaries already covered by the plan: the exact archive remains digest and identity checked, local content stays bounded, and the experimental build does not enter release packaging.

## Remaining Limits

- The running AppKit picker and launch flow is not verified here; Plan 12-02 owns that check.
- The app was not installed.
- Formal NES support remains unqualified until the receipt-bearing immutable upstream release and LibFuturo qualification are both available.

## Self-Check

PASSED
