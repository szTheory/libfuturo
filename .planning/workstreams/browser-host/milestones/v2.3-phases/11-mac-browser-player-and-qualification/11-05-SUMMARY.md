---
phase: 11-mac-browser-player-and-qualification
plan: "05"
subsystem: testing
tags: [api7, chrome-for-testing, docker, macos, keychain-evidence]

# Dependency graph
requires:
  - phase: 10-api-7-web-package-and-relocated-consumer
    provides: Installed API 7 web package and relocated consumer evidence used by the diagnostic.
  - phase: 11-mac-browser-player-and-qualification
    provides: Plans 11-01 through 11-04 player, browser harness, and saved native qualification reports.
provides:
  - Dependency-free headless readiness diagnostic and immutable disposition of the historical API 7 timeout.
  - Metadata-only pinned Chrome version preflight with a regression guard against executable preflight launches.
  - Evidence-led native Keychain stop and exact remaining Phase 11 acceptance gaps.
affects: [11-VERIFICATION, native-browser-qualification, browser-host]

# Actuals (#2632), measured from the realized plan diff (chars/4).
actuals:
  tokens: 20316
  tasks: 3
  commits: 3
plan_head_before: fd46dd52150087648b0ca78f9bacec09fe6fb2d5
plan_head_after: b7e8fb4a560ecd5a0eda994745e124098645a2d5

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Validate exact pinned browser metadata as data before handing off to the isolated runner.
    - Preserve failed and inconclusive runtime evidence without retrying the same historical bundle.

key-files:
  created:
    - tests/browser/api7-headless-readiness.mjs
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-05-readiness-isolation.md
  modified:
    - scripts/check-browser-macos-player.sh
    - tests/browser/mac-player-build.test.mjs

key-decisions:
  - "Keep the historical readiness stage attribution inconclusive because the saved fallback used a server-rejected query route."
  - "Do not enable network access to fetch Muhtari after the current-source build-only route hit offline DNS failure."
  - "Keep the native Chrome launch stop and phase acceptance gaps open; report attribution as unknown."

patterns-established:
  - "Check the extracted pinned Chrome Info.plist version without starting the browser executable."
  - "Separate validated diagnostic report structure from proof of a correct runtime root-cause attribution."

requirements-completed: []

coverage:
  - id: D1
    description: "Historical API 7 readiness timeout inspected in a bounded headless Linux container with exact asset and fixture identity."
    verification:
      - kind: integration
        ref: "node tests/browser/api7-headless-readiness.mjs --verify-report build/browser-api7-readiness/11-05-timeout-bundle.json"
        status: pass
      - kind: integration
        ref: "Historical readiness report: page displayed startup refusal; first-stage attribution remains inconclusive."
        status: fail
    human_judgment: true
    rationale: "The runtime did not reach readiness, and the fallback route error prevents precise module-versus-Wasm attribution."
  - id: D2
    description: "Pinned Chrome version preflight reads confined archive metadata without launching Chrome."
    verification:
      - kind: unit
        ref: "node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-host.test.mjs tests/browser/mac-player-evidence.test.mjs tests/browser/mac-player-docs.test.mjs"
        status: pass
      - kind: other
        ref: "bash -n scripts/check-browser-macos-player.sh; read-only parse of cached pinned Info.plist"
        status: pass
    human_judgment: true
    rationale: "Source and archive checks do not establish that the native Keychain is inaccessible or untouched."
  - id: D3
    description: "Saved reports and remaining native/UI evidence gates documented without changing prior reports."
    verification:
      - kind: other
        ref: ".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-05-readiness-isolation.md"
        status: pass
    human_judgment: true
    rationale: "A later workflow must decide whether attributable isolation evidence is sufficient before any native launch."

# Metrics
duration: "not recorded"
completed: 2026-11-21
status: complete
---

# Phase 11 Plan 05: Readiness and Native Isolation Evidence Summary

**Subsequent outcome (2026-11-22):** This plan deliberately ended before native Chrome launch. The maintainer later clarified the old screenshot was not a current symptom and that the shared Mac has a GUI. The sandboxed-shell Crashpad failure was diagnosed as an execution-context issue; the pinned, isolated current-source Mac route subsequently passed 10/10, and the separate API 8 route passed 8/8. See [final local qualification](evidence/11-local-qualification.md). The report records mock-Keychain configuration only, with no OS-dialog observation or system-Keychain isolation proof.

**A bounded Linux probe records the API 7 startup failure, and the Mac preflight now validates the pinned browser version from bundle metadata without executing Chrome.**

## Performance

- **Duration:** Not recorded; the plan start timestamp was unavailable in the execution record.
- **Started:** Not recorded. The first retained runtime-probe timestamp is 2026-11-21T17:07:09Z.
- **Completed:** 2026-11-21T17:43:27Z.
- **Tasks:** 3.
- **Files modified:** 4 plan-owned files.

## Accomplishments

- Added a dependency-free helper that inspects the preserved installed API 7 player in a cached Linux/amd64 headless container. The historical report validates, but runtime readiness failed: assets loaded, the page showed its startup refusal, and fixture admission was not reached. Its more specific failure stage remains inconclusive because the old fallback used a query-string route rejected by the fixed server. The historical bundle and report were not rerun or modified.
- Removed the native executable `--version` preflight. The shell now validates the confined pinned Chrome archive's `Info.plist` version as data before handing off to the isolated runner. Focused tests cover that no executable preflight occurs and the fallback route uses the exact allowlisted path.
- Recorded saved-run evidence and the unresolved prompt attribution in the phase evidence note. No report ties the reported Keychain prompt to a specific process; the native stop, current rendered UI gap, hosted binding, Firefox stop, and separate API 8 evidence remain unchanged.

## Task Commits

1. **Task 1: Diagnose the preserved API 7 readiness failure** — `5afb199` (`feat`).
2. **Task 2: Validate pinned Chrome metadata before launch** — `c39f754` (`fix`).
3. **Task 3: Resolve what saved evidence can establish about the native stop** — `b7e8fb4` (`docs`).

## Files Created/Modified

- `tests/browser/api7-headless-readiness.mjs` — bounded headless diagnostic, report validation, and generated fixture check.
- `scripts/check-browser-macos-player.sh` — metadata-only Chrome version preflight.
- `tests/browser/mac-player-build.test.mjs` — version-preflight and exact-route fallback regressions.
- `evidence/11-05-readiness-isolation.md` — exact diagnostic/build results, saved-run correlation, limits, and later unblock condition.

## Decisions Made

- The historical diagnostic is immutable; do not rerun the same runtime-failing bundle.
- Keep the current-source helper run unrun because the allowed network-none build stopped at Muhtari FetchContent DNS resolution and produced no distinct bundle.
- Preserve prompt attribution as unknown. `keychain_mode: mock` and runner source arguments do not prove absence of Keychain access or effects.
- Plan execution is complete, but Phase 11 remains open with `gaps_found`; this summary does not complete phase acceptance.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected the fallback module import route**
- **Found during:** Task 1.
- **Issue:** The diagnostic appended a query string to the module route, while the fixed server only accepts exact allowlisted paths. This made the historical fallback error unable to distinguish module loading from Wasm loading.
- **Fix:** Use the exact `/player-wasm.mjs` route and add a focused regression. The old report remains immutable and its attribution stays inconclusive.
- **Files modified:** `tests/browser/api7-headless-readiness.mjs`, `tests/browser/mac-player-build.test.mjs`.
- **Verification:** The focused exact-route regression and full inherited focused suite passed.
- **Committed in:** `5afb199` (helper fix) and `c39f754` (regression test).

**2. [Rule 3 - Blocking issue] Kept the current-source comparison within offline containment**
- **Found during:** Task 2.
- **Issue:** The cached Emscripten route reached CMake configuration, but FetchContent could not resolve `github.com` with network disabled.
- **Resolution:** Recorded the DNS failure and stopped. No network was enabled, dependency fetched, or retry made. The route emitted no current Mac bundle, so current helper execution and report verification remain unrun.
- **Files modified:** `evidence/11-05-readiness-isolation.md`.
- **Verification:** Route diagnostics retained under `build/browser-host-worktree/mac-player-build-20261121T172106Z-10582/route-20261121T172108Z-11485/`.
- **Committed in:** `c39f754` and `b7e8fb4`.

**3. [Rule 3 - Blocking issue] Adjusted disposable container setup to the permitted capability boundary**
- **Found during:** Task 1.
- **Issue:** The cached installer required extraction on an executable filesystem and the specific `CHOWN`, `SETUID`, and `SETGID` capabilities.
- **Resolution:** Moved extraction into the run-owned container filesystem and used only those specific capabilities on the authorized retry. No privileged mode, host path, Docker socket, or network access was added.
- **Files modified:** None beyond the plan artifacts.
- **Verification:** The historical diagnostic completed and its report validator passed; cleanup was recorded.
- **Committed in:** `5afb199`.

**Total deviations:** 3 auto-fixed or contained issues (2 Rule 3 setup/blocker adjustments, 1 Rule 1 bug fix).
**Impact on plan:** The safe diagnostic and preflight work completed. The current-source runtime comparison remains unavailable; native and rendered acceptance were intentionally not attempted.

## Checks and Remaining Evidence

- Historical diagnostic report validator: passed. Headless runtime: failed before readiness; exact failed stage inconclusive.
- Focused browser suite: 397 passed, 0 failed, 0 skipped, 0 cancelled.
- `bash -n scripts/check-browser-macos-player.sh`: passed.
- Cached pinned archive metadata parse: reported `158.0.8127.36`; no native browser executable was started.
- Current-source build-only comparison: blocked by offline FetchContent DNS failure after the package configure stage began; no current bundle exists.
- Current-bundle helper run and verification: unrun because no current bundle exists.
- Native Mac qualification, rendered 320 CSS-pixel/200% zoom evidence, hosted binding, and `scripts/check.sh`: not run. Phase verification remains `gaps_found`.
- No user action is needed for this plan unless a Keychain dialog is already open; if present, Cancel only.

## Next Phase Readiness

The next Phase 11 workflow must decide, using attributable evidence, whether the exact pinned native launch path including preflight cannot access or change the maintainer's system Keychain. Only after that gate can it plan the required current-source visible Mac run and rendered UI evidence. No phase-complete transition is recorded here.

## Self-Check: PASSED

- The summary, diagnostic helper, preflight script, regression tests, and evidence note exist and are non-empty.
- Task commits `5afb199`, `c39f754`, and `b7e8fb4` are ancestors of the current plan head.
- The persisted plan ledger measures three task commits from the recorded base.

---
*Phase: 11-mac-browser-player-and-qualification*
*Completed: 2026-11-21*
