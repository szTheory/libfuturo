---
phase: 17-support-report-generation-and-copy
plan: 02
subsystem: diagnostics
tags: [support-report, clipboard, pasteboard, privacy, native-journey, macos-host, accessibility]

requires:
  - phase: 17-support-report-generation-and-copy
    plan: 01
    provides: report.json/report.txt pair, manifest report_schema 1, stdlib verifier
provides:
  - Copy Support Report menu action with bounded, no-symlink report read
  - Named-pasteboard copy with read-back equality and non-modal announcement
  - Copy source from successful capture and failure finalizes only
  - Report-pair boundary assertions and copy-proof native journeys
affects: [17-03 hardening and docs, 18 save/retention, 19 product boundary]

actuals:
  tokens: 8900
  tasks: 3
  commits: 3

tech-stack:
  added: []
  patterns:
    - "Bounded private-file read: O_NOFOLLOW, current-user regular file, no group/other bits, 512 KiB cap"
    - "Named test pasteboard plus an independent copy-output file so the general pasteboard is never touched"
    - "Report copy proof: byte equality with report.txt plus pre/post SHA-256 and mtime unchanged"

key-files:
  created: []
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "The copy action reads only report.txt produced by the writer, with O_NOFOLLOW, owner-only permissions, and a 512 KiB bound; it never copies events.json or failure internals."
  - "The copy source is set only by a successful finalize in this process (capture or failure); a later open failure does not clear an earlier successful source."
  - "A completed zero-event report remains copyable; the menu is disabled only when no completed report exists, and invoking it disabled posts a distinct non-modal message without touching the pasteboard."
  - "macOS has no pasteboardWithName:create:; the named test pasteboard uses pasteboardWithName: so the general pasteboard is untouched."

patterns-established:
  - "Non-modal confirmation via accessibility announcement; support-report surfaces never use NSAlert."
  - "Test-only copy-output file written with mode 0600 and O_EXCL so the script can compare copied bytes independently."

requirements-completed: [RPT-01, RPT-03, PRIV-03, SHR-01]

coverage:
  - id: D1
    description: "Game > Copy Support Report copies report.txt verbatim and confirms with a non-modal accessibility announcement"
    requirement: "SHR-01"
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (copy-report journey)"
        status: pass
      - kind: integration
        ref: "run-native-diagnostics.sh: cmp copy-output vs report.txt"
        status: pass
    human_judgment: false
  - id: D2
    description: "Completion is valid with zero events; the action is disabled only when no completed report exists and the disabled invocation does not touch the pasteboard"
    requirement: "SHR-01"
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (copy-report phase 0 and zero-event assertions)"
        status: pass
    human_judgment: false
  - id: D3
    description: "A successful failure record becomes the copy source and its report.txt copies byte for byte; a failed finalize does not set the source"
    requirement: "RPT-01"
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (copy-report-failure journey)"
        status: pass
      - kind: integration
        ref: "run-native-diagnostics.sh: assert_failure_bundle + report pair"
        status: pass
    human_judgment: false
  - id: D4
    description: "Copy performs no network/upload, leaves the bundle and report file unchanged, and the report remains redacted"
    requirement: "PRIV-03"
    verification:
      - kind: integration
        ref: "ctest -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$'"
        status: pass
      - kind: integration
        ref: "native journey pre/post SHA-256 and mtime diffs; verify_bundle privacy scan"
        status: pass
    human_judgment: false

duration: 12min
completed: 2026-12-10
status: complete
---

# Phase 17 Plan 02: Copy Support Report and Report-Pair Boundary Summary

**A Game menu action copies the redacted report.txt to the clipboard verbatim with a non-modal announcement, backed by bounded private-file reads and native journeys that prove byte equality, zero-event validity, failure-record copying, and unchanged evidence.**

## Performance

- **Duration:** 12 min
- **Started:** 2026-12-10T16:25:56Z
- **Completed:** 2026-12-10T16:38:06Z
- **Tasks:** 3
- **Files modified:** 3

## Accomplishments
- Added `Copy Support Report` to the Game menu with a bounded, no-symlink read of the writer-produced `report.txt`; the action uses a named pasteboard in tests, reads the string back, requires exact equality, and never presents an alert.
- Made the copy source the last successful finalize in this process, so capture and failure records both copy; an unset source disables the action, and invoking it disabled posts `No support report is available to copy.` without touching the pasteboard.
- Extended the installed-player route with `copy-report` and `copy-report-failure` journeys and raised every finalized capture/failure bundle to require `report.json`, `report.txt`, and manifest `report_schema` 1, while interrupted bundles reject any report.

## Task Commits

Each task was committed atomically:

1. **Task 1: Trace one copied capture report from the menu to the clipboard** - `fab7b55` (feat)
2. **Task 2: Make the failure report copyable and the disabled state explicit** - `1d32a54` (feat)
3. **Task 3: Assert the report pair at the installed-player boundary and record the measured timeout** - `d97628c` (test)

## Files Created/Modified
- `src/macos-host/LFHostApplication.m` - Copy menu item, bounded `supportReportTextURL`, pasteboard round-trip with read-back, SHA-256 pre/post check, non-modal announcements, copy source from successful finalizes, `copy-report`/`copy-report-failure` drivers, CLI flags.
- `tests/installed-macos-host/run-native-diagnostics.sh` - Copy journeys, named pasteboard/output arguments, copied-byte comparison, report-pair assertions for complete and failure bundles, interrupted rejection, digest/mtime snapshots.
- `tests/installed-macos-host/CMakeLists.txt` - Seventeen-journey native diagnostics comment with measured wall time and TIMEOUT 900.

## Decisions Made
- The copy path revalidates the file on every open (`O_NOFOLLOW`, current-user regular file, no group/other bits, ≤512 KiB) rather than trusting the bundle URL alone.
- The test path uses `pasteboardWithName:` (macOS has no `create:` argument) plus an `O_EXCL` mode-0600 copy-output file, so the general pasteboard is never read or written.
- Zero events is a complete report: the copy still succeeds, while only the absence of any completed report disables the action.
- `recordOpenFailure:` updates the copy source only after `finalizeFailureWithEvents:` succeeds and never clears an earlier successful source.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected the named-pasteboard API**
- **Found during:** Task 1 build
- **Issue:** The plan specified `[NSPasteboard pasteboardWithName:name create:YES]`, but macOS `NSPasteboard` has no `create:` argument; the build failed with "no known class method".
- **Fix:** Used `[NSPasteboard pasteboardWithName:name]`, which returns or creates the named pasteboard, keeping the general pasteboard untouched.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Verification:** Build succeeds; the copy-report journey passes with the named pasteboard.
- **Committed in:** `fab7b55`

**2. [Rule 3 - Blocking] Configured a host build and fixture emitter against the existing installed package**
- **Found during:** Task 1 setup
- **Issue:** The worktree had no `build/macos-player-nes` tree; the plan's verify commands assume a configured build, and the NES fixture emitter target is built outside the host CMake project.
- **Fix:** Configured `tests/installed-macos-host` against the existing installed `macos-player-nes-prefix` package with fixtures from the main checkout, and configured/built `tests/installed-consumer/nesturbator-package` into the worktree build's fixture-emitter directory.
- **Files modified:** none tracked (build output is gitignored)
- **Verification:** Baseline `native_diagnostics` passed (19.59 s, 15 journeys) before edits and after each task.
- **Committed in:** n/a (environment setup)

---

**Total deviations:** 2 auto-fixed (1 bug, 1 blocking)
**Impact on plan:** No scope creep. The API correction is a macOS platform fact; the build setup merely reproduces the configured Phase 16 tree in the worktree.

## Issues Encountered
- `native_diagnostics` initially failed because the `nesturbator_package_consumer` fixture emitter was missing from the fresh worktree build; building that target resolved it.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- The copy surface is complete and the installed-player route proves the report pair for capture and failure bundles with copied-byte equality and unchanged evidence.
- 17-03 can build hardening and docs on these surfaces; the copy action performs no network, upload, or screen capture.

## Self-Check: PASSED

- `src/macos-host/LFHostApplication.m`, `tests/installed-macos-host/run-native-diagnostics.sh`, and `tests/installed-macos-host/CMakeLists.txt` exist and are committed.
- Commits `fab7b55`, `1d32a54`, `d97628c` are ancestors of HEAD.
- `ctest -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$'` passed 3/3.
