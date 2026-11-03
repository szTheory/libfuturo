---
phase: 07-silent-interactive-host
verified: 2026-11-03T20:19:02Z
status: passed
score: 27/27 must-haves verified
covered_files:
  - .planning/REQUIREMENTS.md
  - .planning/phases/07-silent-interactive-host/07-01-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-01-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-02-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-02-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-03-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-03-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-04-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-04-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-05-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-05-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-06-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-06-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-07-PLAN.md
  - .planning/phases/07-silent-interactive-host/07-07-SUMMARY.md
  - .planning/phases/07-silent-interactive-host/07-CONTEXT.md
  - .planning/phases/07-silent-interactive-host/07-REVIEW-DISPOSITION.md
  - .planning/phases/07-silent-interactive-host/07-REVIEW.md
  - .planning/phases/07-silent-interactive-host/07-SECURITY.md
  - .planning/phases/07-silent-interactive-host/07-UAT.md
  - .planning/phases/07-silent-interactive-host/07-UI-REVIEW.md
  - .planning/phases/07-silent-interactive-host/07-VALIDATION.md
  - CMakeLists.txt
  - build/check/ctest-inventory.json
  - build/check/ctest-output.log
  - build/check/ctest-process-facts.txt
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.1oNMlS/ctest-inventory.json
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.1oNMlS/ctest-junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.1oNMlS/ctest-log.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.1oNMlS/ctest-process-facts.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.1oNMlS/package-resolution.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.TcmYw6/ctest-inventory.json
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.TcmYw6/ctest-junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.TcmYw6/ctest-log.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.TcmYw6/ctest-process-facts.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.TcmYw6/package-resolution.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.1oNMlS.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.TcmYw6.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.Y5B4TW.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.cLkc3G.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/development.md
  - docs/native-macos-host.md
  - scripts/check.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFAudioBufferPool.c
  - tests/installed-macos-host/LFAudioBufferPool.h
  - tests/installed-macos-host/LFAudioOutput.h
  - tests/installed-macos-host/LFAudioOutput.m
  - tests/installed-macos-host/LFContentReader.h
  - tests/installed-macos-host/LFContentReader.m
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFDisplayAdapter.h
  - tests/installed-macos-host/LFDisplayAdapter.m
  - tests/installed-macos-host/LFDisplayTests.m
  - tests/installed-macos-host/LFHost.h
  - tests/installed-macos-host/LFHostAudioTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/LFInputState.h
  - tests/installed-macos-host/LFInputState.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/native-smoke-cleanup.sh
  - tests/installed-macos-host/native-smoke-supervisor.m
  - tests/installed-macos-host/run-native-lifecycle.sh
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/run-native-smoke.sh
  - tests/installed-macos-host/test-native-smoke-cleanup.sh
covered_digest: "v4:sha256:e4c2df0b6366c881639efad14105ba6c1be1124a567b86ce8f483cb5aff6bcc9"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 14
  total: 14
  not_honored: []
---

# Phase 7: Silent Interactive Host Verification Report

**Phase Goal:** The maintainer can launch a separate macOS host from a relocated package, try a locally supplied A78 accepted by the selected Muhtari profile without audio, and control it with the keyboard. The generated diagnostic remains the automated fixture; trying a separate title is optional and does not gate completion.

**Verified:** 2026-11-03T20:19:02Z
**Status:** passed
**Verification mode:** Initial contract pass. Step 0 found no prior structured gaps; the earlier human-needed report is superseded by the completed 07-UAT evidence.

## Goal Achievement

### Observable Truths

The five roadmap success criteria are covered by the plan truths below: relocated-package launch (1–2), caller content (5–7), production display (15–17, 23–26), keyboard control (8–10), and responsive pacing/cleanup (3–4, 11–14, 18–20, 27).

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A native window loads the generated A78 through the default Muhtari public API from moved installed artifacts and presents startup and steady frames. | ✓ VERIFIED | Current relocated report identifies all three packages as relocated, records blocked checkout/build/staging paths, and carries native-window, presentation, and close markers. |
| 2 | Objective-C and Apple frameworks stay in the separate consumer while the root SDK remains C-only with its existing public contract. | ✓ VERIFIED | Root CMake declares LANGUAGES C; the separate consumer declares C and OBJC, imports the moved package, and links AppKit only on consumer targets. |
| 3 | The first positive advance is immediate, submits one work unit with 801 PCM samples available and produces the 54-sample partial interval; steady deadlines use 39375000/656711. | ✓ VERIFIED | LFHostSession implements immediate startup, one work unit, checked integer rational deadlines and 801-sample scratch. Saved host_tracer and host_timing results pass their independent startup, deadline, capacity, overlap and no-catch-up assertions. |
| 4 | Phase 7's launch flow completed through ordered asynchronous destruction without opening an audio device. | ✓ VERIFIED | The Phase 7 UAT current run used source commit `4a1a12a`, before Phase 8's `cb4f3dd` audio integration. Its preserved relocated report `1oNMlS` passed the native smoke and 11 host CTests with no audio test/marker; the Phase 7 source has no AVAudioOutput integration. The current Phase 8 default launch is audio-enabled, as recorded separately in the latest run. |
| 5 | The AppKit Open panel and --content route share a bounded reader and load only the default Muhtari profile. | ✓ VERIFIED | Both entry paths call the same session open route; LFHostSession queries and creates muhtari-ntsc-v1, and LFContentReader bounds and reads the selected regular file. Saved host_content, native_open_retry and tracer results pass. |
| 6 | Invalid, unreadable, truncated, non-regular, empty and over-limit content follows generic ordered cleanup and leaves an idle host that can retry. | ✓ VERIFIED | The reader validates metadata before allocation and uses same-descriptor checks; session failure completes stop/destroy/free before the native error. Saved content and native retry tests pass. |
| 7 | Canceling an initial picker creates no session, and successful loading releases caller-owned bytes after the core copies them. | ✓ VERIFIED | The AppKit retry driver observes picker cancellation with no create/load, and observes content release after lf_load; its saved marker reports cancel=idle and successful retry. |
| 8 | Arrow/Space and W/A/S/D/F control both ports through native responders, with an accessible visible legend. | ✓ VERIFIED | LFInputState maps all ten controls, consumes game-view keys, and main.m exposes the labeled legend/help. Saved host_input and native-window results pass all mappings. |
| 9 | First-responder, key-window and app deactivation clear held keys before the next guest sample. | ✓ VERIFIED | The view and AppKit notification handlers clear LFInputState; saved host_input and host_input_session evidence passes all three focus-loss routes. |
| 10 | The latest logical mask is sampled immediately before lf_set_input and one serialized lf_advance; short taps may be missed. | ✓ VERIFIED | LFHostSession synchronizes and samples the current mask on the owner queue before the adjacent public calls; saved real-core barrier/input-oracle tests pass. |
| 11 | Immediate startup is followed by absolute monotonic deadlines derived from exactly 39375000/656711. | ✓ VERIFIED | The production scheduler derives checked integer deadlines from one monotonic origin; saved host_timing evidence passes equality, adjacent-boundary and long-ordinal checks. |
| 12 | Slow calls and repeated timer deliveries do not create catch-up bursts, multiple frames per call, or overlapping calls. | ✓ VERIFIED | The scheduler skips expired deadlines and reserves at most one call. Saved host_timing and host_tracer results pass overload, duplicate-delivery and max-in-flight checks, including a detected catch-up control. |
| 13 | Stop and call reservation share a linearization point; pre-stop reserved work drains and unreserved post-stop work cannot begin. | ✓ VERIFIED | reserveCoreCall and stopWithCompletion synchronize the running/stopping state; saved host_timing and native_lifecycle tests pass both orderings and destroy-once checks. |
| 14 | AppKit remains responsive during guest work and delayed shutdown; bounded cancellation of a hung synchronous core call is not promised. | ✓ VERIFIED | The native lifecycle tests record main-thread sentinels while guest work is blocked. Code and guide explicitly retain the trusted in-process/hung-call limit. |
| 15 | Raw 320×242 INDEX8 snapshots remain unchanged while a separate immutable surface carries mapped RGBA pixels. | ✓ VERIFIED | LFHostSession copies raw frames and LFDisplayAdapter builds an independent immutable RGBA surface. Saved host_display evidence passes raw-preservation and RGB controls. |
| 16 | The display adapter uses the exact pinned warm NTSC palette with complete source and license notices. | ✓ VERIFIED | LFDisplayAdapter identifies the Muhtari source pin; MUHTARI-PALETTE-NOTICES.md contains the required MIT/BSD-3-Clause notices and maintenance ownership. |
| 17 | The production view displays literal startup colors and geometry with nearest scaling, 320:242 fit and letterboxing. | ✓ VERIFIED | UAT test 25 records capture from the attached production LFHostView after presentation, including literal RGBA (58,43,0,255) at (64,224), upright orientation, actual video-layer fit and nearest-pixel replication. |
| 18 | Slow main-thread presentation retains only the latest immutable frame with at most one invalidation and cannot race guest-buffer reuse. | ✓ VERIFIED | The session owns a one-slot latest-frame mailbox and immutable snapshots; saved host_display tests pass latest-only, one-invalidation and retained-snapshot assertions. |
| 19 | The canonical local command requires relocated native launch, content/retry, input, timing, lifecycle and display evidence. | ✓ VERIFIED | Root `installed_macos_host` is required; the latest host report lists 12 registered/executed CTests, including the later Phase 8 audio test, and carries the production-view marker. The latest root identity records all 35 required rows as passed. |
| 20 | Missing registration/evidence, wrong identities, disabled/skipped/cancelled tests, nonzero children and unexpected unsupported results fail closed. | ✓ VERIFIED | CheckMacOSHostEvidence validates current inventories, hashes, markers, status and process facts. Saved required_result_controls and UAT evidence confirm the calibrated negative controls reject bad reports. |
| 21 | Public host instructions document the actual moved-package launch, content bounds, keys, timing, silent PCM, palette and shutdown limits. | ✓ VERIFIED | docs/native-macos-host.md matches the consumer parser and session; docs/development.md links the guide. |
| 22 | Phase records preserve the ten intentionally unresolved spec-less assumptions and three prohibited broad claims. | ✓ VERIFIED | UAT tests 21–24 explicitly retain those scope decisions; 07-VALIDATION.md keeps the assumptions and prohibitions visible without extending the contract. |
| 23 | The deterministic port-0 fire input is enabled only in the private production-view smoke mode. | ✓ VERIFIED | main.m requires explicit bounded test arguments for the private mode; normal interactive sessions initialize from the released keyboard mask. |
| 24 | The first completed production LFHostView presentation matches the independent literal diagnostic startup raster. | ✓ VERIFIED | UAT test 25 and the digest-bound relocated CTest log record the complete backing capture and the production-view marker. |
| 25 | Captured production pixels and the actual video-layer frame establish upright 320:242 fit, centered letterboxing and nearest scaling. | ✓ VERIFIED | The saved production-view observation reports scale 2, bounds 656×480 points, backing 1312×960, and a 960×726 video frame at (176,117); the independent geometry comparator passes. |
| 26 | RGB/geometry mutations and missing production-view evidence are rejected by the same comparators and evidence validator that accept a normal run. | ✓ VERIFIED | UAT test 25 records detected RGB and geometry corruption plus missing/changed-marker rejection controls in the required-result path. |
| 27 | Canonical acceptance binds the production-view marker, owned-child completion and relocated source/artifact evidence. | ✓ VERIFIED | Latest host report `TcmYw6` and its digest-bound CTest log include the dedicated production-view marker, audio marker, child exit facts, package resolution, and installed archive/executable hashes. |

**Score:** 27/27 truths verified (0 present, behavior-unverified).

### Required Artifacts

The GSD artifact query passed 21/21 declared artifacts. I inspected the production paths for substance and manually traced the wiring because descriptive plan from-labels are not valid file paths for the helper.

| Plan | Artifacts checked at existence, substance and wiring levels | Status | Details |
|---|---|---|---|
| 07-01 | tests/installed-macos-host/CMakeLists.txt; main.m; LFHostSession.m; LFHostTests.m | ✓ VERIFIED | Separate C/OBJC consumer imports the moved targets; the root required test invokes the relocated route; main delegates core calls to LFHostSession. |
| 07-02 | LFContentReader.m; LFContentTests.m | ✓ VERIFIED | Substantive same-descriptor bounded reader is called by the shared session path and exercised by the installed host suite. |
| 07-03 | LFInputState.m; LFInputTests.m | ✓ VERIFIED | Native responder and focus callbacks call the fixed map; input state publishes to the session and tests exercise the responders. |
| 07-04 | LFHostTimingTests.m; LFHostSession.m | ✓ VERIFIED | Production scheduler and stop coordinator are exercised by timing and lifecycle checks. |
| 07-05 | LFDisplayAdapter.m; LFDisplayTests.m; MUHTARI-PALETTE-NOTICES.md | ✓ VERIFIED | The adapter maps real raw frames to a separate surface; the view consumes it; notices travel with the copied table. |
| 07-06 | CheckMacOSHostEvidence.cmake; docs/native-macos-host.md; 07-VALIDATION.md | ✓ VERIFIED | Validator is called by required-result validation; docs match source; coverage records the real CTest route and limits. |
| 07-07 | main.m; run-native-smoke.sh; relocate-consumer.sh; CheckMacOSHostEvidence.cmake; 07-UAT.md | ✓ VERIFIED | The private capture is wired through the actual production view and required marker/log validation; UAT records the current successful observation. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Separate consumer CMake | libfuturo::libfuturo | NO_DEFAULT_PATH moved-prefix find_package and imported-path assertions | ✓ WIRED | Package config, public headers and imported archives are asserted below the relocated prefix. |
| Root CMake / scripts/check.sh | relocate-consumer.sh --macos-host | required installed_macos_host CTest | ✓ WIRED | Root CTest calls the host mode and the canonical marker inventory requires it. |
| AppKit Open panel and --content parser | LFHostSession.openContentAtPath | shared beginOpenContentAtPath route | ✓ WIRED | Both entry paths converge before invoking the same LFContentReader. |
| LFHostSession.openContentAtPath | LFContentReader.readAtPath | profile max-content bound and one descriptor read | ✓ WIRED | The session queries only muhtari-ntsc-v1 before passing the selected limit to the reader. |
| Failed session load | native error and idle retry | stop completion after destroy/free | ✓ WIRED | Generic error presentation occurs after teardown; the valid generated fixture can then be opened. |
| LFHostView keyDown/keyUp and focus notifications | LFInputState | fixed mapping and clear-all | ✓ WIRED | Native key responders and view/window/app resignation update the same state. |
| LFHostSession input snapshot | lf_set_input then lf_advance | synchronized latest mask on owner queue | ✓ WIRED | The current mask is sampled immediately before the adjacent public calls. |
| LFHostSession immutable frame | LFDisplayAdapter and LFHostView | INDEX8 snapshot to RGBA surface to video layer | ✓ WIRED | The production view renders the session frame; actual-view pixel evidence passes. |
| Timer callback and stop | core-call reservation and destroy/free | synchronized reserve/stop state on serialized owner | ✓ WIRED | Tests cover stop-before-reserve and reservation-before-stop; teardown follows return. |
| scripts/check.sh | ValidateRequiredResults and CheckMacOSHostEvidence | fresh host report plus inventory/JUnit/log/process hashes | ✓ WIRED | The host result remains separate from headless consumer evidence. |
| LFHostView presentation completion | production pixel/geometry oracle | private bounded smoke mode and required marker | ✓ WIRED | Actual view-owned layer capture completes before the marker is emitted and accepted. |

The GSD key-link helper rejected descriptive from-labels such as “timer callback” because they are not paths. Manual traces above resolve those links to the actual source and consumer.

### Data-Flow Trace (Level 4)

| Rendered or delivered value | Source | Flow | Status |
|---|---|---|---|
| Displayed raster | Installed Muhtari lf_advance writes bounded INDEX8 output | Session copies an immutable raw frame; adapter maps it to an immutable RGBA surface; LFHostView passes its CGImage to the attached video layer | ✓ FLOWING |
| Caller content | AppKit-selected URL or --content path | Shared session route → bounded regular-file reader → NSData → default-profile lf_load | ✓ FLOWING |
| Guest input | Native key events and focus state | LFInputState latest mask → synchronized session field → lf_set_input immediately before lf_advance | ✓ FLOWING |
| PCM scratch and optional output | Muhtari lf_advance output into the host-owned buffer | Phase 7 discarded samples; the current Phase 8 session schedules samples through LFAudioOutput when normal interactive output is enabled | ✓ FLOWING |

### Behavioral Spot-Checks

The maintainer ran the canonical command through the authorized unsandboxed local route for this refresh. The current identity-bound output and UAT were inspected here; this report does not claim a second test execution by the verifier.

| Behavior | Saved command/evidence | Recorded result |
|---|---|---|
| Root canonical command | `./scripts/check.sh`; `build/check/verification-identity.txt`; run `libfuturo-relocate.Y5B4TW` | Exit 0 on local macOS 26.6.2 arm64; 30/30 root CTests passed in 148.84 seconds and all 35 required result rows passed. The top-level `installed_macos_host` CTest took 51.87 seconds. |
| Relocated native host | `host-artifacts/libfuturo-relocate.TcmYw6/ctest-junit.xml`, `ctest-log.txt`, and `ctest-process-facts.txt` | 12/12 CTests passed in 19.67 seconds; child exit 0, no signal/timeout; package resolution and configure/build/run denied-path stages passed. The report includes a later Phase 8 audio test and live system-output marker. |
| Production view pixels | UAT test 25 and the latest digest-bound host report/log | Literal startup RGBA, actual fit/letterbox, nearest filtering, RGB/geometry controls, and dedicated production-view marker passed. |
| Content, keyboard, timing and lifecycle | Latest relocated host log and report markers | `host_content`, `host_input`, `host_input_session`, `host_timing`, `native_open_retry`, and `native_lifecycle` passed. |

The latest identity records source commit `0df5978fbe0159b91c1ad9b5c909da811cea73c4`, a dirty worktree, Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3`, and Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`. The current production-view marker and system-output marker both passed; `dataPlayedBack=1` is framework evidence, not proof that sound reached a listener. This is local macOS arm64 evidence, not a clean-tree, hosted-CI, physical-audibility, hardware-accuracy, or arbitrary-core qualification. The Phase 7 no-audio acceptance is established by the earlier pre-Phase-8 UAT run and its saved report; the current default includes Phase 8 audio.

### Probe Execution

No Phase 07 plan or summary declares a probe script. The repository-level scripts/probe-ctest-cancellation.sh and scripts/probe-process-tree-cleanup.sh are not under the phase probe convention and were not run. The recorded canonical CTest includes the process-tree cleanup check.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-01 | 07-01, 07-06, 07-07 | Separate macOS host resolves the relocated installed package only. | ✓ SATISFIED | Host package-resolution report and blocked-path configure/build/run stages. |
| HOST-02 | 07-01, 07-02, 07-06 | Caller A78 path uses only muhtari-ntsc-v1; automated acceptance uses the generated diagnostic. | ✓ SATISFIED | Shared bounded path, default-profile checks, content matrix, native retry and generated fixture. Separate-title try is optional. |
| HOST-03 | 07-01, 07-05, 07-06, 07-07 | 320×242 INDEX8 output maps to documented deterministic palette while preserving raw indices. | ✓ SATISFIED | Independent raw/RGB tests plus current production LFHostView pixel/geometry capture. |
| HOST-04 | 07-03, 07-06 | Keyboard maps every selected logical joystick control at advance-start sampling. | ✓ SATISFIED | Ten mappings, focus clearing, real-core barrier and independent raw-frame assertions. |
| HOST-06 | 07-01, 07-03, 07-04, 07-05, 07-06, 07-07 | Responsive event handling, one frame per advance, exact cadence and ordered close. | ✓ SATISFIED | host_tracer, host_input_session, host_timing and native_lifecycle saved results. |
| HOST-07 | 07-01, 07-02, 07-04, 07-06, 07-07 | Ordered shutdown and invalid-content cleanup. | ✓ SATISFIED | Native close/quit/error lifecycle, picker cancel, content failures and retry markers. |

HOST-05 audio output is assigned to Phase 8. Phase 7's accepted delivery discarded bounded PCM scratch and opened no audio device; Phase 8 subsequently extended the normal path with audio. The current audio marker confirms framework playback completion and output-node format only; it does not prove physical audibility. The known Phase 8 metadata-guard issue remains a non-blocking integration warning: the host checks PCM capacity but does not fully validate encoding/layout/rate/channels against Muhtari advance metadata before interpreting samples as native-endian S16 mono 48 kHz. This is outside Phase 7's six requirements and is retained as integration debt, not counted as a Phase 7 failure.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts. The decision-coverage check found 14/14 honored and none missing.

### Test Quality Audit

| Test file / target | Linked requirements | Saved active tests | Disabled | Circular expected values | Assertion level | Verdict |
|---|---|---:|---:|---:|---|---|
| LFHostTests.m / host_tracer | HOST-01, HOST-02, HOST-06 | 1 | 0 | 0 | behavioral and value | ✓ PASS |
| LFContentTests.m / host_content | HOST-02, HOST-07 | 1 | 0 | 0 | boundary and ownership behavior | ✓ PASS |
| LFInputTests.m / host_input | HOST-04 | 1 | 0 | 0 | native responder behavior | ✓ PASS |
| LFHostInputTests.m / host_input_session | HOST-04, HOST-06 | 1 | 0 | 0 | real-core behavioral/value oracle | ✓ PASS |
| LFHostTimingTests.m / host_timing | HOST-06, HOST-07 | 1 | 0 | 0 | deadline/race behavior | ✓ PASS |
| LFDisplayTests.m / host_display | HOST-03, HOST-06 | 1 | 0 | 0 | literal raw/RGB and geometry values | ✓ PASS |
| main.m / native window, retry and lifecycle targets | HOST-01, HOST-02, HOST-03, HOST-04, HOST-06, HOST-07 | 5 | 0 | 0 | native user-flow behavior | ✓ PASS |
| CheckMacOSHostEvidence.cmake / required controls | HOST-01, HOST-03 | 1 | 0 | 0 | fail-closed negative controls | ✓ PASS |

Disabled requirement-linked tests: 0. Circular expected-value generators: 0. Insufficient assertions: 0. Test writers create temporary input or result files; the output and palette oracles use independent literal values and observed host behavior.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No unreferenced TODO/FIXME/XXX debt markers, placeholder implementations, disconnected content paths or empty user-visible outputs found in the Phase 07 implementation files. | — | Defensive NULL returns are validation/error paths, not stubs. |

### Code Review Warning

| Finding | Status | Evidence and impact |
|---|---|---|
| WR-01: the relocated `macos-host` CTest wrapper has a 90-second timeout, while `native_window_smoke` allows 120 seconds and `native_lifecycle` allows 90 seconds. | Open, non-blocking | A valid slow nested test could outlive the wrapper budget. The latest nested suite completed in 19.67 seconds and the enclosing `installed_macos_host` test in 51.87 seconds, so this did not affect the current run. |

### Human Verification Required

None. UAT is complete at 25/25. The production-view capture replaced the earlier request to inspect pixels manually. UAT tests 21–24 record the accepted unresolved-scope decisions. No separate-title, hardware, hosted-CI, or physical-audibility check is required for this phase.

### Accepted Scope Limits

The following judgment-tier prohibitions were explicitly reviewed and retained in UAT. Their universal form is not inferred from the finite generated-fixture tests; they remain explicit boundaries on the phase claims.

| UAT item | Accepted decision | Remaining limit |
|---|---|---|
| 22 | Retain the caller-title path/bytes prohibition. | No separate-title run; no broader privacy guarantee is claimed from generated-fixture evidence. |
| 23 | Retain cadence and cancellation wording. | Exact ratio is a target; no real-time delivery or bounded hung-call cancellation guarantee. |
| 24 | Retain palette and raster wording. | Palette remains an emulator approximation; no calibrated Atari or CRT claim. |

UAT item 21 explicitly keeps all ten spec-less assumptions unresolved. They remain documented in 07-VALIDATION.md; the finite tests do not silently widen their contract.

### Gaps Summary

None. All 27 plan-frontmatter truths are verified and all six Phase 07 requirements are satisfied by saved UAT evidence and the current successful local canonical run. The optional title try and Phase 8 audio behavior are outside this phase's acceptance boundary; Phase 8 audio integration debt is called out above.

---

_Verified: 2026-11-03T20:19:02Z_
_Verifier: gsd-verifier_
