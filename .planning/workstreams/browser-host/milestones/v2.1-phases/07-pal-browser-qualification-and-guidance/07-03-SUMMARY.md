---
phase: 07-pal-browser-qualification-and-guidance
plan: 03
subsystem: testing
tags: [browser, cdp, node, documentation, qualification]
requires:
  - phase: 07-pal-browser-qualification-and-guidance#07-01
    provides: Runtime-selected profile evidence and strict ordered profile validation.
  - phase: 07-pal-browser-qualification-and-guidance#07-02
    provides: Historical-save refusal, explicit choices, and current-build restore journey.
provides:
  - Source-bound browser and save-compatibility guidance for the exact NTSC/PAL profile set.
  - Browser report identity preserves the installed package's ordered profile set for aggregate validation.
  - Final local eight-scenario qualification evidence refreshed after independent review and bound to source `d181005c536f2b466fed19e896f815be236242dc`.
affects: [browser-host, v2.1-milestone-audit, hosted-browser-qualification]
actuals:
  tokens: 6145.25
  tasks: 2
  commits: 2
plan_head_before: 2d595932f00f6bb287f9faacbc28868220fe09ed
plan_head_after: 66e849cc4421a3a085e802501e1879d82aa8e8b5
tech-stack:
  added: []
  patterns:
    - Keep declared ordered profile identity in every browser report and bind it to the installed consumer.
    - Use source-bound mutations for public browser guidance and preserve exact local route evidence separately from hosted status.
key-files:
  created:
    - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/evidence/07-final-route.md
  modified:
    - docs/browser-host.md
    - tests/browser/browser-docs-contract.test.mjs
    - tests/browser/cdp.mjs
    - tests/browser/qualification.test.mjs
key-decisions:
  - Keep the browser package's ordered NTSC/PAL capability set separate from each scenario's selected profile evidence.
  - Record local qualification as passed while hosted source/ref/workflow binding remains pending and branch-protection enforcement remains unverified.
  - Leave the one-job workflow, dependency surface, and pins unchanged because the measured local route did not establish a recurring hosted bottleneck.
patterns-established:
  - Browser child reports carry the installed package's exact profile/configuration set in their source/build identity.
  - Planning evidence records sanitized claims and points to ignored local artifacts for full reports.
requirements-completed: [HOST-09, VERIFY-04, DOC-03]
coverage:
  - id: D1
    description: Browser guidance states the exact profile choices, PAL bounds, save compatibility behavior, and qualification limits.
    requirement: DOC-03
    verification:
      - kind: unit
        ref: node --test tests/browser/browser-docs-contract.test.mjs
        status: pass
    human_judgment: false
  - id: D2
    description: Historical NTSC save refusal, preservation, explicit choices, and current-build restore pass through the browser consumer.
    requirement: HOST-09
    verification:
      - kind: integration
        ref: build/browser-package/phase07-d181005/final-evidence/browser-qualification.json#host-saves
        status: pass
    human_judgment: false
  - id: D3
    description: All eight browser qualification scenarios pass on attempt one with exact source, profile, fixture, browser, and served-artifact bindings.
    requirement: VERIFY-04
    verification:
      - kind: unit
        ref: node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/workflow-contract.test.mjs
        status: pass
      - kind: integration
        ref: ./scripts/check-browser-package.sh (clean clone at d181005c536f2b466fed19e896f815be236242dc)
        status: pass
    human_judgment: false
duration: 38min
completed: 2026-11-12
status: complete
---

# Phase 7 Plan 3: Browser Guidance and Final Qualification Summary

**The browser guide now matches the exact profile and save contract, and the final committed source passes the complete local Chrome qualification route.**

## Performance

- **Duration:** 38 minutes
- **Started:** 2026-11-12T07:31:56Z (prior plan state recorded as ready)
- **Completed:** 2026-11-12T08:09:44Z
- **Tasks:** 2
- **Files modified:** 6 plan deliverable files, including this summary and the evidence note

## Accomplishments

- Updated [browser-host guidance](../../../../../docs/browser-host.md) with the visible NTSC-default selector, ordered NTSC/PAL identities, exact PAL raster/cadence/audio bounds, unavailable PAL saves/snapshots, and explicit incompatible-save choices.
- Strengthened [browser docs contracts](../../../../../tests/browser/browser-docs-contract.test.mjs) with source-derived profile, PAL output, selector, hosted-gate, and save-guidance assertions plus one-fault mutations.
- The initial final focused contract group passed **307/307** tests. After independent review fixes, the five-file group passed **361/361** in 13.85 seconds; focused `host-tracer` and `host-content` diagnostics passed.
- The final no-argument canonical route passed all eight scenarios on attempt one at `d181005`, binding the exact source/tree, installed package profiles, fixtures, Chrome row, and served JS/host/Wasm artifacts. PAL output and no-storage controls, old-build save refusal/preservation, explicit choices, current-build restore, and privacy checks passed.
- Refreshed [sanitized final route evidence](evidence/07-final-route.md) after independent code/security review. The current exact-source route took 152.42 seconds total, with 75.60 seconds in serial scenarios; hosted and branch-protection boundaries remain explicit.

## Task Commits

1. **Task 1: Bind browser guidance to source and save contracts** — `0cc0755` (`feat`)
2. **Blocking harness fix: preserve ordered profiles in browser report identity** — `66e849c` (`fix`)

Plan task commits measured from `2d595932f00f6bb287f9faacbc28868220fe09ed` through `66e849cc4421a3a085e802501e1879d82aa8e8b5`: **2**. Independent review then identified three report-evidence gaps. Follow-up commit `d181005c536f2b466fed19e896f815be236242dc` fixed them; the valid-content waiter is also protected by a source contract. The full route was rerun on `d181005`, tree `15a76a34fb0413c0bfadad308c3f28de610fd885`.

## Files Created/Modified

- `docs/browser-host.md` — exact profile choices, PAL limits, save compatibility, and honest evidence scope.
- `tests/browser/browser-docs-contract.test.mjs` — source-derived documentation assertions and drift mutations.
- `tests/browser/cdp.mjs` — copies the installed ordered profile set into each browser report's identity.
- `tests/browser/qualification.test.mjs` — prevents production browser report wiring from dropping profile identity.
- `evidence/07-final-route.md` — sanitized final route, source binding, outcomes, timings, and external limits.

## Decisions Made

- Keep declared package profiles separate from runtime-selected per-scenario profiles; both are required evidence.
- Treat local qualification as complete for its exact pinned consumer/browser row while hosted execution remains pending exact source/ref/workflow authorization.
- Do not add a CI job, dependency, cache, retry, or sharding change without repeatable measured benefit.

## Deviations from Plan

### Auto-fixed blocking issue

**1. [Rule 3 - Blocking issue] Added the ordered profile set to production browser reports**

- **Found during:** Task 2 final canonical route.
- **Issue:** All eight browser scenarios passed on attempt one, but strict aggregate validation rejected every child report because `tests/browser/cdp.mjs` omitted `input.profile_configurations`. Existing aggregate fixtures included the field, so tests had not covered the production report builder.
- **Fix:** Copy the exact pair set from the installed consumer report into each scenario report and add a focused source contract.
- **Files modified:** `tests/browser/cdp.mjs`, `tests/browser/qualification.test.mjs`.
- **Verification:** Full focused contract group passed 307/307; focused tracer diagnostic passed; the one final no-argument route on the changed committed source passed all eight scenarios.
- **Committed in:** `66e849c`.

**Total deviations:** 1 auto-fixed blocking issue.
**Impact on plan:** The fix closed an existing report-wiring defect that prevented Phase 7's strict acceptance. It added no product dependency or workflow job.

## Issues Encountered

The first canonical run on source `0cc0755837ebc75adb99bfb7ba3091438384c5e4` failed only at aggregate identity validation due to the missing ordered profile set. No scenarios were retried. The failure artifacts remain under ignored `build/browser-package/phase07-03-diagnostics/attempt-1-profile-identity-missing/evidence/`. After the focused fix and committed source change, the tracer diagnostic and final aggregate passed.

The initial local route took 155.79 seconds. The reviewed exact-source rerun took 152.42 seconds; SDK image and browser archive cache entries were verified hits. Apt archive reuse is not claimed. Hosted queue and run timing are not available locally, so no recurring CI bottleneck or optimization is inferred. The recurring one-job Linux workflow remains unchanged.

Independent code review and supplemental security verification are clean after the three findings were fixed. The focused content route and the full eight-scenario route pass on the updated source; details are in [review disposition](07-REVIEW-DISPOSITION.md), [security record](07-SECURITY.md), and [final route evidence](evidence/07-final-route.md).

## User Setup Required

None. No human UAT was required for this phase's automated acceptance. No hosted CI run, release, or tag was performed.

## Next Phase Readiness

Plan 07-03 and its reviewed-source requalification are complete. The independent phase verifier and milestone audit can use the exact final route evidence. Hosted execution remains pending until the exact tested source and selected workflow are authorized on a remote ref; branch-protection enforcement remains unverified. This external boundary does not block independent LibFuturo work.

---
*Phase: 07-pal-browser-qualification-and-guidance*
*Completed: 2026-11-12*

## Self-Check: PASSED

- Summary and sanitized final route evidence exist.
- Task commits `0cc0755` and `66e849c` are ancestors of the current source.
- Preserved final aggregate reports `qualification-pass`; all eight scenarios passed on attempt one with no retries.
- Evidence note and summary contain no 64-character content/save digest.
