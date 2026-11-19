---
phase: 03-a78-console-select
verified: 2026-11-19T22:29:57Z
status: passed
score: 7/7 must-haves verified
re_verification:
  previous_status: passed
  previous_score: 5/5
  gaps_closed: []
  gaps_remaining: []
  regressions: []
covered_files:
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-01-PLAN.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-02-PLAN.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-03-PLAN.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-04-PLAN.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-04-SUMMARY.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-REVIEW.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-SECURITY.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-SELECT-GATE.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-UI-REVIEW.md
  - .planning/workstreams/macos-player/phases/03-a78-console-select/03-VALIDATION.md
  - CMakeLists.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/CheckMuhtariSelectProbe.cmake
  - cmake/ExpectMuhtariOracleFailure.cmake
  - cmake/ExpectMuhtariPackage.cmake
  - cmake/ValidateMuhtariDocs.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/muhtari-profile.md
  - docs/native-macos-host.md
  - examples/muhtari/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check-macos-player.sh
  - scripts/check.sh
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - src/muhtari_adapter.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_pal.c
  - tests/installed-consumer/muhtari_save.c
  - tests/installed-consumer/muhtari_select_fixture.h
  - tests/installed-consumer/muhtari_select_oracle.h
  - tests/installed-consumer/muhtari_select_probe.c
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/muhtari_snapshot.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/run-native-open-retry.sh
covered_digest: "v4:sha256:90993c71240159af96a7741dc7e87ba02d175d8831e551773052c0143177cf8c"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
human_verification: []
---

# Phase 3: A78 Console Select Verification Report

**Phase Goal:** A macOS arm64 user can select the A78 console switch from the Game menu during active play, and an SDK consumer can drive the same switch through the normal `muhtari-ntsc-v1` profile.
**Verified:** 2026-11-19T22:29:57Z
**Status:** passed
**Re-verification:** Yes — stale-report refresh after the final Plan 04 summary and clean code review.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The existing `lf_input` layout advertises and accepts Select bit `0x00020000` only on normal API 7 NTSC, and source plus relocated installed consumers observe guest-visible high/low/high. | ✓ VERIFIED | `muhtari_logical_input_mask` drives both profile metadata and input validation; `make_core_input` maps the bit to `MUHTARI_SWITCH_SELECT`. The current source CTest log contains the source consumer’s `select-pin=high,low,high` marker, and the current relocated report contains the same exact marker bound to the installed consumer and the pinned source. See `build/check/Testing/Temporary/LastTest.log:1199` and `build/check/relocation-reports/relocate-libfuturo-relocate.Nd3hsa.txt:41`. The direct-core gate receipt records its pinned-source positive run and calibrated negative controls. |
| 2 | The native Game menu presents an accessible, shortcut-free Select action between Reset and Pause, routes it to a ready advancing session, disables it while paused or unavailable, and leaves native presentation to AppKit. | ✓ VERIFIED | `LFHostApplication.m` constructs a standard `NSMenuItem`, sets its accessibility label/role, empty shortcut and order, and validates readiness and pause before dispatch. The native retry runner requires the completed Select journey marker; the recorded native CTest and final relocated host report pass `native_open_retry`. PAL builds omit the item and the PAL menu assertion requires its absence. |
| 3 | One menu action asserts Select for one successful guest advance, then releases it; non-progress work preserves the pulse, repeats coalesce, held input cannot synthesize Select, and terminal stop or a fresh session clears it. | ✓ VERIFIED | `LFHostSession.m` keeps a synchronized pending flag, strips Select from held input, samples it with the serialized advance, clears it only after `LF_OK` with `actual_units == 1`, and clears it during stop. The final relocated host CTest log reports the independent high/low/high oracle, queued and in-flight coalescing, pause/zero-work/buffer preservation, terminal clear and fresh-session checks (`build/check/relocation-reports/host-artifacts/libfuturo-relocate.mIKNjH/ctest-log.txt:92`). |
| 4 | Existing buttons, directions and Reset remain covered; API 8, PAL, diagnostic and default-off paths do not expose or accept Select, using existing production dependencies. | ✓ VERIFIED | The final canonical CTest log reaches 90/90, and the required-result table contains 103 passed required rows. API 8 NTSC/PAL consumers assert absent mask bits, reject Select on loaded sessions and preserve earlier valid input; diagnostic/default-off controls remain wired into existing routes. No production dependency was added for this feature. |
| 5 | The player guidance explains Game > Select, availability, profile scope and generated-fixture evidence limits. | ✓ VERIFIED | `docs/native-macos-host.md` documents the menu action, no shortcut, active-play requirement, one-advance pulse, unsupported states and generated-fixture limits. `scripts/check-macos-player.sh --docs` and the SDK contract check are recorded as passing. |
| 6 | Before public exposure, the exact pinned Muhtari API 7 core and generated A78 guest prove high/low/high across successful full advances, and calibrated wrong-assertion and missing-release controls produce distinct ordinary mismatches. | ✓ VERIFIED | `03-SELECT-GATE.md` records the exact `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` source, discarded partial frame, full-frame oracle observations, 800/801 audio cadence, both ordinary mismatch controls and the pass marker before Plan 02. The direct probe was not rerun during this refresh by instruction. |
| 7 | The API 7 SDK guide, contract validator and example agree on the normal NTSC Select mask and narrower diagnostic/alternate-profile scope. | ✓ VERIFIED | `docs/muhtari-profile.md`, `cmake/ValidateMuhtariDocs.cmake` and `examples/muhtari/main.c` carry the same `0x3F3F3` normal-profile contract; Plan 03's recorded contract/example checks passed, and the final canonical log includes the passing `muhtari_example` case. |

**Score:** 7/7 truths verified (0 present, behavior-unverified)

### Decision Coverage

No trackable decisions in CONTEXT.md. The verification gate found zero trackable decisions (`honored: 0`, `total: 0`); status impact: none.

### Review and Security Evidence

The refreshed standard code review is clean across 20 scoped files (`03-REVIEW.md`, reviewed 2026-11-19T22:24:03Z). The phase security record is verified with zero open threats (`03-SECURITY.md`). The UI review records optional follow-up evidence improvements for a rendered menu capture, VoiceOver/keyboard observation, and a specifically injected menu/session replacement interleaving; these do not replace or contradict the phase plan's automated AppKit and session checks, and no manual UAT is required by the plan.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/installed-consumer/muhtari_select_fixture.h` | Project-owned generated A78 guest | ✓ VERIFIED | Substantive fixture generator is included by the direct-core probe, source consumer, relocated consumer and host test. |
| `tests/installed-consumer/muhtari_select_oracle.h` | Independent full-frame oracle | ✓ VERIFIED | Independent expected frames and mismatch diagnostics are included and invoked by the probe and consumer checks. |
| `tests/installed-consumer/muhtari_select_probe.c` | Pinned Muhtari direct-core probe | ✓ VERIFIED | Exercises partial and steady advances, reports observations and supports both negative controls. |
| `.planning/workstreams/macos-player/phases/03-a78-console-select/03-SELECT-GATE.md` | Exact pin, measured output and controls | ✓ VERIFIED | Records the pin, observed high/low/high, sample cadence, both expected mismatches and the pass marker. |
| `include/libfuturo/libfuturo.h` | Public Select bit in existing input layout | ✓ VERIFIED | Declares `LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT` as `0x00020000`; no structure field was added. |
| `src/muhtari_adapter.c` | Profile/configuration mask and guest mapping | ✓ VERIFIED | Uses one mask helper for discovery and validation and maps the accepted bit to the core switch. |
| `tests/installed-consumer/muhtari_session.c` | Source consumer guest proof | ✓ VERIFIED | Uses the public API, generated guest and independent oracle; the current CTest output contains its passing marker. |
| `tests/installed-consumer/relocate-consumer.sh` | Relocated installed consumer proof | ✓ VERIFIED | Copies the fixture/oracle, runs the moved consumer and requires the exact Select marker. |
| `tests/installed-consumer/muhtari_snapshot.c` | API 8 NTSC refusal | ✓ VERIFIED | Asserts Select is absent and rejected while prior valid input remains pending. |
| `tests/installed-consumer/muhtari_pal.c` | API 8 PAL refusal | ✓ VERIFIED | Asserts Select is absent and rejected while prior valid input remains pending. |
| `docs/muhtari-profile.md` | SDK Select contract and limits | ✓ VERIFIED | Documents the bit, normal API 7 NTSC scope and unsupported profiles. |
| `examples/muhtari/main.c` | Example mask aligned with API 7 NTSC | ✓ VERIFIED | Expects the current normal-profile mask while preserving the existing example sequence. |
| `src/macos-host/LFHostApplication.m` | Real AppKit menu command and availability | ✓ VERIFIED | Constructs, validates and dispatches the native item; its UI test seam checks label, role, order, shortcut and state. |
| `src/macos-host/LFHostSession.m` | Session-owned one-shot pulse lifecycle | ✓ VERIFIED | Serializes sampling and consumption; stop clears pending state. |
| `tests/installed-macos-host/LFHostInputTests.m` | Session behavior and guest output tests | ✓ VERIFIED | Contains multi-step generated-guest, pulse, pause, coalescing, non-progress, failure, stop and fresh-instance assertions. |
| `docs/native-macos-host.md` | Native player guidance | ✓ VERIFIED | Describes action, availability, profile and evidence limits; documentation assertions passed. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `CMakeLists.txt` | `tests/installed-consumer/muhtari_select_probe.c` | API 7-only test target | ✓ WIRED | `muhtari_select_probe` includes the probe and fixture/oracle headers and links directly to `muhtari::muhtari`; it is excluded from the default build and installation. |
| `tests/installed-consumer/muhtari_select_probe.c` | `muhtari_select_oracle.h` | Guest frame comparison | ✓ WIRED | Probe includes and calls the independent oracle for each steady frame. |
| `src/muhtari_adapter.c` | `include/libfuturo/libfuturo.h` | Input discovery, validation and core mapping | ✓ WIRED | Adapter includes and uses the public Select constant in its shared mask and `make_core_input`. |
| `tests/installed-consumer/CMakeLists.txt` | `tests/installed-consumer/muhtari_session.c` | Source and installed consumer target | ✓ WIRED | Existing source and relocated executable targets compile the consumer against LibFuturo; the relocation script moves and runs the installed artifact. |
| `tests/installed-consumer/muhtari_snapshot.c` | `include/libfuturo/libfuturo.h` | API 8 refusal | ✓ WIRED | Consumer submits the public Select bit and checks refusal and preservation. |
| `tests/installed-consumer/muhtari_pal.c` | `include/libfuturo/libfuturo.h` | API 8 PAL refusal | ✓ WIRED | Consumer submits the public Select bit and checks refusal and preservation. |
| `cmake/ValidateMuhtariDocs.cmake` | `docs/muhtari-profile.md` | SDK contract assertions | ✓ WIRED | Validator reads the guide and checks the mask and profile scope. |
| `src/macos-host/LFHostApplication.m` | `src/macos-host/LFHostSession.m` | AppKit action and readiness recheck | ✓ WIRED | Menu validation calls `canQueueConsoleSelectPulse`; `selectGame:` rechecks session identity/readiness and queues the session-owned pulse. |
| `src/macos-host/LFHostSession.m` | `include/libfuturo/libfuturo.h` | Serialized input submission | ✓ WIRED | Session uses the public Select bit and sends its sampled input through `lf_set_input` before `lf_advance`. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| `muhtari_adapter.c` / consumer | `lf_input.buttons` | Public caller → profile-aware mask → `MUHTARI_SWITCH_SELECT` at core input sampling | Yes; generated guest output is compared with independent literal frames | ✓ FLOWING |
| `LFHostSession.m` / host test | `latestButtons`, `_consoleSelectPulsePending` | AppKit action → session-owned flag → actual `lf_set_input`/`lf_advance` → returned guest frame | Yes; observer checks the generated guest’s frame oracle | ✓ FLOWING |
| `LFHostApplication.m` | `_selectMenuItem.isEnabled` | Current content/session readiness, scheduler and pause state | Yes; actual AppKit test checks enabled state and invokes the target/action | ✓ FLOWING |

### Behavioral Spot-Checks

No tests were launched during this refresh, per the task instruction. The following are existing recorded executions tied to the current source files and artifacts; source modification times precede the final canonical CTest log at 16:36 EST.

| Behavior | Command | Result | Status |
|---|---|---|---|
| Public source consumer sees the guest’s high/low/high Select sequence | `./scripts/check.sh` (recorded canonical run) | `muhtari_select_consumer` marker passed in `build/check/Testing/Temporary/LastTest.log:1199`; the implementation files predate the 16:36 final run. | ✓ PASS |
| Relocated installed consumer sees the same sequence | `./scripts/check.sh` (recorded canonical run) | Exact `muhtari-select-marker` is present in `build/check/relocation-reports/relocate-libfuturo-relocate.Nd3hsa.txt:41`, bound to the moved consumer; the final required-result table passed. | ✓ PASS |
| Session pulse, pause, non-progress, coalescing and terminal cleanup | `./scripts/check.sh` (recorded canonical run) | The final relocated host CTest log at `build/check/relocation-reports/host-artifacts/libfuturo-relocate.mIKNjH/ctest-log.txt:92` reports high/low/high, queued/in-flight coalescing, pause/zero/buffer preservation, terminal clear and a fresh session. | ✓ PASS |
| Actual Game menu action, accessibility and pause availability | `./scripts/check.sh` (recorded canonical run; native retry route) | `native_open_retry` passed in the final relocated host report. Its runner requires the completed AppKit action, asserted/released advances, disabled paused state, rejected direct dispatch and resumed release before success. | ✓ PASS |
| PAL menu has no Select item | `./scripts/check-macos-player-pal.sh --tests '^host_pal_view$'` (recorded in 03-04-SUMMARY.md) | PAL product compiles without the item and the test assertion requires it to be absent. | ✓ PASS |
| Player documentation | `./scripts/check-macos-player.sh --docs` (recorded run) | Native guide assertions passed. | ✓ PASS |
| Canonical regressions and required evidence | `./scripts/check.sh` (recorded canonical run) | 90/90 CTests and 103/103 required results passed; saved CTest output ends at 90/90 and the required-result table has 103 passing required rows. | ✓ PASS |

### Probe Execution

| Probe | Command | Result | Status |
|---|---|---|---|
| Pinned direct-core Select gate | `cmake --build build/macos-player-sdk --target check_muhtari_select_probe --parallel 2` | Not rerun in this verification because the task explicitly prohibited additional tests. The existing `03-SELECT-GATE.md` records the positive run and both calibrated negative controls; later current-source source/installed consumer logs independently show high/low/high. | SKIPPED — task restriction |

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---:|---|---|
| `tests/installed-consumer/muhtari_session.c` | INPUT-02, ADAPT-01, VERIFY-02 | Yes | 0 | No | Behavioral/value | Pass; independent guest-frame oracle, exact profile and refusal assertions. |
| `tests/installed-consumer/muhtari_snapshot.c`, `muhtari_pal.c` | REG-01 | Yes | 0 | No | Behavioral/value | Pass; unsupported bit refusal and prior-input continuation are asserted on loaded instances. |
| `tests/installed-macos-host/LFHostInputTests.m` | HOST-04, VERIFY-03 | Yes | 0 | No | Multi-step behavioral | Pass; guest frames and lifecycle transitions are asserted. The injected zero-work/buffer cases use the private owner-queue test seam to exercise the call-level pending state; the production timer treats a failed advance as terminal and clears on stop, which is separately exercised. No production retry behavior is claimed. |
| `tests/installed-macos-host/run-native-open-retry.sh` and AppKit test flow | HOST-03, VERIFY-03 | Yes | 0 | No | Multi-step behavioral | Pass; runner requires the actual target/action journey marker and the current CTest log records success. |

No requirement-linked tests were disabled. The fixture generator and oracle keep expected frame values independent; the consumer tests compare actual guest output instead of generating expected values from the system under test. A stale-action race between menu validation and session replacement is guarded in code by session identity/readiness rechecks and the synchronized stop state, but that exact interleaving was not separately injected by the tests.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| INPUT-02 | 03-02 | Advertise and accept Select bit only on normal API 7 NTSC | ✓ SATISFIED | Shared profile/configuration mask, source and relocated consumer markers, refusal tests. |
| ADAPT-01 | 03-02 | Map Select to `MUHTARI_SWITCH_SELECT` at guest sampling | ✓ SATISFIED | Adapter mapping and guest-visible independent high/low/high sequence. |
| HOST-03 | 03-04 | Accessible shortcut-free Game > Select, available only in a ready advancing supported session | ✓ SATISFIED | AppKit menu construction/validation/dispatch plus recorded native journey and PAL absence assertion. |
| HOST-04 | 03-04 | One successful-advance pulse with safe preservation and cleanup | ✓ SATISFIED | Serialized session code and recorded multi-step `host_input_session` evidence. |
| VERIFY-02 | 03-01, 03-02 | Generated fixture and independent guest oracle through direct, source and installed routes | ✓ SATISFIED | Gate receipt, current source CTest marker and relocated installed report marker. |
| VERIFY-03 | 03-04 | Automated real menu and pulse/lifecycle checks | ✓ SATISFIED | Native retry and host input-session tests are wired and recorded passing. |
| REG-01 | 03-02, 03-03, 03-04 | Existing controls and unsupported profiles remain unchanged without new production dependencies | ✓ SATISFIED | Existing focused and canonical routes passed; public mask paths and build wiring inspected. |
| DOC-02 | 03-03, 03-04 | User guidance matches supported action/profile and evidence scope | ✓ SATISFIED | SDK and player documentation plus recorded contract checks. |

All eight requirements mapped to Phase 3 are represented by the four plans. No orphaned or later-phase-deferred requirements were found; the workstream roadmap contains no later phase to which any gap could be deferred. ROADMAP.md marks Phase 3 complete, while STATE.md still says `executing` and `current_plan: 1` despite all four plans being complete. That bookkeeping reconciliation belongs to the phase-closing orchestrator and does not change the implementation verdict.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None found in the phase implementation/evidence files scanned for debt markers, placeholders or empty implementations. | — | No stub or untracked debt marker detected. |

### Human Verification Required

None. The phase plan assigns no manual UAT; the specified menu properties, action dispatch, session transitions and generated guest output have automated evidence.

### Gaps Summary

No implementation or requirement gaps were found. The pinned-core probe was not rerun during this refresh because the task prohibited additional tests; its measured gate receipt is retained, and the final current-source canonical run separately proves the public source and relocated installed guest sequence. The current review is clean and security verification reports zero open threats. No manual UAT is needed. The only remaining bookkeeping discrepancy is STATE.md's stale executing/current-plan fields; the phase-closing orchestrator should reconcile them.

---

_Verified: 2026-11-19T22:29:57Z_  
_Verifier: the agent (gsd-verifier)_
