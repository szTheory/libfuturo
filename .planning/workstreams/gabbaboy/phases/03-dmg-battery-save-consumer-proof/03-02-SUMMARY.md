---
phase: 03-dmg-battery-save-consumer-proof
plan: "02"
subsystem: testing
tags: [gabbaboy, battery-save, consumer, restart, envelope]
requires:
  - phase: 03-dmg-battery-save-consumer-proof
    provides: DMG MBC1 battery media copy/import and literal progress oracle
provides:
  - Test-only host save envelope with exact identity and payload-integrity validation
  - Distinct-process save, restore, refusal, and controlled failed-replacement source tests
affects: [03-03, 03-04, gabbaboy-save]
actuals:
  tokens: 13847
  tasks: 2
  commits: 4
plan_head_before: c8afbd1ae083f4a2459cdae4e7e19894dc2e587c
plan_head_after: c3b3cfc1dbea40c95a3c46d10c048afa7ad4075e
tech-stack:
  added: []
  patterns:
    - Fixed-field host envelopes are completely validated before public media import.
    - Same-directory staging is reopened and compared before host acknowledgment is published.
key-files:
  created:
    - cmake/ExpectGabbaBoySaveRestart.cmake
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/evidence/tdd/03-02-task1-red.json
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/evidence/tdd/03-02-task1-red.xml
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/evidence/tdd/03-02-task2-red.json
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/evidence/tdd/03-02-task2-red.xml
  modified:
    - CMakeLists.txt
    - tests/installed-consumer/gabbaboy_session.c
key-decisions:
  - "Keep the versioned envelope inside the test host; LibFuturo continues to expose only caller-owned media copy/import."
  - "Track host acknowledgment revision separately from guest generation and claim only orderly restart plus an injected pre-rename failure."
requirements-completed: [SAVE-01, SAVE-02, SAVE-03, MEDIA-02]
coverage:
  - id: D1
    description: "A distinct consumer process validates and imports the exact checkpoint before guest advance, then continues progress from 1 to 2."
    requirement: SAVE-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^gabbaboy_source_save_restart$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: "Malformed, truncated, trailing, wrong-identity, wrong-digest and wrong-extent envelopes are rejected before any native import."
    requirement: SAVE-02
    verification:
      - kind: integration
        ref: "gabbaboy_source_save_envelope_refusals mutation matrix"
        status: pass
    human_judgment: false
  - id: D3
    description: "Two partial pre-rename staging failures preserve the exact selected envelope and acknowledgment, and a fresh process restores the prior checkpoint."
    requirement: SAVE-03
    verification:
      - kind: integration
        ref: "gabbaboy_source_save_envelope_refusals failed-writer and fresh-restorer route"
        status: pass
    human_judgment: false
  - id: D4
    description: "Rejected host records preserve the selected save, live media and usable continuation."
    requirement: MEDIA-02
    verification:
      - kind: integration
        ref: "gabbaboy_source_save_envelope_refusals native-refusal and matched-control continuation"
        status: pass
    human_judgment: false
duration: 36min
completed: 2026-11-13
status: complete
---

# Phase 03 Plan 02: DMG Battery Save Consumer Proof Summary

**A host can validate, commit, restore, and reject a test-owned battery save across separate consumer processes while preserving the prior selected save after a controlled pre-rename failure.**

## Performance

- **Duration:** About 36 minutes, estimated from the first focused report.
- **Started:** 2026-11-13T14:20:00-05:00 (estimated).
- **Completed:** 2026-11-13T14:56:00-05:00.
- **Tasks:** 2.
- **Files modified or created:** 7.

## Accomplishments

- Added an internal test-host envelope that stores the exact generated content digest, selected DMG profile/configuration, battery media identity, 8,192-byte extent, payload digest, and guest generation. The reader rejects incomplete, oversized, trailing, malformed, mismatched, or integrity-corrupt records before calling `lf_import_media`.
- Added an atomic same-directory stage flow. It checks complete writes and close, renames only a fully staged record, reopens and compares the full envelope and payload, then publishes the separate host acknowledgment. Repeating the same commit preserves selected bytes and acknowledgment.
- Added separate writer/restorer processes proving full-span progress 1 survives orderly exit and is imported before advance, then continues to 2. The fixture digest is independently checked by CMake.
- Added malformed-envelope and native-import refusal controls with zero host import calls for rejected records, exact selected-file and acknowledgment checks, unchanged live media, and a matched continuation control.
- Added a failed writer that stages a real non-empty prefix and fails before rename twice. Both attempts leave the prior selected envelope and acknowledgment exact; a newly launched restorer recovers progress 1 and continues to 2.

## Verification

- `cmake -S . -B build/check` passed.
- `cmake --build build/check --target gabbaboy_source_consumer --parallel 2` passed without compiler warnings.
- `ctest --test-dir build/check -R '^gabbaboy_source_save_restart$' --output-on-failure --no-tests=error` passed. The most recent run completed in 0.05 seconds.
- `ctest --test-dir build/check -R '^gabbaboy_source_save_envelope_refusals$' --output-on-failure --no-tests=error` passed. The most recent run completed in 0.07 seconds.
- The combined focused command for both CTests passed 2/2 in 0.12 seconds. Both RED reports were separately classified `RED_EVIDENCE_OK` and are preserved in `evidence/tdd/`.
- No full canonical route, installed/relocated route, CI, hosted, other-platform, hardware, or sibling-repository operation was run; those remain outside Plan 03-02.

## Task Commits

1. **Task 1 RED:** `c526eb5` — `test(03-02): add save restart red coverage`
2. **Task 1 implementation:** `ce2c6e0` — `feat(03-02): commit and restore battery checkpoint`
3. **Task 2 RED:** `14980ec` — `test(03-02): add envelope refusal red coverage`
4. **Task 2 implementation:** `c3b3cfc` — `feat(03-02): reject malformed saves and preserve prior commit`

The measured plan chain is `c8afbd1 → c526eb5 → ce2c6e0 → 14980ec → c3b3cfc`; all four commits have the expected direct parent. The baseline is the first RED commit's verified parent; the generated ledger contained a malformed hash, so the commit count was measured from that parent instead.

## Decisions Made

- The envelope is test-host data only. It does not define a LibFuturo save format or add production file I/O.
- Host revision/acknowledgment remains distinct from guest generation. The proof covers orderly process restart and an injected failure before rename; it makes no crash, `fsync`, or power-loss durability claim.
- No save locking or concurrent-writer guarantee was added. The six SAVE idempotency/concurrency detector rows remain unresolved as specified by the plan.

## Deviations from Plan

**1. Task 2 RED was narrower than the full implementation behavior.**

- **Found during:** Task 2 RED setup.
- **Issue:** The Task 2 host helper bodies were drafted alongside shared envelope helpers before the second RED run. The preserved RED report therefore proves that the refusal mode was not yet exposed through the consumer entry point; it does not show the full refusal/failure algorithms failing before implementation.
- **Handling:** Kept the refusal mode undispatched for the focused RED run, confirmed the named CTest failed on its planned acceptance marker, then connected the mode and ran both focused CTests successfully. The exact report and semantic assessment are preserved in `evidence/tdd/03-02-task2-red.*`.
- **Impact:** No product scope or verification result changed. The TDD ordering for Task 2 was partially bypassed and is recorded here rather than presented as a full algorithm-level RED.

**Total deviations:** 1 workflow deviation. **Impact:** The final source checks cover all planned behaviors; Task 2's RED evidence is specifically for its public consumer route, not a claim that all helper code was absent.

## Issues Encountered

- A generic task-identifier lookup returned Browser Host commits because they shared the numeric `03-02` label. Those commits were verified as unrelated by their changed paths; GabbaBoy's recorded baseline remained `c8afbd1`.
- The raw CTest JUnit report contains whitespace emitted by CMake's failure output. It was preserved unchanged for the classifier rather than normalized; the XML whitespace is not source code.
- Existing CGB and other dirty shared-worktree changes were left unstaged and unmodified by these commits. No cleanup, reset, stash, permission change, or worktree operation was used.

## User Setup Required

None.

## Next Phase Readiness

Plan 03-02 is complete. It establishes the source-consumer save envelope and orderly restart/refusal/recovery route. Plans 03-03 and 03-04 remain pending; no installed or relocated consumer qualification was started here.

The workstream requirements checkboxes remain pending because the GSD shared-requirement gate reports these IDs are also declared by unfinished sibling plans. Plan-level coverage and verification are recorded above; the shared rows should be marked when all owning plans are complete.

## Self-Check: PASSED

- The summary and both task RED evidence pairs exist.
- All four task commits are ancestors of `c3b3cfc`.
- The measured plan chain contains four commits from `c8afbd1ae083f4a2459cdae4e7e19894dc2e587c` through `c3b3cfc`.

---
*Phase: 03-dmg-battery-save-consumer-proof*
*Completed: 2026-11-13*
