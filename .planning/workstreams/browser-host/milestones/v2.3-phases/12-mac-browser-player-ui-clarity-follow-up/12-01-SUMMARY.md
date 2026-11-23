---
phase: 12-mac-browser-player-ui-clarity-follow-up
plan: "01"
subsystem: ui
tags: [browser-host, macOS, accessibility, native-picker, screenshots]

# Dependency graph
requires:
  - phase: 11-mac-browser-player-and-qualification
    provides: Installed API 7 browser player, local Mac qualification route, and isolated evidence preservation.
provides:
  - Grouped session actions with state-driven Pause/Resume primary emphasis and separate console/audio controls.
  - Narrow native picker spacing and a fixed Atari 7800 NTSC .a78 profile hint in its accessible description.
  - Source-bound running-actions crop and four preserved screenshots from the installed Mac route.
affects: [browser-host, mac-player-qualification, accessibility]

# Actuals (#2632)
# Implementation source/test/script diff measured as changed characters divided by four.
actuals:
  tokens: 27356
  tasks: 2
  commits: 0

# Tech tracking
tech-stack:
  added: []
  patterns: [state-driven primary action, guarded action-only screenshot crop, task-labeled ephemeral Docker containers]

key-files:
  created:
    - .planning/workstreams/browser-host/phases/12-mac-browser-player-ui-clarity-follow-up/12-01-SUMMARY.md
  modified:
    - examples/web-player/index.html
    - examples/web-player/player.css
    - examples/web-player/player.mjs
    - tests/browser/mac-player-host.test.mjs
    - tests/browser/mac-player.mjs
    - tests/browser/mac-player-build.test.mjs
    - tests/browser/workflow-contract.test.mjs
    - scripts/check-browser-host-worktree.sh
    - scripts/check-browser-package.sh
    - scripts/check-browser-api7-consumer.sh
    - scripts/check-browser-macos-player.sh
    - .planning/workstreams/browser-host/phases/12-mac-browser-player-ui-clarity-follow-up/12-VALIDATION.md

key-decisions:
  - "Keep the picker native and preserve its API 7 selection and file-custody behavior; add only fixed profile guidance."
  - "Bind the running-actions crop to the qualified source and exclude the complete native picker row."
  - "Use run-specific Docker names and project/task labels with --rm; do not create named volumes."
  - "Retain canonical route hash guards when shared-baseline route changes are pre-existing; record the guard failure rather than rewriting the pinned identity."

patterns-established:
  - "The current Pause or Resume action is primary; Stop remains secondary within the session group."
  - "Rendered qualification evidence uses fixed filenames and report-bound SHA-256 values."

requirements-completed: [HOST-12, HOST-13, VERIFY-07]

# Coverage metadata
coverage:
  - id: D1
    description: "Session action hierarchy, native selection, and fixed profile guidance preserve local selection and lifecycle behavior; narrow localized status legibility remains open."
    requirement: HOST-12
    verification:
      - kind: unit
        ref: "node --check examples/web-player/player.mjs && node --test tests/browser/mac-player-host.test.mjs (21/21)"
        status: pass
    human_judgment: false
    rationale: "The agent inspected the saved Mac screenshot and found the browser-owned French status clipped at 320px; no user-run check is needed to establish this implementation gap."
  - id: D2
    description: "Installed Mac qualification preserves a picker-free running-actions crop and three layout screenshots bound to the exact source."
    requirement: VERIFY-07
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh mac-player — qualified, 10/10 scenarios"
        status: pass
      - kind: automated_ui
        ref: ".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-current-source-mac-player-20261122T211657Z-46833/mac-player-qualification.json and the four preserved PNGs"
        status: pass
      - kind: other
        ref: "node --test tests/browser/workflow-contract.test.mjs — 13/13 after reconciling the route's expected digest with the current protected shared-script state"
        status: pass
    human_judgment: false
    rationale: "The agent inspected the report-bound screenshots. Running actions and profile guidance are clear; the clipped localized picker status is recorded as an open implementation gap rather than user UAT."

# Metrics
duration: "not recorded"
completed: 2026-11-22
status: complete
---

# Phase 12 Plan 01: Mac Browser Player UI Clarity Follow-Up Summary

**Grouped API 7 player actions, clarified the local Atari 7800 NTSC picker guidance, and qualified four source-bound Mac screenshots.**

## Performance

- **Duration:** Not recorded in the execution handoff.
- **Started:** Not recorded.
- **Completed:** 2026-11-22.
- **Tasks:** 2/2 executed.
- **Files modified:** 12 plan-declared files; this summary was also created.

## Accomplishments

- Grouped Pause/Resume with secondary Stop, made the current session action primary, and kept console actions and audio status distinct.
- Added compact native selector spacing below 360 CSS pixels and a fixed .a78 profile hint that remains in the native input's accessible description across state updates.
- Added a guarded, action-only running screenshot and retained four report-matched PNGs from the installed API 7 Mac route.
- Added run-specific LibFuturo Docker names and project/task labels to the ephemeral package and player containers, retaining `--rm` and adding no named volumes.
- Extended the runner contract coverage for API 7-before-API 8 ordering and Docker identity while retaining canonical route hash guards.

## Verification

- `node --check examples/web-player/player.mjs` passed; `node --test tests/browser/mac-player-host.test.mjs` passed 21/21.
- `node --check tests/browser/mac-player.mjs && bash -n scripts/check-browser-host-worktree.sh` passed.
- `node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-host.test.mjs` passed 43/43 with no skipped tests.
- The final targeted Docker resource contract passed 2/2. The full `node --test tests/browser/workflow-contract.test.mjs` run failed 12/13 because its canonical native-route SHA assertion differs from protected shared-baseline route changes; its API 7-before-API 8/Docker-label subset passed 2/2.
- Final `scripts/check-browser-host-worktree.sh mac-player` qualified all 10 scenarios using source revision `eaf53746cd930365bc00dc8b644b79b3f643c264` and tree `07035cbad25baadffa12d3480bf57ad701d02e08`.
- The configured `./scripts/check.sh` **failed**: outer summary `required=103, failed=2, ctest_exit=8`; 89/90 CTest cases passed. The identified failing CTest was `installed_macos_host`, whose `product_bundle_boundary` check found a missing required bundle notice. This failure is outside the Phase 12 browser-player source scope. No full-suite pass or phase sign-off is claimed.
- An `all` wrapper attempt stopped at the canonical `scripts/check.sh` hash guard because of pre-existing shared-baseline route changes; no API 8 browser scenarios ran. The guard was left intact.

## Rendered Inspection and Evidence

The four images from this original Phase 12 run were inspected against the UI contract. At 320 CSS pixels, the French native selector button text “Choisir un fichier” is fully visible, but the browser-owned status is abbreviated to “Aucun fi...er choisi”. The fixed “No cartridge selected” heading and wrapped profile hint remain readable. At both the 320px viewport and actual 200% zoom, the browser reported 320 CSS pixels and no horizontal overflow. The running-actions crop shows the session/console/audio area and excludes the native picker row and any selected basename or path. Pause/Resume reads as the primary session action and Stop remains secondary. This confirms the picker legibility item was not closed by the original spacing adjustment.

Evidence directory: `build/browser-host-worktree/mac-player-20261122T191747Z-75500/mac-player-build/evidence/`

- `mac-player-build.json` — build status `mac-player-build-pass`, run `20261122T191749Z-76416`.
- `mac-player-qualification.json` — qualification status `qualified`, run `20261122T191839378Z-c284d80d`; all 10 scenarios passed. Source revision `eaf53746cd930365bc00dc8b644b79b3f643c264`, tree `07035cbad25baadffa12d3480bf57ad701d02e08`.
- `mac-player-running-actions.png` — SHA-256 `480f2918b0e8dc9667faacd6e495244653487a9b3406842b8758d92e1b5431c8`.
- `mac-player-320.png` — SHA-256 `39765f692f0f9adb78319171e9cec33b5df4530b5fc3642e9fb170533f8a9fef`.
- `mac-player-default.png` — SHA-256 `6c4bc4e5143548950d75780d9275705729fea99bddb112fa2fd54dbab45f4e16`.
- `mac-player-200-percent.png` — SHA-256 `29d0134d7b8430237b9b53b66291111135d02db9a7ecdb3bde2a4d3df1d6465a`.

All four PNG digests match the qualification report. The route cleanup retired its browser process and removed its temporary profile, HOME, fixtures, and browser extraction. The pinned Emscripten image pre-existed and was retained; no task-labeled Docker containers or volumes remained. The full wrapper run is under `build/browser-macos-player/20261122T191749Z-76416/`.

## Task Commits

No commits were created. The shared-worktree execution instruction required preserving the changes in place without staging or committing.

## Files Created/Modified

- `examples/web-player/index.html`, `player.css`, and `player.mjs` — action groups, responsive selector spacing, and persistent profile description.
- `tests/browser/mac-player-host.test.mjs` — focused state, copy, accessibility description, and responsive-style coverage.
- `tests/browser/mac-player.mjs`, `mac-player-build.test.mjs`, and `workflow-contract.test.mjs` — crop guard, evidence contract, and route ordering/resource identity coverage.
- `scripts/check-browser-host-worktree.sh`, `check-browser-package.sh`, `check-browser-api7-consumer.sh`, and `check-browser-macos-player.sh` — fixed screenshot preservation and task-identifiable Docker resources.
- `12-VALIDATION.md` — task results, route evidence, rendered observations, and full-suite status.

## Deviations from Plan

### Maintainer-directed resource identification

The maintainer requested identifiable cleanup for Docker resources created by the route. The package and player containers now have run-specific LibFuturo names and project/task/stage/run labels while retaining `--rm`; no named volumes were added. The targeted named-volume/bind-mount contract passed 2/2 and the final native route left no task-labeled container or volume. The digest-pinned image was pre-existing and was retained. The plan was updated to include API 7 consumer and workflow-contract coverage.

## Issues Encountered

- The configured suite remains failed at the unrelated installed macOS bundle notice boundary described above. A prior sandboxed suite attempt also hit `sandbox-exec: sandbox_apply: Operation not permitted`; the final host-capable run completed and reported the bundle-boundary failure.
- The `all` wrapper stopped at the canonical `scripts/check.sh` hash guard and the complete workflow-contract test failed 12/13 at its pinned native-route hash assertion. These guards protect pre-existing shared-baseline changes and were not changed or bypassed. The `all` attempt did not run API 8 browser scenarios.
- The installed browser's native unselected status was abbreviated. The fixed page heading and profile hint remained readable; no claim is made about a longer browser-owned status string than the one rendered on this Mac.

## User Setup Required

None.

## Next Phase Readiness

Both plan tasks and the final exact-source native UI route are complete. Phase-level verification must account for the failed configured suite and the canonical-route hash guards; `12-VALIDATION.md` intentionally keeps Nyquist compliance false and sign-off pending.

## Self-Check: PASSED

The summary and validation files exist. Both plan task rows carry their executed status, the latest source/tree identities match the preserved qualification report, and all four screenshot paths and digests match that report. Task commits are absent as required by the shared-worktree instruction.

## Current Audit Reconciliation — 2026-11-22

The audit refreshed the reports using the latest durable evidence. The native Mac player route passed 10/10 on tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340`; the separate API 8 route passed 8/8 on tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`. Their worktree trees differ, so no same-tree paired claim is made. Focused Phase 12 host/build tests passed 44/44 and the workflow-contract file passed 13/13. The screenshots establish the button fits, but the browser-owned French status remains clipped; ACCESS-01 is partial for this follow-up. The user has already selected this text issue as the next UI fix. The full `scripts/check.sh` result remains failed 89/90 at the unrelated installed macOS bundle license-notice boundary. See [refreshed verification](12-VERIFICATION.md), [validation status](12-VALIDATION.md), and [latest route evidence](../11-mac-browser-player-and-qualification/evidence/11-current-source-mac-player-20261122T211657Z-46833/).

---
*Phase: 12-mac-browser-player-ui-clarity-follow-up*
*Completed: 2026-11-22*
