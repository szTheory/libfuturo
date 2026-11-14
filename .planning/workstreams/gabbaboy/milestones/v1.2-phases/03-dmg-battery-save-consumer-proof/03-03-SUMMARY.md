---
phase: 03-dmg-battery-save-consumer-proof
plan: "03"
subsystem: testing
tags: [gabbaboy, installed-consumer, battery-save, evidence, oracle]
requires:
  - phase: 03-dmg-battery-save-consumer-proof
    provides: Public DMG battery-media and host save/restart source routes
provides:
  - Relocated installed consumer battery journey under per-process checkout/build denial
  - Paired source/installed battery evidence bound to fixtures, reports, and consumer artifacts
  - Source and installed deliberate battery-oracle failure controls
affects: [03-04, gabbaboy-installed, gabbaboy-evidence]
actuals:
  tokens: 16884
  tasks: 3
  commits: 4
plan_head_before: 6c9ce2c7cbdd634aad6593f79abaa387e50fd40e
plan_head_after: ce5601b4ccfbf55a39b4040ef6f4744a29a27026
tech-stack:
  added: []
  patterns:
    - Relocated consumers stage every test-only source dependency into scratch and run with checkout/build denial.
    - Source/installed reports pair exact fixture, profile, revision, result rows, and executed consumer identities.
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-03-02-red-evidence.json
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-03-02-red.junit.xml
  modified:
    - CMakeLists.txt
    - cmake/ExpectGabbaBoyOracleFailure.cmake
    - cmake/ValidateGabbaBoyResults.cmake
    - scripts/check.sh
    - tests/gabbaboy_result_controls.cmake
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-gabbaboy.sh
key-decisions:
  - "Keep the installed path source-independent: copy its restart harness and test-only fixture helpers into scratch before downstream configure/build."
  - "Bind source and installed reports to their own executed artifacts; do not require source and installed archives to be byte-identical."
  - "Record DMG behavior revision 2 and preserve the existing CGB consumer fields and controls."
requirements-completed: [CONS-03, COMPAT-03, SAVE-01, SAVE-02, SAVE-03, MEDIA-01, MEDIA-02]
coverage:
  - id: D1
    description: "The relocated installed public consumer passes the 13-case battery/session journey while checkout and build reads/writes are denied."
    requirement: CONS-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^gabbaboy_installed_consumer$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: "Battery reports require exact fixture/media fields, result rows, paired source/install identities, and actual consumer artifact hashes."
    requirement: SAVE-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^(gabbaboy_result_controls|required_result_controls)$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D3
    description: "Wrong battery oracles fail with the expected mismatch in both the source and installed consumer routes."
    requirement: MEDIA-01
    verification:
      - kind: integration
        ref: "gabbaboy_source_battery_oracle_controls; existing source oracle controls; installed battery-oracle harness against the relocated consumer"
        status: pass
    human_judgment: false
duration: 101min
completed: 2026-11-13
status: complete
---

# Phase 03 Plan 03: Installed Consumer and Evidence Summary

**The relocated installed consumer now proves the DMG battery journey under checkout/build denial, and source/install evidence rejects mismatched artifacts and wrong battery oracles.**

## Performance

- **Duration:** About 101 minutes, including one host restart during bookkeeping.
- **Started:** 2026-11-13T15:24:01-05:00.
- **Completed:** 2026-11-13T17:05:29-05:00.
- **Tasks:** 3.
- **Files changed:** 9.

## Accomplishments

- Added installed battery media, refusal, restart, and envelope-refusal registrations; the relocated public consumer passed all 13 installed cases with the existing process sandbox denying checkout/build access.
- Added source/installed battery report fields and required markers for the generated fixture, media identity/extent, DMG behavior revision 2, recovery outcomes, source revision, and executed consumer artifacts.
- Added fail-closed mutations for battery report fields and result rows, plus source and installed wrong-oracle controls. The source controls and installed battery-oracle harness passed.
- Added the tracked `nesturbator_save_fixture.h` helper to the scratch package stage because the existing dirty CGB consumer includes it; no live checkout/build permissions were changed.

## Verification

- The short source preflight configured/built the consumer and passed the four focused source battery tests.
- `gabbaboy_installed_consumer` passed all 13 installed cases in 11.5 seconds with the child sandbox’s checkout/build denial intact.
- `gabbaboy_result_controls` and `required_result_controls` passed 2/2 after mutations were added for all 11 battery report fields and source/installed result rows.
- The source battery-oracle controls and existing DMG/CGB oracle controls passed 2/2. The installed battery-oracle harness passed against the already-built relocated consumer without rerunning the full installed route.
- The Task 2 RED evidence is preserved in `03-03-02-red-evidence.json` and `03-03-02-red.junit.xml`; it shows the validator accepted a corrupted battery fixture digest before the fix.
- The full canonical `scripts/check.sh` route was not run; Plan 03-04 owns final local qualification. No hosted or other-platform check was run.

## Task Commits

1. **Task 1:** `0c0f3ca` — `feat(03-03): add installed GabbaBoy battery journey`
2. **Task 2 RED:** `502842a` — `test(03-03): reject unbound battery fixture digest`
3. **Task 2 implementation:** `7260e3d` — `fix(03-03): bind GabbaBoy battery reports to artifacts`
4. **Task 3:** `ce5601b` — `test(03-03): validate GabbaBoy battery oracles`

The measured plan chain is `6c9ce2c → 0c0f3ca → 502842a → 7260e3d → ce5601b`.

## Decisions Made

- The installed consumer remains a public `find_package` consumer and receives its harness/fixture helpers only through its relocated scratch package.
- Source and installed artifacts are hashed within their own route identities and paired by the declared core, fixture, profile/configuration, and source identity fields.
- The report records DMG behavior revision 2; CGB behavior and existing refusal controls remain in place.

## Deviations from Plan

None. The scratch-stage fixture addition closes a real source dependency in the existing relocated consumer and remains confined to the scratch package workflow.

## Issues Encountered

- The first installed attempt could not create the nested macOS sandbox under the outer tool sandbox. One scoped retry entered the child sandbox but found that the relocated stage omitted the tracked `nesturbator_save_fixture.h` included by the existing dirty CGB consumer. The harness was corrected to stage that helper and launch the sandboxed shell from its allowed scratch directory; the installed route then passed with denial checks intact.
- The numeric plan safe-resume lookup returned Browser Host commits for `03-03`. Their paths were verified as browser planning/CI files and did not overlap GabbaBoy.
- Existing dirty CGB, Browser Host, and other shared edits remain unstaged and unmodified by the plan commits. No cleanup, reset, stash, or live permission change occurred.

## User Setup Required

None.

## Next Phase Readiness

Plan 03-03 is complete. Plan 03-04 remains for documentation/provenance reconciliation, final local source/installed qualification, and independent review. The overall v1.2 acceptance is not complete yet.

## Self-Check: PASSED

- The four task commits form the direct chain from `6c9ce2c` through `ce5601b`.
- The Task 2 RED evidence pair is saved, and the focused source, installed, and result-control outcomes are recorded above.
- The measured diff contains nine changed files; unrelated shared edits remain unstaged.

---
*Phase: 03-dmg-battery-save-consumer-proof*
*Completed: 2026-11-13*
