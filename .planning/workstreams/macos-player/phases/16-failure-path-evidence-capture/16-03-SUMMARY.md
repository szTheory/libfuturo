---
phase: 16-failure-path-evidence-capture
plan: 03
subsystem: diagnostics
tags: [macos-host, diagnostics, abnormal-exit, recovery, incomplete-bundle, menus]

# Dependency graph
requires:
  - phase: 16
    plan: 01
    provides: failure-kind bundle writer, manifest kind, and kind-branched verifier
  - phase: 16
    plan: 02
    provides: real open-failure records, witness ring, and Show Diagnostics reveal
provides:
  - read-only incomplete-bundle scan of the diagnostics root
  - preference-backed one-offer-per-bundle recovery alert with Show in Finder
  - Inspect Incomplete Diagnostics menu item while incomplete evidence exists
  - three native recovery journeys with unchanged-evidence assertions
  - failure-record and incomplete-evidence documentation plus docs-gate pins
affects: [phase-17, phase-19]

# Actuals (#2632) — same estimateTokens scale (chars/4 over the realized diff).
actuals:
  tokens: 9300
  tasks: 3
  commits: 3

plan_head_before: cd71bd6d5af3b69e7a856b8c391e7698b01d75b7
plan_head_after: caf36eaf35e90de509e6cc8d47cb0fbda9540e1c

tech-stack:
  added: []
  patterns:
    - "Read-only recovery scan: lstat every entry, reject symlinks and non-private files, bounded manifest read"
    - "One offer per bundle tracked in a preference suite, never by mutating the evidence"
    - "Recovery offer presented before the initial picker and deferred until every queued offer resolves"
    - "Bounded per-launch offer cap with a menu item that stays enabled for the remaining evidence"

key-files:
  created: []
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh

key-decisions:
  - "The scan resolves the Application Support diagnostics path without creating it; a test build with no explicit test root scans nothing"
  - "An incomplete bundle requires a private directory, a private INCOMPLETE regular file, and a bounded manifest whose status is recording"
  - "Offer markers live in NSUserDefaults under libfuturo.diagnostics.incomplete-offered.<bundle>; tests use an isolated --test-defaults-suite"
  - "Detection runs before the initial content-open branch; offers defer the picker and --content keeps the open path"
  - "At most ten offers per launch; surplus bundles stay unmarked for a later launch and remain reachable through the single menu item"
  - "Recovery only reads the bundle: reveal is the existing private-folder action, and the alert is explicit that it is not a crash report"

requirements-completed: [FAIL-02]

coverage:
  - id: D1
    description: "First launch after an abnormal exit detects an INCOMPLETE bundle and offers Show in Finder for that exact bundle, with unchanged evidence"
    requirement: FAIL-02
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (recovery journey)"
        status: pass
      - kind: integration
        ref: "tests/installed-macos-host/run-native-diagnostics.sh (digest/mtime and absent-root assertions)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A second launch shows no alert, keeps Inspect Incomplete Diagnostics enabled, and leaves evidence byte-for-byte unchanged"
    requirement: FAIL-02
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (recovery-repeat journey)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Docs describe the failure record and incomplete-evidence recovery accurately, and the docs gate pins the new facts"
    requirement: FAIL-02
    verification:
      - kind: contract
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
      - kind: integration
        ref: "ctest -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$'"
        status: pass
    human_judgment: false

duration: 26 min
completed: 2026-12-10
status: complete
---

# Phase 16 Plan 03: Failure-Path Evidence Capture Summary

**Abnormal-exit recovery that detects an INCOMPLETE bundle on the next launch, labels it incomplete in-app evidence, offers Show in Finder exactly once per bundle, keeps a menu item enabled while evidence exists, and leaves the bundle byte-for-byte unchanged.**

## Performance

- **Duration:** 26 min
- **Started:** 2026-12-10T04:55:00Z (approx.)
- **Completed:** 2026-12-10T05:21:00Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments

- Added a read-only incomplete-bundle scan (`diagnosticsRootURLForScanning`, `incompleteDiagnosticsBundlesAtRoot:`) that resolves the diagnostics path without creating it, caps enumeration at 100 entries, lstat-checks every entry for current-user ownership and private modes, rejects symlinks and non-directories, requires a private `INCOMPLETE` file, and reads a bounded `manifest.json` whose status is `recording`. Results sort newest name first.
- Added a preference-backed offer store (`NSUserDefaults`, with an isolated suite under testing) keyed `libfuturo.diagnostics.incomplete-offered.<bundle>`; the marker is written when the alert is presented, never inside the bundle.
- Added detection on the shipped launch path before the initial content-open branch. With no `--content`, queued offers defer the picker until each alert resolves; with `--content` the initial open is kept. The first-launch alert has the exact title, body, and `Show in Finder`/`Not Now` buttons.
- Added the `Inspect Incomplete Diagnostics` menu item, enabled while incomplete evidence exists and revealing the newest bundle.
- Added `recovery`, `recovery-repeat`, and `recovery-absent-root` native journeys plus the `--test-defaults-suite` isolation flag. The script seeds an interrupted bundle, runs the first offer and the repeat launch against the same root and suite, asserts SHA-256 digests and mtimes are unchanged, and proves a nonexistent root stays absent.
- Documented the failure record and incomplete-evidence recovery and pinned the new facts in `check_docs` (`content-read`, `profile-rejection`, `session-create`, `incomplete in-app evidence`, `not a crash report`, `one offer per bundle`, `Inspect Incomplete Diagnostics`).

## Task Commits

Each task was committed atomically:

1. **Task 1: Abnormal-exit recovery scan, offer, and Show in Finder** - `f9df276` (feat)
2. **Task 2: Measured fifteen-journey timeout** - `f5f45fc` (test)
3. **Task 3: Documentation and docs-contract pins** - `caf36ea` (docs)

**Plan metadata:** this SUMMARY commit.

## Files Created/Modified

- `src/macos-host/LFHostApplication.m` - Read-only scan helpers, offer/alert/menu implementation, `validateMenuItem` branch, three diagnostic test modes, `--test-defaults-suite` parsing, mode naming.
- `tests/installed-macos-host/run-native-diagnostics.sh` - Optional empty-content and defaults-suite launch arguments, no-root launcher, recovery/repeat/absent-root journeys, digest/mtime snapshots, suite cleanup.
- `tests/installed-macos-host/CMakeLists.txt` - Measured fifteen-journey comment and `TIMEOUT 600`.
- `docs/native-macos-host.md` - Failure-record and incomplete-evidence recovery paragraphs.
- `scripts/check-macos-player.sh` - Seven new docs-contract pins.

## Decisions Made

- The scan is strictly read-only and fail-closed: an entry that is not a private current-user directory will simply be skipped, and the root is never created.
- The offer marker is the only durable state; the recovery alert and menu item never mutate the bundle.
- A per-launch cap of ten offers is a bounded exception to one-offer-per-bundle: surplus bundles stay unmarked, are offered on a later launch, and remain reachable through the single menu item.
- Test launches isolate the preference state with a unique `--test-defaults-suite` that the script deletes on success.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Built and verified in a fresh worktree build rather than the shared build**
- **Found during:** Task 1 verification
- **Issue:** The worktree had no `build/macos-player-nes`, and the shared build directory is configured against the main checkout, so building it would verify the wrong tree.
- **Fix:** Configured `tests/installed-macos-host` in the worktree build directory against the existing installed prefix and generated fixtures, and built the `nesturbator_package_consumer` fixture emitter into the same build directory.
- **Files modified:** none (build output only; ignored).
- **Verification:** `cmake --build build/macos-player-nes --parallel 2` succeeded; `ctest -R '^native_diagnostics$'` passed.
- **Committed in:** n/a (verification setup).

### Task-structure note

**2. [Deviation - Task decomposition] Menu item and repeat-journey assertions landed with Task 1**
- **Found during:** Task 1
- **Issue:** The `Inspect Incomplete Diagnostics` menu item, its `validateMenuItem` branch, and the `recovery-repeat` driver are inside the same contiguous regions edited for the recovery scan and alert; splitting them would touch identical hunks twice.
- **Fix:** Authored them in Task 1's commit; Task 2's commit carries only the measured CMake timeout and journey count.
- **Files modified:** `src/macos-host/LFHostApplication.m`, `tests/installed-macos-host/run-native-diagnostics.sh`
- **Verification:** All fifteen native journeys pass, including `recovery-repeat` and `recovery-absent-root`.
- **Committed in:** `f9df276`, `f5f45fc`

### Documentation wording fix

**3. [Rule 1 - Bug] Kept the pinned menu phrase on one line**
- **Found during:** Task 3 docs gate
- **Issue:** The first wording split `Game > Inspect Incomplete Diagnostics` across a line break, so the literal docs pin failed.
- **Fix:** Reflowed the sentence so the phrase is contiguous.
- **Files modified:** `docs/native-macos-host.md`
- **Verification:** `./scripts/check-macos-player.sh --docs` -> `product_documentation: result=pass`.
- **Committed in:** `caf36ea`

---

**Total deviations:** 1 auto-fixed (blocking verification setup), 1 task-structure note, 1 auto-fixed docs wording bug.
**Impact on plan:** No scope creep, no dependency, no schema change. Recovery is additive and reads only existing evidence.

## Issues Encountered

None affecting the outcome.

## User Setup Required

None - no external service configuration required.

## Threat Surface Scan

No new network, upload, screen-capture, or trust-boundary surface. The scan reads the private diagnostics root and rejects symlinks, foreign owners, group/other permissions, and oversized manifests (T-16-07). The alert and docs state incomplete in-app evidence and explicitly deny crash capture, and only the selected bundle path is revealed (T-16-08). The scan and offer queue are bounded at 100 entries and 10 offers per launch (T-16-09). Recovery never writes inside the bundle and the script proves digests and mtimes are unchanged.

## Next Phase Readiness

- FAIL-02's recovery surface is proven at the installed-player boundary. Phase 17 can build the report pair on the failure record and the recovery evidence without changing the bundle contract.

## Self-Check

Verification commands and results:

- `cmake --build build/macos-player-nes --parallel 2` -> built successfully.
- `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` -> Passed, 18.74 s (all fifteen journeys).
- `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` -> 3/3 passed (native 18.06 s).
- `awk ... | grep -c 'measured wall time for fifteen journeys'` -> 1.
- `awk ... | grep -c 'fifteen journeys'` -> 1.
- `./scripts/check-macos-player.sh --docs` -> `product_documentation: result=pass`.
- Script-owned assertions: recovery alert title/body/buttons, `_openPanel == nil` at the offer, reveal path matches the bundle, repeat launch has no alert and an enabled menu item, unchanged digests and mtimes, and nonexistent root stays absent.

## Self-Check: PASSED
