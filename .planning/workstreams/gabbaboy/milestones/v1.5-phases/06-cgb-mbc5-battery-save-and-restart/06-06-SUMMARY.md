---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "06"
subsystem: testing
tags: [gabbaboy, muhtari-api-8, installed-consumer, ctest]

# Dependency graph
requires:
  - phase: 06-04
    provides: Strict required-results validation and relocated installed-consumer routes
provides:
  - Current-source CGB source and installed-consumer qualification
  - Current-source Muhtari API 8 compatibility qualification
  - Corrected refusal report serialization matching the unchanged child marker and validator
affects: [CONS-06, COMPAT-06, gabbaboy-phase-06-verification]

# Actuals (#2632)
actuals:
  tokens: 27173
  tasks: 3
  commits: 0

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Preserve exact-source route captures and manifests as qualification evidence

key-files:
  created:
    - .planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-06-QUALIFICATION.md
  modified:
    - tests/installed-consumer/relocate-consumer.sh
    - .planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md
    - .planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-VALIDATION.md
    - .planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-VERIFICATION.md
    - .planning/workstreams/gabbaboy/STATE.md

key-decisions:
  - "Correct only the refusal report delimiter so the emitted default-reset field matches the existing child marker and strict validator."
  - "Run the canonical route once and API 8 once only after canonical success, on the same explicitly approved source fingerprint."
  - "Preserve the existing no-retry boundary after both authorized attempts are consumed."

patterns-established:
  - "Qualification records bind each command, reports, manifests, and before/after source fingerprints to the approved source."

requirements-completed: [CONS-06, COMPAT-06]

coverage:
  - id: D1
    description: "The public source and relocated installed consumer pass current-source CGB save/restart and refusal qualification."
    requirement: CONS-06
    verification:
      - kind: integration
        ref: "bash scripts/check.sh; captured CGB source and installed reports plus required-results at build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical-attempt-artifacts/build/check/ and canonical.log"
        status: pass
    human_judgment: false
  - id: D2
    description: "The same approved source passes Muhtari API 8 source and installed-consumer compatibility qualification."
    requirement: COMPAT-06
    verification:
      - kind: integration
        ref: "bash scripts/check-muhtari-api8.sh; captured source-route.report, installed-route.report, required-results.tsv, and api8.log under build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/"
        status: pass
    human_judgment: false

# Metrics
duration: 29min
completed: 2026-11-17
status: complete
---

# Phase 06 Plan 06: CGB MBC5 Battery Save and Restart Summary

**A one-field Muhtari refusal serializer correction with passing exact-source CGB and API 8 qualification**

## Performance

- **Duration:** 29 min, from route authorization at 17:56:55 UTC through API 8 completion at 18:25:27 UTC
- **Started:** 2026-11-17T17:56:55Z
- **Completed:** 2026-11-17T18:25:27Z
- **Tasks:** 3
- **Files modified or created:** 6

## Accomplishments

- Changed only the final refusal metadata delimiter in `relocate-consumer.sh`, so `default-reset=pass` matches the existing child marker and strict validator.
- Shell syntax and the plan's static serialization assertion passed.
- The single authorized canonical run passed CTest 82/82, required-results 95/95, and the installed consumer 27/27 on approved fingerprint `sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d`.
- The separately authorized API 8 run passed CTest 17/17 and required-results 2/2 on the same fingerprint; its run ID is `api8-20261117T182249Z-43572`.
- The qualification and validation records preserve the route captures, reports, manifests, exact source identity, and prior failed-attempt history.

## Task Commits

No plan-specific task commits were recorded. The shared working tree remains dirty and the plan changes are uncommitted; no commit hashes are claimed.

## Files Created/Modified

- `tests/installed-consumer/relocate-consumer.sh` - Emits the refusal report field using the delimiter required by the unchanged validator.
- `06-06-QUALIFICATION.md` - Records approval, exact-source identity, route outcomes, and captured evidence.
- `06-QUALIFICATION.md` - Adds current-source qualification while retaining historical qualification facts.
- `06-VALIDATION.md` - Reconciles earlier and latest attempt outcomes with the passing post-fix routes.
- `06-VERIFICATION.md` - The supported verifier refreshed the report and passed 5/5 roadmap truths and 11/11 requirements.
- `.planning/workstreams/gabbaboy/STATE.md` - Records current attempt status and the remaining verifier handoff.

## Decisions Made

- Kept the fix at the report serializer boundary; no child behavior, validator, public interface, core pin, save behavior, or CI topology changed.
- Bound both routes to one approved source fingerprint; API 8 ran once after full canonical success.
- Kept the no-retry stop after both route attempts were consumed.

## Deviations from Plan

None in the implementation or authorized route execution. The verifier-owned report refresh and automated UAT closeout completed after the plan summary was written; no qualification route was repeated.

## Issues Encountered

The earlier spent 94/95 attempt and its incomplete captures remain preserved in the qualification history. The later authorized canonical and API 8 attempts passed, and the supported verifier and automated UAT closeout now pass; Plan 06-05 remains incomplete.

## User Setup Required

None.

## Next Phase Readiness

All eleven Phase 06 requirements have passing current-source verification, and UAT recorded 19 automated passes with no issues. Plan 06-05 remains incomplete as historical execution metadata; both native attempts are consumed, so no additional route is authorized. The archived roadmap was left unchanged under this plan's scope.

---
*Phase: 06-cgb-mbc5-battery-save-and-restart*
*Completed: 2026-11-17*
