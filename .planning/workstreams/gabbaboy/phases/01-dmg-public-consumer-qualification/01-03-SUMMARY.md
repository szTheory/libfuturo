---
phase: 01-dmg-public-consumer-qualification
plan: "03"
subsystem: testing
tags: [c, cmake, gabbaboy, input, boundaries]

requires:
  - phase: 01-02
    provides: Optional public DMG adapter and generated-ROM source consumer.
provides:
  - Public eight-button input, held/released state, independent instances, STOP wake, and lockup coverage.
  - Loaded and unloaded replacement refusal checks with continuation preservation.
  - Public request/buffer arithmetic boundaries and private cumulative overflow regression.
  - Supervised wrong-pixel, swapped-channel, sample-count, and progress oracle controls.
affects: [01-04-relocated-installed-consumer, 01-05-canonical-required-results]

actuals:
  tokens: 15172
  tasks: 2
  commits: 1

tech-stack:
  added: []
  patterns: [public-input-observable-fixture, sentinel-preservation-matrix, test-only-overflow-seam, supervised-negative-oracle]

key-files:
  created:
    - cmake/ExpectGabbaBoyOracleFailure.cmake
    - tests/gabbaboy_cumulative_overflow.c
  modified:
    - CMakeLists.txt
    - src/gabbaboy_adapter.c
    - src/synthetic.c
    - src/libfuturo_internal.h
    - tests/installed-consumer/gabbaboy_session.c
    - docs/gabbaboy-profile.md

key-decisions:
  - "Use a compile-time-only seam on the private instrumented test library to reach cumulative overflow; no test hook enters the production library or installed package."
  - "Treat STOP as resumable and illegal-opcode lockup as halted without a wake path; neither incomplete result publishes caller output."
  - "Require an exact ordinary mismatch exit and marker from every deliberately false oracle; crashes and timeouts do not count as proof."

patterns-established:
  - "Drive edge-input behavior through a public fixture with literal on-screen indicators and its measured three-frame display latency."
  - "After each preflight or load refusal, verify sentinels and continue the same session against an independent expected frame."

requirements-completed: [PROFILE-02, PROFILE-03, CONS-01, COMPAT-01]
coverage:
  - id: D1
    description: All eight logical buttons, held/released/re-pressed input, combined and independent sessions, resumable STOP, and non-resumable opcode lockup match public output/status expectations.
    requirement: PROFILE-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_source_input_stop$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: Malformed and unsupported loads preserve loaded continuation and unloaded state; unqualified media and snapshot operations remain unsupported.
    requirement: PROFILE-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_source_refusals$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D3
    description: Work, stride, extent, arithmetic-overflow, scalar-audio-capacity, invalid-input, row-padding, and canary boundaries reject or complete with exact postconditions.
    requirement: PROFILE-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^(gabbaboy_source_boundaries|gabbaboy_cumulative_overflow)$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D4
    description: The source route rejects deliberate shade, channel-order, scalar/frame-count, and cumulative-progress oracle errors with specific ordinary-failure markers.
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_source_oracle_controls$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false

duration: 22min
completed: 2026-11-12
status: complete
---

# Phase 1 Plan 03: Public input, STOP, refusal, and boundary evidence

**The source consumer now proves eight-button behavior, STOP resumption, loaded-state preservation, safe request bounds, and fail-closed oracle controls through LibFuturo's public API.**

## Accomplishments

- Exercised all eight controls with a generated ROM whose independent pixel oracle shows each button; covered held, release, re-press, combined buttons, and separate instances.
- Verified STOP returns no completed frame and leaves caller buffers intact through no-change, zero-work, release-only, and failed-preflight attempts. A new press wakes the CPU and publishes a fresh frame. An illegal-opcode lockup remains halted after input.
- Verified malformed, oversized, unsupported mapper/RAM/CGB, and unknown-configuration loads preserve an active continuation; an unloaded session remains unloaded after refusal and can load a valid ROM afterward.
- Checked unsupported media/snapshot operations, work limits, invalid pointers/struct sizes, video strides/extents and overflow arithmetic, scalar audio capacities 0/1606/1607/1608/1609/1610, input-mask validation, row padding, and output canaries.
- Added a test-only cumulative-counter seam on the private instrumented library; the ordinary production library and installed package have no hook.
- Added a supervisor that requires the ordinary mismatch exit and exact marker for wrong shade, channel order, sample-count units, and progress expectations.

## Verification

- Seven focused LibFuturo source checks passed: base consumer, input/STOP/lockup, refusals, boundaries, wrong-oracle controls, cumulative overflow, and contract traceability (0.68 s combined).
- The exact-source GabbaBoy feasibility probe passed again (0.14 s).
- The default-off production consumer passed in Plan 02 (0.27 s); its latest code remains unchanged by this plan.
- `git diff --check` passed.

This evidence is limited to the pinned source and generated ROMs on local macOS arm64. Relocated installed-package qualification, canonical compatibility checks, hosted CI, other platforms, and app packaging remain unqualified.

## Task commit

- `4251d62` — `test(gabbaboy): cover input stop and request boundaries`

## Issues encountered

The first independent-input harness checked pixels before the fixture's measured three-frame display latency. One output-capacity boundary also initially used the backing array size rather than the profile's required extent. Both assertions were corrected; the product behavior passed all subsequent checks.

## Next plan

Plan 04 packages the selected static dependency, moves the installed package, and repeats the shared consumer plus default-off and substitution controls. No maintainer UAT or application install is assigned.

---
*Phase: 01-dmg-public-consumer-qualification*
*Completed: 2026-11-12*
