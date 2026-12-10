---
phase: 16-failure-path-evidence-capture
plan: 02
subsystem: diagnostics
tags: [macos-host, diagnostics, failure-evidence, open-failure, witness-ring, verifier]

# Dependency graph
requires:
  - phase: 16
    plan: 01
    provides: failure-kind bundle writer (initWithFailureRootURL/finalizeFailureWithEvents) and kind-branched verifier
  - phase: 15
    provides: v1.5 capture writer, manifest, and stdlib bundle verifier
provides:
  - LFHostFailureStageForOpenError mapping session codes to content-read, profile-rejection, and session-create
  - LFHostSession isOpened and attemptedProfileIdentity accessors and early digest retention
  - app-side bounded last-32 failure event witness ring and recordOpenFailure: called before the open alert
  - Show Diagnostics alert action that reveals the recorded failure bundle
  - three installed-player failed-open journeys (content-read, profile-rejection, session-create)
affects: [16-03, phase-17]

# Actuals (#2632) — same estimateTokens scale (chars/4 over the realized diff).
actuals:
  tokens: 8736
  tasks: 3
  commits: 3

plan_head_before: f3fc9b44cdc3a67c4c758516315ee6f5d2373252
plan_head_after: ce5bfc9e3e15f958a60c369388552cedde5de011

tech-stack:
  added: []
  patterns:
    - "Bounded per-open witness ring recorded only for session-independent open failures"
    - "Stage mapping from existing LFHostSessionErrorCode, with core status distinguishing load-vs-create"
    - "Failure record written before the alert; evidence survives dismissal; reveal offered as a second action"

key-files:
  created: []
  modified:
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Digest retention moved directly after each successful read, so a profile rejection carries the content facts it reached while a read failure leaves them nil"
  - "The witness ring is cleared at the start of every open and reset on success; only a failed open writes a record, so D-08 excludes Advance/Scheduler/PlaybackStopped"
  - "Under test builds the failure writer is skipped unless an explicit test diagnostics root is set, so unrelated native journeys never write into Application Support"
  - "The failure alert gains Show Diagnostics only when a bundle URL exists; generic journeys without a test root keep one Dismiss Error button"
  - "session-create cleanup is asserted through the existing created/destroyed counters, not an instance-destroyed ring event (not in the failure vocabulary)"

requirements-completed: [FAIL-01]

coverage:
  - id: D1
    description: "A real content-read failure writes one bounded failure bundle before the alert, session-independent, no opened session"
    requirement: FAIL-01
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (failure-content-read journey)"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/diagnostics_evidence.py#verify_bundle (kind=failure)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Profile-rejection and session-create failures each record the named stage, raw code, core status, and digest-only content; session-create cleans up its core"
    requirement: FAIL-01
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (failure-profile-rejection, failure-session-create journeys)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The open-failure alert offers Show Diagnostics that reveals the bundle; existing journeys keep a single Dismiss Error button"
    requirement: FAIL-01
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (failure-stage alert two-button assertion and reveal recorder)"
        status: pass
    human_judgment: false
  - id: D4
    description: "The v1.5 capture journeys still pass and the twelve-journey timeout is measured"
    requirement: FAIL-01
    verification:
      - kind: integration
        ref: "ctest -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$'"
        status: pass
    human_judgment: false

duration: 11 min
completed: 2026-12-10
status: complete
---

# Phase 16 Plan 02: Failure-Path Evidence Capture Summary

**Real content-read, profile-rejection, and session-create open failures each write a verifier-accepted, session-independent failure bundle before the alert, with a bounded last-32 event witness, an attempted profile, digest-only content, and a Show Diagnostics reveal action.**

## Performance

- **Duration:** 11 min
- **Started:** 2026-12-10T04:58:42Z
- **Completed:** 2026-12-10T05:09:45Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments

- Exported `LFHostFailureStageForOpenError(NSError *)`: Reader/ContentTooLarge/ContentExtent/ContentChanged/ContentAllocation → `content-read`; Profile/UnsupportedCGB/Load-without-core-status → `profile-rejection`; Create/OutputAllocation/Load-with-core-status → `session-create`; nil for Advance/Scheduler/PlaybackStopped/InvalidRequest/unknown.
- Added `LFHostSession.isOpened` and `attemptedProfileIdentity` (real `lf_profile` identity, else the selected-kind token, else `auto`; never a path, bounded).
- Moved the one-time digest retention to immediately after each successful read, before profile-kind or match rejection, so a rejection keeps the content facts it reached and a read failure leaves them nil.
- Added a bounded last-32 failure event witness ring in the app, cleared per open attempt; the app installs it (production always, test builds only for the three failure modes) and records `open-requested`, session-lifecycle names, and `open-failed`.
- Added `recordOpenFailure:error:`, called before `showOpenError:` on non-playback open failures, writing the Plan 01 failure bundle with stage, error chain, attempted profile, and digest-only content; it writes nothing (and clears the ring) when the stage maps to nil (D-08) or when a test build has no explicit diagnostics root.
- Added the `Show Diagnostics` second alert button that reveals the recorded bundle via the existing reveal path.
- Added installed-player `failure-content-read`, `failure-profile-rejection`, and `failure-session-create` journeys with per-mode content fixtures and independent content sentinels, and updated the native diagnostics timeout from the measured run.

## Task Commits

Each task was committed atomically:

1. **Task 1: Trace one real content-read failure** - `d8a1a66` (feat)
2. **Task 2: Cover profile-rejection and session-create** - `745c3ac` (test)
3. **Task 3: Regress capture journeys and record measured timeout** - `ce5bfc9` (chore)

**Plan metadata:** this SUMMARY commit.

## Files Created/Modified

- `src/macos-host/LFHost.h` - `LFHostFailureStageForOpenError` declaration, `isOpened`, `attemptedProfileIdentity`.
- `src/macos-host/LFHostSession.m` - stage mapper, `isOpened`/`attemptedProfileIdentity` getters, early digest retention.
- `src/macos-host/LFHostApplication.m` - failure witness ring, `recordOpenFailure:error:`, witness install/clear hooks, `Show Diagnostics` action, three failure-mode driver paths and CLI values.
- `tests/installed-macos-host/run-native-diagnostics.sh` - content-path launch parameter, optional verifier sentinel, failure fixtures, three failure journeys and shape assertions.
- `tests/installed-macos-host/CMakeLists.txt` - measured twelve-journey timeout comment and `TIMEOUT 480`.

## Decisions Made

- Stage distinction for `LFHostSessionErrorLoad` is made by the presence of `LFHostSessionCoreStatusKey`, matching the existing refusal-vs-create classification.
- Content-read failures leave the digest nil (read did not complete), so no `content` object is written; profile-rejection and session-create read succeeded, so the digest-only `content` object is written.
- The failure writer is skipped in test builds without a diagnostics root so the existing negative journeys do not write into the user's Application Support tree; production always records.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Verified against a fresh worktree build and built the missing fixture emitter**
- **Found during:** Task 1 verification
- **Issue:** The worktree had no `build/macos-player-nes`; the shared build at the main checkout targets that tree. The Nesturbator fixture emitter that `native_diagnostics` launches was also absent from the fresh build.
- **Fix:** Configured `tests/installed-macos-host` into the worktree build dir against the existing installed prefix and fixtures, then built `nesturbator_package_consumer` into `build/macos-player-nes/nesturbator-fixture-emitter/` with the same prefix.
- **Files modified:** none (build output only; ignored).
- **Verification:** `cmake --build build/macos-player-nes --parallel 2` succeeded; `ctest -R '^native_diagnostics$'` passed in 14.42 s.
- **Committed in:** n/a (verification setup).

### Task-structure note

**2. [Deviation - Task decomposition] Three-mode scaffolding landed with Task 1**
- **Found during:** Task 1
- **Issue:** The Task 2 enum values, CLI parsing, driver cases, Show Diagnostics action, and witness-observer install sit in the same contiguous regions already edited for content-read; splitting them would touch identical hunks twice.
- **Fix:** Authored all three mode scaffolds together in Task 1's commit; the Task 2 commit carries the fixtures and the two additional journeys. Behavior is correct and each mode is exercised by its own journey.
- **Files modified:** `src/macos-host/LFHostApplication.m`, `src/macos-host/LFHost.h`, `src/macos-host/LFHostSession.m`
- **Verification:** All three failure journeys pass in `native_diagnostics`.
- **Committed in:** `d8a1a66`, `745c3ac`

---

**Total deviations:** 1 auto-fixed (1 blocking verification setup), 1 task-structure note.
**Impact on plan:** No scope creep, no dependency, no schema change. All acceptance behavior is exercised at the installed-player boundary.

## Issues Encountered

None affecting the outcome.

## User Setup Required

None - no external service configuration required.

## Threat Surface Scan

No new network, upload, screen-capture, or trust-boundary surface. The failure record carries bounded identity, a SHA-256 digest, and a byte count only; the independent verifier re-scans every failure bundle. The `Show Diagnostics` reveal uses the existing private-folder reveal path already in the plan's threat model (T-16-04/T-16-05).

## Next Phase Readiness

- FAIL-01's user-visible capture behavior is wired and proven at the installed-player boundary; the orchestrator's post-merge pass settles the shared FAIL-01 completion once both Phase 16 plans land.

## Self-Check

Verification commands and results:

- `cmake --build build/macos-player-nes --parallel 2` -> success.
- `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` -> Passed (content-read, 12.33 s).
- `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics|host_diagnostics)$' --output-on-failure` -> 2/2 passed (native 13.92 s).
- `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` -> 3/3 passed (native 14.42 s, host 0.03 s, evidence contract 0.17 s).
- `awk ... | grep -c 'measured wall time'` -> 1; `... | grep -c 'twelve journeys'` -> 1.
- `git log --oneline f3fc9b4..HEAD` -> three task commits (`d8a1a66`, `745c3ac`, `ce5bfc9`).

## Self-Check: PASSED
