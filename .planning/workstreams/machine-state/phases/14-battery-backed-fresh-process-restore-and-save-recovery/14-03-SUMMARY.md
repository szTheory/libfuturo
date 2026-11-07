---
phase: 14-battery-backed-fresh-process-restore-and-save-recovery
plan: "03"
subsystem: testing
tags: [battery-backed, fresh-process, qualification, required-results, installed-consumer]
requires:
  - phase: 14-01
    provides: source battery A/B consumer and supervisor lifecycle contract
  - phase: 14-02
    provides: relocated installed battery A/B consumer and identity-bound report
provides:
  - separate mandatory source and relocated-installed battery fresh-process qualification rows
  - exact source and installed report identity, schema, literal replay and artifact validation
  - adversarial one-field report mutation and battery supervisor lifecycle controls
affects: [14-04, QUAL-03, SNAP-14, SNAP-15, SNAP-16, SNAP-17, SAVE-09, SAVE-10]
actuals:
  tokens: 25677
  tasks: 2
  commits: 4
tech-stack:
  added: []
  patterns: [fail-closed-evidence-validation, separate-consumer-boundary-qualification, mutation-tested-report-contracts]
key-files:
  created: []
  modified:
    - CMakeLists.txt
    - scripts/check.sh
    - cmake/ValidateRequiredResults.cmake
    - cmake/ExpectNesturbatorFreshProcessSnapshot.cmake
    - tests/installed-consumer/relocate-consumer.sh
    - tests/nesturbator_supervisor_controls.sh
key-decisions:
  - "Require distinct source and moved-installed battery A/B result rows with current route-specific report and artifact identities."
  - "Keep exact replay literals, receiver-local refusal generation, fixture identity and ordered process lifecycle as validator requirements."
  - "Keep battery supervisor failures fail-closed for close, child exit, timeout, cancellation, import and restore milestones."
patterns-established:
  - "A report is qualification evidence only when its unique identity, runtime artifacts, literal oracle and ordered events match the current route."
  - "Each mutation control begins with a passing complete report and changes one evidence dimension at a time."
requirements-completed: [QUAL-03, SNAP-14, SNAP-15, SNAP-16, SNAP-17, SAVE-09, SAVE-10]
coverage:
  - id: D1
    description: "The source battery fresh-process route is separately required and passes exact A/B replay, refusal generation and runtime identity checks."
    requirement: QUAL-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --no-tests=error -R '^nesturbator_battery_fresh_process_snapshot$' --output-on-failure"
        status: pass
    human_judgment: false
  - id: D2
    description: "The relocated installed consumer supplies a separately required battery fresh-process result bound to its moved package and executable."
    requirement: SNAP-14
    verification:
      - kind: integration
        ref: "./scripts/check.sh; required-results.tsv source_battery_fresh_process_snapshot and installed_consumer_battery_fresh_process_snapshot rows"
        status: pass
    human_judgment: false
  - id: D3
    description: "Targeted report mutations for missing, duplicate, reordered, mismatched and false source/installed evidence are rejected from complete passing controls."
    requirement: SNAP-17
    verification:
      - kind: unit
        ref: "ctest --test-dir build/check --no-tests=error -R '^(required_result_controls|nesturbulator_fresh_process_supervisor_controls)$' --output-on-failure"
        status: pass
    human_judgment: false
  - id: D4
    description: "Battery supervisor lifecycle failures stop qualification while the valid ordered A-to-B control passes."
    requirement: SAVE-09
    verification:
      - kind: unit
        ref: "ctest --test-dir build/check --no-tests=error -R '^nesturbulator_fresh_process_supervisor_controls$' --output-on-failure"
        status: pass
    human_judgment: false
commits: 4
plan_head_before: fe192c59c8b8542baba42756f093c08b3c2c2c58
plan_head_after: d78ead966896f66f437199cd3d50448cb8f8ac13
duration: 60 min
completed: 2026-11-07
status: complete
---

# Phase 14 Plan 03: Mandatory Battery Fresh-Process Qualification Summary

**The canonical result inventory now requires separate source and relocated-installed battery A/B proofs, with exact identities and adversarial evidence controls.**

## Performance

- **Duration:** 60 min from the first recorded RED run (context loading preceded it)
- **Started:** 2026-11-07T19:24:19Z
- **Completed:** 2026-11-07T20:23:51Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Added distinct mandatory source and relocated installed battery fresh-process rows and bound each to its current report, runtime artifacts, fixture, platform, exact literal replay and ordered lifecycle evidence.
- Added source and installed one-field mutation coverage for identity, route, report, artifact, event order, refusal vector, literal oracle and receiver-local generation mismatches.
- Extended battery supervisor controls to stop on missing or failed close, nonzero child exit, timeout, cancellation, missing import and failed restore milestones; the valid A-to-B path passes.

## Task Commits

1. **Task 1 RED: source battery route positive control** — `c556aca` (test)
2. **Task 1 GREEN: require source and installed battery A/B proof** — `3e686f3` (feat)
3. **Task 2 RED: reject traversal battery report reference** — `951ea92` (test)
4. **Task 2 GREEN: reject incomplete battery qualification evidence** — `d78ead9` (feat)

The plan metadata commit records this summary and the workstream state updates.

## Files Created/Modified

- `CMakeLists.txt` — registers required battery result rows and focused controls.
- `scripts/check.sh` — runs both battery routes and binds their report identities to the required-result validator.
- `cmake/ValidateRequiredResults.cmake` — validates exact report schemas, identities, artifact hashes, replay literals, lifecycle events and rejection mutations.
- `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` — requires the source battery CTest pass marker only after the report is published.
- `tests/installed-consumer/relocate-consumer.sh` — records the installed route's unique refusal-baseline generation and literal replay contract.
- `tests/nesturbator_supervisor_controls.sh` — exercises battery A/B lifecycle failure stops and the passing ordered control.

## Verification

- Task 1's source battery CTest passed and the canonical result table reported both `source_battery_fresh_process_snapshot` and `installed_consumer_battery_fresh_process_snapshot` as passing with current report and artifact identities.
- Task 2 controls passed with `cmake -S . -B build/check -DCMAKE_BUILD_TYPE=Debug -DCMAKE_OSX_ARCHITECTURES=arm64 -DLIBFUTURO_ENABLE_MUHTARI=ON`, then `ctest --test-dir build/check --no-tests=error -R '^(required_result_controls|nesturbulator_fresh_process_supervisor_controls)$' --output-on-failure`.
- The source battery route passed with `ctest --test-dir build/check --no-tests=error -R '^nesturbulator_battery_fresh_process_snapshot$' --output-on-failure`.
- The full `./scripts/check.sh` built successfully and ran 40 CTests. The two new battery rows passed. Overall required-result validation failed on the unrelated `installed_macos_host` AVFAudio component initialization failure under the restricted workspace sandbox, and the known Plan 14-04 `contract_traceability` wording assertion (`corrupt native payload`); the missing host report follows from the host test abort. The project workflow documents that this sandbox exposes zero AudioToolbox components and that the unchanged host gate passed outside it. No audio or Plan 14-04 files were changed here.
- Shell syntax and `git diff --check` passed before the task commits.

## TDD Gate Compliance

| Task | RED | RED evidence | GREEN | Result |
|---|---|---|---|---|
| 1 | `c556aca` | `RED_EVIDENCE_OK`; the focused validator rejected the planned source battery positive control as an unknown consumer because the dedicated route parser was not implemented | `3e686f3` | Source and installed battery rows passed with exact report bindings |
| 2 | `951ea92` | `RED_EVIDENCE_OK`; the route-reference mutation was accepted before the planned path validation | `d78ead9` | Validator and supervisor controls passed, including the one-field rejection matrix |

No separate refactor was needed; each GREEN commit retained the focused passing controls.

## Decisions Made

- The source and relocated installed routes remain separate mandatory evidence; neither route can inherit qualification from battery-only or battery-free rows.
- Keep all accepted fixture, core pin, release, profile, configuration, native format, local Darwin arm64, runtime hash and replay identities exact and fail-closed.
- Preserve receiver-local refusal-baseline generation and require import-before-positive-work and ordered A close/destroy/exit before B starts.

## Deviations from Plan

None. No dependency, API, snapshot format, upstream repository, hardware, release or publication scope was added.

## Issues Encountered

- The full canonical run was not wholly green for reasons outside this plan's files: the sandboxed macOS host audio test could not construct `AVAudioPlayerNode` with the available AudioToolbox components, and contract traceability still expects wording that Plan 14-04 is assigned to align. The new source and installed battery evidence rows and both focused control suites passed. Plan 14-04 remains queued and must rerun the canonical check after its scoped traceability change.

## User Setup Required

None. All planned verification was agent-run.

## Next Phase Readiness

Plan 14-03 is complete. Plan 14-04 can align the outstanding contract wording and rerun the canonical check. `QUAL-03` remains open in requirement tracking because Plan 14-04 also declares it and the shared-requirement readiness gate blocks early completion. The host audio failure should be checked outside the restricted sandbox according to `.planning/WORKFLOW.md`; it is not evidence for weakening the host gate.

## Self-Check

PASSED — this summary exists, and all four task commits (`c556aca`, `3e686f3`, `951ea92`, `d78ead9`) are ancestors of HEAD. The persisted plan ledger measures four task commits before the metadata commit.

---
*Phase: 14-battery-backed-fresh-process-restore-and-save-recovery*
*Completed: 2026-11-07*
