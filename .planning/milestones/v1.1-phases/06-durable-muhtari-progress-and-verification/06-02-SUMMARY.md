---
phase: 06-durable-muhtari-progress-and-verification
plan: 02
subsystem: testing, documentation
tags: [muhtari, battery-media, save-envelope, installed-consumer, recovery]

# Dependency graph
requires:
  - phase: 06-durable-muhtari-progress-and-verification
    provides:
      - Configuration-aware Muhtari media import and the initial relocated save consumer
provides:
  - Rejection of incompatible Muhtari save identities and extents before import, with full live-span preservation checks
  - Four-process installed save journey proving the previous commit survives a controlled partial pre-rename failure
  - Muhtari save contract, fixture provenance, independent oracle, and evidence-boundary documentation
affects: [06-03, 06-04, muhtari-save-verification]

# Actuals (#2632)
actuals:
  tokens: 9003
  tasks: 3
  commits: 3
commits: 3
plan_head_before: bef425b93d0054bd22934ae468ee63db1c43ab98
plan_head_after: f6b960e2ed7511329218f43b2dccc059b3ef8dc5

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Validate save envelope framing and every selected identity before calling the media import API
    - Acknowledge host persistence only after same-directory rename and exact final-file readback
    - Keep pinned fixture provenance separate from literal byte and progress expectations

key-files:
  created:
    - docs/muhtari-save-fixture.md
    - cmake/ValidateMuhtariDocs.cmake
  modified:
    - tests/installed-consumer/muhtari_save.c
    - tests/installed-consumer/relocate-consumer.sh
    - docs/contract.md
    - docs/muhtari-profile.md

key-decisions:
  - "Reject malformed, wrong-identity, and wrong-extent envelopes before import; verify all 34,816 active media bytes remain unchanged before a valid continuation."
  - "Limit failure recovery evidence to one injected partial same-directory staging write before rename, with previous-file and acknowledgment preservation and a distinct fresh recovery process."
  - "Keep the diagnostic source pin and manifest digest separate from the independent full-span byte and 1/1-to-2/2 progress oracle."

requirements-completed: [SAVE-05, SAVE-06]
coverage:
  - id: D1
    description: Incompatible content, configuration, media, extent, header, and file-length variants are rejected before media import; the complete live span stays unchanged and a valid import continues.
    requirement: SAVE-05
    verification:
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart"
        status: pass
    human_judgment: false
  - id: D2
    description: A partial pre-rename staging failure preserves the prior committed file and acknowledgment, removes the temporary file, and a distinct fresh process restores 1/1 and continues to 2/2.
    requirement: SAVE-06
    verification:
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart"
        status: pass
    human_judgment: false
  - id: D3
    description: Public contract, profile, and fixture documentation state selector behavior, topology, ownership, provenance, commit boundary, and the local evidence limits; the semantic validator enforces those claims.
    requirement: SAVE-05
    verification:
      - kind: integration
        ref: "cmake -DROOT=. -P cmake/ValidateMuhtariDocs.cmake"
        status: pass
    human_judgment: false

# Metrics
duration: 9min
completed: 2026-11-02
status: complete
---

# Phase 06 Plan 02: Muhtari Save Rejection and Failure Recovery Summary

**The installed Muhtari consumer now rejects incompatible saves without live-media changes and recovers the prior 1/1 commit after a controlled pre-rename failure.**

## Performance

- **Duration:** 9 minutes
- **Started:** 2026-11-02T22:24:51Z
- **Completed:** 2026-11-02T22:33:47Z
- **Tasks:** 3
- **Files modified:** 6

## Accomplishments

- Added ten malformed, mismatched-identity, wrong-extent, truncated, and trailing-data cases. Each asserts no import call and byte-for-byte preservation of the complete 34,816-byte active span before a valid import.
- Expanded the relocated journey to four separate installed-consumer processes: writer, committed restorer, partial failed update, and fresh recovery. The failure keeps the prior envelope and acknowledgment unchanged, removes its staging file, and recovers 1/1 before reaching 2/2.
- Documented both configuration contracts, caller-owned media behavior, the pinned MIT fixture provenance, independent expected bytes, the rename/readback boundary, and the precise local evidence limits. Added a semantic documentation validator.

## Task Commits

Each task was committed atomically:

1. **Task 1: Reject incompatible Muhtari envelopes before media mutation** - `95e1325` (`test`)
2. **Task 2: Preserve the previous committed save after partial staging failure** - `46c2b56` (`test`)
3. **Task 3: Document the Muhtari contract, fixture, and commit evidence boundary** - `f6b960e` (`docs`)

## Files Created/Modified

- `tests/installed-consumer/muhtari_save.c` - Pre-import validation, unchanged-live-span checks, exact post-rename acknowledgment, injected partial staging failure, and fresh recovery modes.
- `tests/installed-consumer/relocate-consumer.sh` - Four-process save journey and required evidence markers bound to the moved executable and installed archives.
- `docs/contract.md`, `docs/muhtari-profile.md` - Configuration-specific media, ownership, and import contract.
- `docs/muhtari-save-fixture.md` - Fixture provenance, independent full-span oracle, commit evidence, and qualification limits.
- `cmake/ValidateMuhtariDocs.cmake` - Semantic checks for selectors, topology, ownership, provenance, commit boundary, and evidence limits.

## Decisions Made

- Envelope validation checks framing, content/configuration/media identity, exact extent, and file bounds before import; the accepted import happens after load and before positive guest work.
- The only injected failure claim is a partial staging write before rename. The previous save and acknowledgment remain unchanged, and recovery is proven in a distinct process.
- Media generation is treated as a core change token; success acknowledgment follows the ordinary rename and exact envelope/payload/generation readback.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Added a forward declaration for the media-copy test helper**
- **Found during:** Task 1 verification
- **Issue:** The first relocated C build found that the rejection helper called `copy_media` before its definition.
- **Fix:** Declared the helper before use; no runtime behavior or scope changed.
- **Files modified:** `tests/installed-consumer/muhtari_save.c`
- **Verification:** The relocated save journey passed after the fix.
- **Committed in:** `95e1325`

**Total deviations:** 1 auto-fixed blocking issue (Rule 3)
**Impact on plan:** The compile blocker was resolved within the planned consumer file; the three planned tasks and scope were preserved.

## Issues Encountered

The initial Task 1 build failed on helper declaration order. The fix was applied and the same relocated verification then passed.

The SDK progress-bar updater declined while Phase 6 still has plans remaining. The visible progress was recalculated from the authoritative 5-of-7 completed-plan count, and the Phase 6 roadmap row was updated through the SDK.

## Verification

- `sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart` passed after the final consumer change on local macOS arm64. Its report recorded all four process stages, ten envelope rejections, the preserved prior commit and acknowledgment, fresh recovery, and the moved executable plus installed archive hashes.
- `cmake -DROOT=. -P cmake/ValidateMuhtariDocs.cmake` passed after the final documentation change.
- `git diff --check` passed. No user-run verification is needed for this plan.

## User Setup Required

None.

## Next Phase Readiness

SAVE-05 and SAVE-06 are complete for the selected local macOS arm64 profile. The proof does not establish power-loss or OS-crash durability, post-rename recovery, damaged-storage repair, multi-writer behavior, general retry guarantees, cross-core portability, or other platform qualification. Plan 06-03 can continue the canonical verification and fail-closed evidence work.

## Self-Check: PASSED

The summary exists and task commits `95e1325`, `46c2b56`, and `f6b960e` are ancestors of `HEAD`.

---
*Phase: 06-durable-muhtari-progress-and-verification*
*Completed: 2026-11-02*
