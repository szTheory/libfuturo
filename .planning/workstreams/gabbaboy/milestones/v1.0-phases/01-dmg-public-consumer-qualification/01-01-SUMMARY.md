---
phase: 01-dmg-public-consumer-qualification
plan: "01"
subsystem: testing
tags: [c, cmake, gabbaboy, fixture, audio, timing]

requires: []
provides:
  - Exact-source public-API feasibility probe for GabbaBoy v0.3.0 DMG-CPU-B.
  - Generated ROM-only base, input, and STOP fixtures with independent literal oracles and recorded hashes.
  - Source-backed cumulative frame/debt completion rule and a bounded GO for the LibFuturo adapter.
affects: [01-02-public-adapter, source-consumer, installed-consumer, timing, audio]

actuals:
  tokens: 13416
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [exact-source-clean-tree gate, public-core feasibility consumer, generated fixture separated from independent output oracle]

key-files:
  created:
    - cmake/GabbaBoyProbe.cmake
    - tests/gabbaboy-probe/CMakeLists.txt
    - tests/gabbaboy_probe.c
    - tests/installed-consumer/gabbaboy_fixture.h
    - tests/installed-consumer/gabbaboy_oracle.h
    - tests/fixtures/gabbaboy/README.md
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-FEASIBILITY.md
  modified:
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-CONTEXT.md
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-DISCUSSION-LOG.md
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-01-PLAN.md
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-02-PLAN.md
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-06-PLAN.md
    - .planning/workstreams/gabbaboy/MILESTONE-CONTEXT.md

key-decisions:
  - "D-12: carry a bounded native instruction-tail residual privately; only a fresh frame exactly one 140448-half-dot interval later can complete a public work unit."
  - "Keep half-dot values private and core_ticks_valid false; never round up native consumed time."

patterns-established:
  - "Build the exact pinned source in the build tree, verify public origin/revision/clean state, and link only its core target."
  - "Generate ROM bytes from project-owned code and check them against separate shade/audio/progress literals."

requirements-completed: [PROFILE-01, PROFILE-02, PROFILE-03, CONS-01, DOC-01]
coverage:
  - id: D1
    description: Exact-source GabbaBoy probe verifies generated frame, audio, logical input, STOP wake, output limits, and instruction-tail carry.
    requirement: PROFILE-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-probe -R '^gabbaboy_feasibility$' --output-on-failure --no-tests=error"
        status: pass
      - kind: other
        ref: "gabbaboy_probe --audio-phase-cycle; gabbaboy_probe --input-budget-debt-cycle (2,048 intervals each, 30-second alarm)"
        status: pass
    human_judgment: false
  - id: D2
    description: Three generated ROM identities and independent expected-output derivations are recorded separately from the emulator implementation.
    requirement: CONS-01
    verification:
      - kind: other
        ref: "tests/fixtures/gabbaboy/README.md and SHA-256 output reproduced from gabbaboy_fixture.h"
        status: pass
    human_judgment: false

duration: not measured
completed: 2026-11-12
status: complete
---

# Phase 1 Plan 01: Exact-source feasibility summary

**The pinned DMG core produces the generated frame/audio/input results with exact steady frame cadence and a bounded instruction-tail carry, so public adapter work can proceed.**

## Performance

- **Duration:** Not measured; this work resumed after a stalled handoff.
- **Completed:** 2026-11-12
- **Tasks:** 2
- **Files created or updated:** 13 implementation, evidence, and planning files.

## Accomplishments

- Added a clean-source exact-pin gate and a small C17 public GabbaBoy API probe.
- Added authored base, eight-button, and resumable STOP ROM fixtures with separate expected pixels/audio/progress and SHA-256 provenance.
- Verified normal BUDGET, OUTPUT_FULL, STOPPED, frame-not-ready, exact capacity, insufficient capacity, incorrect-oracle controls, all eight logical buttons, and explicit wake ordering.
- Ran 2,048 audio-phase intervals and 2,048 carried-debt intervals under the existing 30-second bounds. The focused CTest passed in 0.60 seconds after adding a direct `<48` debt assertion.
- Recorded GO for Plan 02. This evidence is limited to the exact GabbaBoy v0.3.0 DMG-CPU-B source route and local macOS arm64.

## Task Commits

1. **Task 1: Add the pinned-source probe and generated fixtures** — `acce547` (`test(01-01): add exact-source GabbaBoy feasibility probe`)
2. **Task 2: Record independent expectations and measured limits** — `771a9bb` (`docs(01-01): record GabbaBoy feasibility evidence`)

**Plan metadata:** pending summary/plan and workstream state closeout.

## Decisions and deviation

The initial plan incorrectly required each native call to consume its whole requested frame budget. The pinned source preflights whole instructions and can leave a tail. D-12 corrects the rule: carry `request - consumed` into the next request, require debt below 48 half-dots, reject overshoot, and publish only after a fresh frame completion exactly 140,448 half-dots after the prior frame. STOPPED and OUTPUT_FULL retain separate meanings. No core time is rounded up or exposed publicly.

## Verification results

- Focused `gabbaboy_feasibility`: passed, 0.60 seconds.
- `--audio-phase-cycle`: 2,048 intervals, 1,645,875 stereo frames; 717 counts of 803 and 1,331 counts of 804.
- `--input-budget-debt-cycle`: max debt 16, final debt 16, consumed 287,637,488, audio 1,645,874 frames, 2,048 fresh frames with exact 140,448 completion deltas; consumed plus debt equals the 287,637,504 target.
- Exact pinned source commit and clean acquired source tree confirmed. No hosted CI, Docker, installed LibFuturo consumer, or player qualification was part of this plan.

## Next plan

Plan 02 is unblocked. Implement the optional/default-off LibFuturo adapter and source public consumer using D-12's measured cumulative completion rule. No maintainer action is needed.

---
*Phase: 01-dmg-public-consumer-qualification*
*Completed: 2026-11-12*
