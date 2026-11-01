---
phase: 03-game-progress-across-process-restart
plan: 01
subsystem: persistence
tags: [c, nesturbator, save-media, process-restart, sha256]

requires:
  - phase: 02-real-core-adapter
    provides: Selected pinned Nesturbator core through the public host consumer.
provides:
  - Caller-owned copies and guarded imports of Nesturbator battery media.
  - A writer-exit and two-fresh-process restore proof using one committed envelope.
  - An owned generated MMC1 fixture, separate literal save oracle, and provenance record.
affects: [03-02, 03-03, save-media]

actuals:
  tokens: 13383.5
  tasks: 2
  commits: 2

commits: 2
plan_head_before: 39993da42e69bf1f8e1f64ece184559cd1806897
plan_head_after: 37a9ca798351b30a399a50aa29e65e4084ef862e

tech-stack:
  added: []
  patterns:
    - Serialized media copy/import calls with instance-local access to the current span.
    - Same-directory staging and rename as the ordinary save commit point.
    - Fresh-process restoration checked against independent literal state.

key-files:
  created:
    - tests/nesturbator_save_fixture.h
    - tests/nesturbator_save_oracle.h
    - docs/nesturbator-save-fixture.md
  modified:
    - include/libfuturo/libfuturo.h
    - src/libfuturo_internal.h
    - src/synthetic.c
    - src/nesturbator_adapter.c
    - tests/nesturbator_session.c

key-decisions:
  - "Keep media copy and import serialized per instance; do not claim cross-thread coherence."
  - "Bind save content identity to the generated cartridge SHA-256 and keep configuration and media identity separate."
  - "Limit media import to successful load before the first positive guest advancement."

patterns-established:
  - "Persistent media leaves the adapter only as caller-owned bytes with exact extent, identity, and paired generation."
  - "A host acknowledges only the captured payload and generation after the same-directory rename succeeds."
  - "Generated fixture construction and expected guest state live in separate source headers."

requirements-completed: [SAVE-01, SAVE-02, SAVE-03, REAL-02]

coverage:
  - id: D1
    description: "The public real-core consumer copies stable Nesturbator battery media with its exact extent, identity, and guest generation."
    requirement: SAVE-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session writer/restorer route"
        status: pass
    human_judgment: false
  - id: D2
    description: "The real adapter accepts compatible media before positive guest advancement and rejects invalid or late imports without changing live bytes."
    requirement: SAVE-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session import boundary assertions"
        status: pass
    human_judgment: false
  - id: D3
    description: "Two distinct fresh restorer processes import the same committed envelope and independently observe the literal continued guest state."
    requirement: SAVE-03
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session writer exits before two restorers"
        status: pass
    human_judgment: false
  - id: D4
    description: "The real-core proof uses a source-generated owned MMC1 battery cartridge whose literal digest and provenance are recorded."
    requirement: REAL-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — generated fixture digest and independent save oracle"
        status: pass
      - kind: other
        ref: "shasum -a 256 on temporary output of build/check/nesturbator_session --emit-save-fixture"
        status: pass
    human_judgment: false

duration: 13min
completed: 2026-11-01
status: complete
---

# Phase 3 Plan 1: Real Game Save Capture and Restart Restore Summary

**Nesturbator battery media now round-trips through a committed envelope and two fresh consumer processes against a literal save oracle.**

## Performance

- **Duration:** 13 min
- **Started:** 2026-11-01T12:20:48Z
- **Completed:** 2026-11-01T12:34:02Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added caller-owned media copies and pre-advance imports through the public API and real Nesturbator adapter, with exact span and generation checks.
- Verified a guest-written save is staged, renamed, and acknowledged before the writer process exits; two separate restorers import the same envelope and independently continue the guest state.
- Separated the source-generated MMC1 battery fixture from its independent literal oracle and documented its input bytes, SHA-256, generation route, authorship, and license.

## Task Commits

1. **Task 1: Trace real game-written media from capture through a fresh-process restore** - `ae6c723` (`feat`)
2. **Task 2: Separate fixture construction from its literal oracle and record provenance** - `37a9ca7` (`test`)

**Plan metadata:** final planning-state commit recorded in the completion response.

## Files Created/Modified

- `include/libfuturo/libfuturo.h` - Public media copy/import API and ownership/timing contract.
- `src/libfuturo_internal.h` - Adapter operation declarations.
- `src/synthetic.c` - Public owner-kind dispatch; unsupported synthetic behavior remains assigned to Plan 03-02.
- `src/nesturbator_adapter.c` - Exact caller-owned battery-span capture and guarded import.
- `tests/nesturbator_session.c` - Save envelope commit, process restart, and fixture digest route.
- `tests/nesturbator_save_fixture.h` - Owned generated iNES 1 MMC1 battery image and SHA-256 implementation.
- `tests/nesturbator_save_oracle.h` - Independent literal media bytes and expected fixture digest.
- `docs/nesturbator-save-fixture.md` - Fixture construction, reproduction, rights, and provenance.

## Decisions Made

- Serialized per-instance operations are the supported consistency boundary; no concurrency or cross-thread guarantee is made.
- Content identity is the generated fixture's SHA-256, while effective configuration and media identity remain distinct envelope fields.
- Imports are permitted only after successful content load and before the first positive guest advancement.

## Deviations from Plan

None - plan executed within its corrected scope.

## Issues Encountered

- The first MMC1 fixture attempt used one 16 KiB PRG bank, which the pinned core rejects because its MMC1 implementation requires a 32 KiB extent. The generated owned image was corrected to two banks and its resulting digest was independently checked with `shasum -a 256`.
- Existing `docs/nesturbator-profile.md` and `docs/nesturbator-seams.md` still describe media copy as unsupported. They are outside the corrected plan's file scope, so this summary records the remaining documentation mismatch for the owning phase workflow.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

Plan 03-02 can add synthetic successful-load/import timing coverage through the shared public dispatcher. Plan 03-03 remains responsible for prior-commit recovery after controlled host write failure. Existing profile and seam documentation should be reconciled when those files are in an approved phase scope.

---
*Phase: 03-game-progress-across-process-restart*
*Completed: 2026-11-01*

## Self-Check: PASSED

- The summary file exists at the expected phase path.
- Both task commits (`ae6c723`, `37a9ca7`) are ancestors of the current HEAD.
- No stub or placeholder patterns were found in the plan's changed source and documentation files.

