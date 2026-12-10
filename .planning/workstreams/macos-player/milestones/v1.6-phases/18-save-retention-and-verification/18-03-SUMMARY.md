---
phase: 18-save-retention-and-verification
plan: 03
subsystem: macos-host-diagnostics
tags: [appkit, diagnostics, delete-all, retention, accessibility, verification, python-verifier]

requires:
  - phase: 18-save-retention-and-verification
    provides: Plan 18-01 save surface and verify-save; Plan 18-02 store enumeration and prune
provides:
  - Foundation-only deleteAllBundlesUnderRootURL with per-bundle physical removal, byte totals, and partial-failure reporting
  - Two-step armed Delete All Local Diagnostics menu action with the exact copy and disarming lifecycle
  - delete-all, delete-all-partial, and save-failure-record installed-player journeys
  - Saved failure-pair acceptance and malformed-failure rejection in verify-save
  - Local diagnostics save, retention, and two-step delete documentation with section-scoped pins
affects: [phase-19-product-boundary]

actuals:
  tokens: 16520
  tasks: 3
  commits: 3
plan_head_before: aecd5cc5093195c0f252d7366851c84ae6a4d802
plan_head_after: c7cf3718afea75fac1c85628a65a36a0d4a418ce

tech-stack:
  added: []
  patterns:
    - "Delete-all walks enumerated real bundles, sums regular-file st_size, and rmdir's the root only when empty"
    - "Armed menu state lives in-process, survives menu reopen, and disarms on every diagnostics action"
    - "Test-only failure-name set proves partial reporting without touching the other bundles"

key-files:
  created: []
  modified:
    - src/macos-host/LFHostDiagnosticsStore.h
    - src/macos-host/LFHostDiagnosticsStore.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFHostDiagnosticsTests.m
    - tests/installed-macos-host/diagnostics_evidence.py
    - tests/installed-macos-host/test_diagnostics_evidence.py
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh

key-decisions:
  - "Delete each bundle by rename-to-hidden-quarantine and FTS_PHYSICAL walk; count removed/failed/bytes/incomplete separately and continue past a failure"
  - "Remove the root with rmdir only when it holds no non-dot entries; never recurse into it"
  - "Disarm the delete action at the top of Start/Stop, Inspect, Copy, Save, and capture start; save-panel cancel/completion has no extra effect"
  - "Accept a saved failure pair in verify-save by validating its failure-shaped events, which the standalone validator previously rejected"
  - "Measure and assert the executed journey count (27) so a short or duplicated run cannot print result=pass"

patterns-established:
  - "Delete announcements use medium priority and carry only counts and bytes, never a path or content filename"
  - "The delete-all-partial race test stashes bundles outside the root and restores them so the shell still observes the failed bundle"
  - "Section-scoped docs pins prevent the new save/retention/delete facts from passing on earlier prose"

requirements-completed: [RET-02, VER-01]

coverage:
  - id: D1
    description: "Two-step delete-all removes every seeded bundle and the root, reports the exact count/bytes/incomplete copy, clears cached sources, emits a zero delete-window reveal delta, and proves the next capture recreates the root"
    requirement: RET-02
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics#delete-all"
        status: pass
    human_judgment: false
  - id: D2
    description: "Partial failure keeps the failed bundle, excludes its bytes, continues the rest, drops the arm on Copy/Save/Inspect, and produces the active-capture, race, and empty-root copies exactly"
    requirement: RET-02
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics#delete-all-partial"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_store_delete_all"
        status: pass
    human_judgment: false
  - id: D3
    description: "The canonical route proves all 27 journeys, verify-save accepts a saved failure pair and rejects malformed/over-limit/foreign/privacy variants, and the docs pins hold"
    requirement: VER-01
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics"
        status: pass
      - kind: unit
        ref: "ctest -R diagnostics_evidence_contract#SavedPairContractTests"
        status: pass
      - kind: docs
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
      - kind: build
        ref: "LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-10
status: complete
---

# Phase 18 Plan 03: Delete-All and Canonical Route Summary

**Delete All Local Diagnostics now requires a second confirmation, deletes every bundle and the root with exact count/bytes/incomplete reporting, and the canonical installed-player route proves all 27 journeys including a saved failure pair.**

## Performance

- **Duration:** not measured (per-task durations were not captured this run)
- **Completed:** 2026-12-10
- **Tasks:** 3
- **Files modified:** 10

## Accomplishments

- `deleteAllBundlesUnderRootURL:` enumerates the same private real bundles as prune, pre-walks each with `FTS_PHYSICAL` to sum regular-file bytes, removes each whole bundle through a hidden quarantine, continues after a per-bundle failure, and `rmdir`s the root only when it holds no non-dot entries. It returns `removed`, `failed`, `bytes`, and `incomplete_removed`.
- `Game > Delete All Local Diagnostics…` is a two-step action: the first invocation only arms, retitles to `(Confirm)`, and announces the prompt; the second deletes, disarms, clears the support-report/failure/last-bundle/incomplete/offer-queue/inspected references, and posts the exact result copy (singular/plural bundle rule, incomplete suffix, partial-retry suffix). The arm survives a menu reopen and drops on Start/Stop, Inspect, Copy, Save, and capture start; save-panel cancel/completion has no extra effect.
- The `delete-all` journey seeds two complete bundles and one incomplete bundle, asserts arm-before-delete, the exact result announcement with the shell-computed byte total, a zero delete-window `reveal-delta`, the root gone, and exactly one recreated bundle that passes `verify_bundle`.
- The `delete-all-partial` journey forces one seeded bundle to fail, asserts the exact partial announcement and bytes excluding the failed bundle, proves the arm drops on Copy/Save/Inspect, exercises the active-capture, root-emptied race, and empty-root copies, and leaves the failed bundle and root in place.
- `verify-save` now accepts a saved `kind=failure` pair by validating its bounded failure-event shape; the saved-pair matrix gains a failure accept case plus malformed and missing-failure rejects, alongside the existing foreign/over-limit/privacy rejects.
- `run-native-diagnostics.sh` asserts it executed 27 journeys, and the docs now state the save pair, 10-bundle retention with inspected-bundle protection and silent pruning, and the two-step delete contract with section-scoped pins.

## Task Commits

1. **Task 1: Two-step delete-all removes every bundle and the root end-to-end** — `b040894` (feat)
2. **Task 2: Partial-failure reporting, arm-state lifecycle, and delete-all unit coverage** — `729d833` (test)
3. **Task 3: Canonical route closure, verifier reject matrix, and in-phase docs pins** — `c7cf371` (docs)

## Files Created/Modified

- `src/macos-host/LFHostDiagnosticsStore.h` / `.m` — `deleteAllBundlesUnderRootURL:`, delete-failure set, byte measurement
- `src/macos-host/LFHostApplication.m` — delete menu item and action, arm lifecycle, result copy, three test modes, reveal-recorder count, delete-all result line
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` — delete-all unit matrix (full removal, partial bytes, symlink, non-bundle file/dir, hidden quarantine)
- `tests/installed-macos-host/diagnostics_evidence.py` — failure-kind saved-pair event validation
- `tests/installed-macos-host/test_diagnostics_evidence.py` — failure accept and malformed-failure reject cases
- `tests/installed-macos-host/run-native-diagnostics.sh` — delete-all, delete-all-partial, save-failure-record journeys and the 27-journey count assertion
- `tests/installed-macos-host/CMakeLists.txt` — 27-journey note and measured wall time
- `docs/native-macos-host.md` — Local diagnostics save/retention/delete paragraphs
- `scripts/check-macos-player.sh` — section-scoped docs pins for the new facts

## Decisions Made

- Delete each bundle whole via a hidden-quarantine rename and an `FTS_PHYSICAL` walk; count a failed bundle once, exclude its bytes, and continue.
- Keep the arm in-process and re-derive the title in `validateMenuItem:` so a stale armed title cannot survive a menu update.
- Validate a saved failure pair by its failure-shaped events rather than the capture-event shape, which the standalone validator previously required.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] verify-save rejected a real saved failure pair**
- **Found during:** Task 3
- **Issue:** `_validate_standalone_report` always validated events with the capture `EVENT_KEYS` shape, but a failure report carries only `event_seq`, `event_type`, and `monotonic_ns`, so a genuine failure pair could never be accepted.
- **Fix:** Branch on `kind == "failure"` and validate with `_validate_failure_event_records`; timing recomputation already tolerates the missing optional fields.
- **Files modified:** `tests/installed-macos-host/diagnostics_evidence.py`
- **Commit:** `c7cf371`

### Process deviations

**2. [Process] App changes for all three tasks landed in the Task 1 commit**
- **Found during:** Commit preparation
- **Issue:** Tasks 1-3 all edit `src/macos-host/LFHostApplication.m`, and per-hunk staging is unavailable in this executor.
- **Fix:** Committed the delete action, all three test modes, and the result-line plumbing together (`b040894`); later commits carry the journeys, unit matrix, verifier, and docs.
- **Impact:** No behavior gap; only the commit boundary shifted.

**3. [Process] delete-all-partial stashes bundles for the race copy**
- **Found during:** Task 2
- **Issue:** The plan's sequence removes every remaining bundle for the root-emptied race yet the shell journey also asserts the failed bundle remains afterward, which cannot both hold if the bundles are destroyed.
- **Fix:** The mode moves the remaining bundles to a temporary stash, confirms the race copy against the empty root, asserts the empty-root copy, then restores the stash. The journey still observes the failed bundle and root, and the race really runs against an empty root.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Commit:** `b040894`

**4. [Rule 3 - Blocking] Save-failure-record dismisses the failure sheet first**
- **Found during:** Task 3
- **Issue:** The missing-content failure path leaves an error sheet up; AppKit will not attach the save panel as a second sheet.
- **Fix:** The mode dismisses the failure alert, waits for `_errorAlert` to clear, then invokes Save and asserts the exact success announcement and that the source is the failure bundle.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Commit:** `b040894`

**5. [Process] Task 2 TDD tests are regression locks, not RED-first**
- **Found during:** Task 2
- **Issue:** The tracer Task 1 delivered the delete action and the partial-failure branch alongside the store operation, so Task 2's unit matrix ran green on first execution.
- **Fix:** Wrote and ran the full matrix as regression locks and recorded the limitation here rather than fabricating RED evidence.

## Issues Encountered

- The unchanged `copy-report` journey failed once at phase 1 (a zero-event assertion) on an early combined run and passed on the next two runs, including the canonical build. It is the previously recorded intermittent native-journey flake, in code untouched by this plan.
- The canonical `--build` run passed 44/44 tests; `native_diagnostics` ran 27/27 journeys in 33.1 s.

## User Setup Required

None.

## Next Phase Readiness

- RET-02 is delivered and VER-01 is closed: the canonical route proves report generation, failure capture, clipboard, save (including a saved failure record), pruning, and delete-all, and the verifier accepts the new shapes while rejecting malformed, over-limit, foreign, and privacy-leaking variants.
- No new dependency, upload, network, or screen-capture surface was added. Phase 19 remains for the shipped-binary boundary and full documentation closure.

## Known Stubs

None.

## Threat Flags

None — no new network, auth, or trust-boundary surface beyond the confirmed destructive local action already covered by the plan's threat register.

---

*Phase: 18-save-retention-and-verification*
*Completed: 2026-12-10*

## Self-Check: PASSED

- Modified files exist: `src/macos-host/LFHostDiagnosticsStore.h`, `src/macos-host/LFHostApplication.m`, `docs/native-macos-host.md`
- Commits exist on HEAD: `b040894`, `729d833`, `c7cf371`
