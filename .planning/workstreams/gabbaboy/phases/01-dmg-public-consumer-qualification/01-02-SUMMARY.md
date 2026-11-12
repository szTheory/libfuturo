---
phase: 01-dmg-public-consumer-qualification
plan: "02"
subsystem: api
tags: [c, cmake, gabbaboy, audio, profile]

requires:
  - phase: 01-01
    provides: Exact-source cadence, generated ROM fixture, audio bounds, and STOP behavior evidence.
provides:
  - Optional default-off GabbaBoy DMG adapter reachable through LibFuturo's public API.
  - Public source consumer checking the generated frame, stereo output, scalar count, profile identity, and bounded output spans.
  - Executable default-off refusal check and profile/audio contract guidance.
affects: [01-03-public-input-refusal-coverage, installed-consumer, canonical-check]

actuals:
  tokens: 19364
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [opt-in-static-core-adapter, public-consumer-oracle, isolated-default-off-regression]

key-files:
  created:
    - src/gabbaboy_adapter.c
    - tests/installed-consumer/gabbaboy_session.c
    - tests/gabbaboy_disabled.c
    - docs/gabbaboy-profile.md
  modified:
    - CMakeLists.txt
    - src/synthetic.c
    - src/libfuturo_internal.h
    - include/libfuturo/libfuturo.h
    - docs/contract.md
    - cmake/CheckContract.cmake

key-decisions:
  - "Keep GabbaBoy default-off and bind enabled build identity to the exact source, target configuration, adapter, profile, and toolchain inputs."
  - "Preserve existing public layouts; audio capacity and produced counts are scalar interleaved channel values."
  - "Publish only a fresh validated frame and initialized staged output after normal bounded completion."

patterns-established:
  - "Exercise selected native profiles through an independent consumer that includes only public headers and owned fixture/oracle helpers."
  - "Test default-off profile absence against the ordinary production library, not only the test-only library."

requirements-completed: [PROFILE-01, PROFILE-02, COMPAT-01, DOC-01]
coverage:
  - id: D1
    description: The opted-in public consumer queries, creates, loads, advances, and destroys the exact DMG profile and checks pixel, stereo audio, progress, identity, and caller-span guards.
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_source_session$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: The ordinary default-off production build rejects the optional profile, capability, and instance requests.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-default-off -R '^gabbaboy_disabled$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D3
    description: Public declarations and contract guidance define scalar interleaved audio counts and trace the measured DMG rules to executable consumer evidence.
    requirement: DOC-01
    verification:
      - kind: other
        ref: "ctest --test-dir build/gabbaboy -R '^(gabbaboy_source_session|contract_traceability)$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false

duration: 31min
completed: 2026-11-12
status: complete
---

# Phase 1 Plan 02: Optional DMG profile and public source consumer

**LibFuturo now builds an opt-in GabbaBoy DMG adapter and verifies its public frame and stereo output against an independent generated-ROM oracle.**

## Accomplishments

- Added `LIBFUTURO_ENABLE_GABBABOY`, default OFF. Only the production `libfuturo` target links the selected GabbaBoy core; browser builds reject the native-only profile.
- Added profile and lifecycle dispatch, bounded private video/audio staging, explicit button mapping, native instruction-tail accounting, and fresh-frame validation.
- Added a public source consumer checking profile/capabilities, generated ROM loading, frame pixels, stereo sample counts and channel values, progress, build identity, and buffer guards.
- Added a default-off consumer linked to the ordinary production library. It verifies that profile query, capability query, and creation remain unavailable when the option is OFF.
- Documented the local source route, scalar stereo-count meaning, measured frame rules, ownership, and unsupported capabilities without changing public struct layouts.

## Verification

- `gabbaboy_source_session`: passed (0.32 s).
- `contract_traceability`: passed (0.12 s).
- `gabbaboy_disabled`: passed (0.02 s).
- `git diff --check`: passed.

The checks establish the selected source route and default-off profile behavior on this local macOS arm64 build. They do not establish installed-package behavior, the complete input/STOP and refusal matrix, the canonical compatibility route, hosted CI, or other platforms.

## Task commits

1. `2c2dad4` — `feat(gabbaboy): add opt-in DMG source consumer`
2. `1b6ed1f` — `docs(gabbaboy): define DMG profile and stereo contract`

## Issues encountered

The first default-off configure reused a dependency directory outside its build tree and was rejected by the repository's source-isolation check. A fresh isolated `build/gabbaboy-default-off` configured and passed without fetching GabbaBoy.

## Next plan

Plan 03 adds the eight-button visible-output, STOP-resumption, content-refusal, and boundary matrix through the same public consumer. No maintainer UAT or application install is needed for this library-only plan.

---
*Phase: 01-dmg-public-consumer-qualification*
*Completed: 2026-11-12*
