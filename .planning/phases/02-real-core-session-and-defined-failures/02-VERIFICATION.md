---
phase: 02-real-core-session-and-defined-failures
verified: 2026-11-01T03:39:15Z
status: passed
score: 17/17 must-haves verified
covered_files:
  - .planning/phases/02-real-core-session-and-defined-failures/02-01-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-01-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-02-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-02-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-03-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-03-SUMMARY.md
  - CMakeLists.txt
  - README.md
  - cmake/ExpectNesturbatorOracleFailure.cmake
  - docs/development.md
  - docs/nesturbator-profile.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - examples/synthetic/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/nesturbator_session.c
  - tests/synthetic_boundaries.c
covered_digest: "v4:sha256:3bf2f724db7758e63413dc41a89280f8f5fa410edab453eac81ab1944abff573"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 2: Real-Core Session and Defined Failures Verification Report

**Phase Goal:** As a host integrator, I want to run a real NES core through libfuturo, so that I can observe defined failure behavior.  
**Verified:** 2026-11-01T03:39:15Z  
**Status:** passed  
**Re-verification:** No — initial verification; no prior Phase 02 VERIFICATION.md exists.

## User Flow Coverage

User story: “As a host integrator, I want to run a real NES core through libfuturo, so that I can observe defined failure behavior.”

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Build and run the host consumer | The public C consumer selects the pinned real profile and loads its generated cartridge. | tests/nesturbator_session.c:6, 1937-2023; ./scripts/check.sh printed the exact source/profile/session marker. | ✓ |
| Supply input and advance | Port 0/port 1 input affects the next complete frame, and the consumer receives described literal RGB24 and PCM output. | tests/nesturbator_session.c:32-43, 320-403, 2110-2123; CTest reported 8 frames, 5,718,168 ticks, and 799 final audio samples. | ✓ |
| Submit refused requests and inspect effects | Invalid, unsupported, over-limit, allocation-refused, short-buffer, and JAM cases report their defined results without publishing uncompleted output or changing the prior usable history. | tests/nesturbator_session.c:1449-1497, 1500-1817, 853-1115; synthetic coverage in tests/synthetic_boundaries.c:336-417, 498-648. | ✓ |
| Observe the promised outcome | A host integrator can distinguish the selected failure classes and see whether session/frame history remains usable. | ./scripts/check.sh passed nesturbator_load_failures, nesturbator_frame_failures, synthetic_boundaries, and the calibrated real RGB negative control. | ✓ |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A public-only C consumer creates, loads owned generated NROM content, submits input, advances, reads literal A/V results, and closes the exact selected Nesturbator core. | ✓ VERIFIED | Consumer includes only the public header (tests/nesturbator_session.c:6); generated fixture and vectors are created in C (194-218); the real consumer completed and printed its exact-pin marker. |
| 2 | The real profile accepts zero work as a no-op, one frame as its positive quantum, and rejects two or more requested frames before guest execution. | ✓ VERIFIED | Consumer zero/two-frame assertions at tests/nesturbator_session.c:2026-2071; additional frame-boundary checks at 1301-1392; ./scripts/check.sh passed. |
| 3 | A completed frame reports one actual frame, frame-start sampled input, RGB byte order, 256 × 240 video, and 48,000/1 Hz native signed-16 mono audio of at most 799 samples. | ✓ VERIFIED | tests/nesturbator_session.c:349-368 checks progress, sampled buttons, format, dimensions, rate, layout, and sample bound; literal colors and silent PCM are checked at 382-403. |
| 4 | Completed frames and cumulative half-master-clock ticks have separate fields and validity; guest units are not wall-clock deadlines. | ✓ VERIFIED | Public units and separate fields are in include/libfuturo/libfuturo.h:33-39, 107-134; adapter publishes frames and core-reported ticks separately at src/nesturbator_adapter.c:417-430; normal and JAM cases passed. |
| 5 | Only the pinned upstream machine implements NES execution; the consumer uses no upstream/private headers or sibling paths. | ✓ VERIFIED | Exact full pin and local static-target checks are in cmake/NesturbatorProbe.cmake:3-15, 35-94; src/nesturbator_adapter.c alone includes nesturbator.h and is privately linked by CMakeLists.txt:48-50; the consumer includes only the public header. |
| 6 | Invalid, refused, unsupported-configuration, over-limit, and allocation-failed loads preserve active session, pending input, metadata, and caller storage, and the next frame matches a same-history control. | ✓ VERIFIED | tests/nesturbator_session.c:1449-1497 and 1500-1817 compare refused loads with matched controls and caller-storage hashes; final marker reports 13 refusals and one injected load allocation failure. |
| 7 | Content-size admission distinguishes empty, below-limit, exact 64 MiB, and one-over-limit extents before parser/core work where required. | ✓ VERIFIED | Admission cases are at tests/nesturbator_session.c:1586-1702; one-over is LF_LIMIT_EXCEEDED while below/exact reach core validation and return the refused-content category. |
| 8 | Unknown configuration is LF_UNSUPPORTED; malformed or outside-profile content is reported as LF_INVALID_ARGUMENT. | ✓ VERIFIED | Unknown configuration and unsupported mapper assertions are at tests/nesturbator_session.c:1640-1667; the run passed. |
| 9 | One-under, exact, and one-over output capacities and SIZE_MAX stride cases cannot advance guest state or touch caller buffers on rejection. | ✓ VERIFIED | tests/nesturbator_session.c:673-738 compares state and canaries after rejection; 1344-1425 covers video/audio capacities and both SIZE_MAX arithmetic paths; exact and over-capacity success cases also pass. |
| 10 | JAM returns LF_OK with LF_STOP_CORE_HALTED, zero completed frames, invalid current A/V/tick progress, remains halted, and clears only after a successful load. | ✓ VERIFIED | tests/nesturbator_session.c:853-1115 asserts untouched buffers, zero new progress, invalid ticks, repeated halted calls, failed-load preservation, and successful reload recovery. |
| 11 | Frame/audio/byte extents use checked arithmetic without rounding; cumulative successful ticks are not per-call work or a partial JAM measurement. | ✓ VERIFIED | Checked multiplication/addition at src/nesturbator_adapter.c:42-55; preflight at 342-356; success/JAM result publication at 376-430; boundary tests passed. |
| 12 | Synthetic public-boundary scenarios distinguish unsupported, invalid, over-limit, buffer, and controlled resource failures without game-dependent faults. | ✓ VERIFIED | tests/synthetic_boundaries.c:336-417, 430-495, 498-648; canonical test synthetic_boundaries passed. |
| 13 | Synthetic exact/short/excess capacities, output pressure, and allocation failures verify caller buffers and unchanged continuation. | ✓ VERIFIED | tests/synthetic_boundaries.c:218-296, 498-648, 768-847, 850-924; canonical test synthetic_boundaries passed. |
| 14 | Calls are synchronous and serialized per instance; concurrency is explicitly unsupported, while independent instances are checked by sequential interleaving. | ✓ VERIFIED | tests/nesturbator_session.c:1979-1982 checks concurrent-use unsupported; 2146-2178 interleaves independent real instances and inputs; no concurrent-use claim is made. |
| 15 | The real-session literal oracle passes normally and rejects one deliberately wrong expected RGB byte with the exact mismatch diagnostic. | ✓ VERIFIED | cmake/ExpectNesturbatorOracleFailure.cmake:11-52 runs both paths and checks exit 1 plus the exact mismatch; CTest passed. |
| 16 | The canonical command requires the real session, real load/frame failures, synthetic boundaries, and oracle controls; missing, skipped, or failed checks cannot pass. | ✓ VERIFIED | scripts/check.sh:171-231 checks the frozen nine-test set, discovery, pass results, and sanitizer output; 234-269 requires exact markers. All nine passed. |
| 17 | Evidence is limited to local macOS arm64; no hosted workflow dispatch or other target is claimed. | ✓ VERIFIED | scripts/check.sh:1-15 rejects other platforms; .github/workflows/native.yml:3-24 remains manual-only and activation-gated; local run reports Darwin/arm64. |

**Score:** 17/17 phase truths verified (0 present but behavior-unverified).

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| tests/nesturbator_session.c | Owned generated cartridge, public C session and failure oracle | ✓ EXISTS + SUBSTANTIVE + WIRED | Generates NROM and JAM fixtures, uses only public libfuturo calls, asserts literal outputs, load/frame failures, allocator cleanup, and same-history behavior; required by CMake and scripts/check.sh. |
| src/nesturbator_adapter.c | Thin owned backend using pinned public C API | ✓ EXISTS + SUBSTANTIVE + WIRED | Owns core and scratch, validates requests before core entry, forwards allocator hooks, converts palette output, and publishes only completed output; privately linked into libfuturo. |
| src/libfuturo_internal.h | Private backend contract excluded from public consumers | ✓ EXISTS + SUBSTANTIVE + WIRED | Declares typed adapter operations; included by implementation files, not the consumer. |
| docs/nesturbator-profile.md | Limits, configuration, ownership, errors, and result postconditions | ✓ EXISTS + SUBSTANTIVE + WIRED | Documents the measured profile and expressly bounds the parser, target, and trust claims. |
| cmake/ExpectNesturbatorOracleFailure.cmake | Positive and wrong-expectation real oracle calibration | ✓ EXISTS + SUBSTANTIVE + WIRED | Runs the same consumer comparison normally and with one wrong RGB byte; CTest requires its exact mismatch result. |
| scripts/check.sh | Required local/CI test route with real-session markers | ✓ EXISTS + SUBSTANTIVE + WIRED | Requires all nine test names, exact real-session/failure/oracle markers, and sanitizer-clean test output. |

GSD artifact checks passed for all plan-declared artifact entries. The key-link helper could not resolve some links automatically: it expects direct relative file paths and exact source references, while these links cross an include spelling, a CMake target, or use function names as the source. I traced each connection manually below.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| tests/nesturbator_session.c | include/libfuturo/libfuturo.h | Public create/load/input/advance/destroy calls | ✓ WIRED | Public include at line 6; calls exercise the complete consumer path. |
| src/nesturbator_adapter.c | nesturbator::nesturbator | Existing exact-pin embedded static target and public C calls | ✓ WIRED | Adapter calls Nesturbator public APIs; CMakeLists.txt privately links the verified target. |
| scripts/check.sh | nesturbator_session | Required CTest manifest and exact marker | ✓ WIRED | Required test and marker are checked at scripts/check.sh:171-269. |
| lf_load | nesturbator_load_cartridge | Preflight and resource allocation first, metadata commit after success | ✓ WIRED | src/nesturbator_adapter.c:243-280 validates, calls loader, and resets state only after success. |
| lf_advance | Caller-owned A/V buffers | Scratch-to-host publication only on complete core frame | ✓ WIRED | src/nesturbator_adapter.c:342-430 checks bounds, calls the core into private scratch, and copies only after a full frame. |
| nesturbator_oracle_negative_control | tests/nesturbator_session.c | Normal and wrong-expected paths use the same literal comparison | ✓ WIRED | cmake/ExpectNesturbatorOracleFailure.cmake:11-52 invokes the same binary in both modes and checks exact results. |
| .github/workflows/native.yml | scripts/check.sh | Existing selected-profile canonical command | ✓ WIRED | Workflow line 24 invokes the command; dispatch remains manual and activation-gated. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| src/nesturbator_adapter.c | native_video → caller video_data | nesturbator_run_frame fills adapter-owned scratch; the pinned public palette is converted to RGB24 and copied only after a complete frame | Yes | ✓ FLOWING |
| src/nesturbator_adapter.c | native_audio → caller audio_data | nesturbator_run_frame fills bounded signed-16 scratch; the produced sample count is copied after a complete frame | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Real generated NROM session and literal A/V | ./scripts/check.sh | Exit 0; exact pin/profile marker; 8 frames, 5,718,168 ticks, 799 final samples | ✓ PASS |
| Refused real loads and allocator failure preserve session | ./scripts/check.sh | nesturbator_load_failures passed; 13 refused cases, one injected allocation failure | ✓ PASS |
| Frame preflight, JAM withholding, and reload recovery | ./scripts/check.sh | nesturbator_frame_failures passed with JAM latch/reload markers | ✓ PASS |
| Synthetic boundaries and calibrated negative controls | ./scripts/check.sh | synthetic_boundaries, oracle_negative_control, and nesturbator_oracle_negative_control passed | ✓ PASS |

The command completed in 4.5 seconds on local macOS 26.6.2 arm64 with Apple Clang 21.0.1.101, CMake/CTest 4.4.3, and macOS SDK 26.5. It configured against the exact pinned Nesturbator source; it did not dispatch hosted CI or run upstream campaigns.

### Probe Execution

| Probe | Command | Result | Status |
|---|---|---|---|
| tests/nesturbator_probe.c CTest | ./scripts/check.sh | Exit 0; source 2338608ab184f040620a30d17756f5e06a42d4e3 lifecycle=create,destroy result=pass | PASS |

No scripts/*/tests/probe-*.sh files or phase-declared shell probe paths were present. The required CTest probe above ran in its own process as part of the canonical route.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| CORE-03 | 02-01, 02-02 | Load bounded content/configuration and preserve the previous usable session on refused validation or allocation failure. | PARTIAL — remains pending; do not mark complete | Named invalid/truncated/unsupported-content, configuration, size, and allocator cases passed with same-history controls. The broader unclassified parser-input space remains unverified and is explicitly outside this report’s completion claim. |
| CORE-08 | 02-01, 02-02, 02-03 | Distinguish status classes and state effects without counting incomplete work as success. | SATISFIED for the Phase 02 scope | Real and synthetic status, capacity, checked-extent, frame, and JAM assertions passed. Near-lifetime maximum counters remain unqualified. |
| CONF-02 | 02-03 | Exercise deterministic invalid/unsupported, buffer, output-pressure, and controlled resource failures through the synthetic public boundary. | SATISFIED | synthetic_boundaries passed with canaries, state preservation, and same-history continuation. |
| REAL-01 | 02-01, 02-02, 02-03 | Run the exact public Nesturbator pin through a thin adapter and public C consumer. | SATISFIED for the selected local profile | The exact-pin real session and calibrated literal oracle passed on macOS arm64. No general compatibility or other-target claim is made. |

All four Phase 02 requirement IDs appear in plan frontmatter; no Phase 02 requirement is orphaned. CORE-03 remains unchecked in REQUIREMENTS.md.

### Test Quality Audit

| Test File | Linked Requirement | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---|---|---|---|---|
| tests/nesturbator_session.c | REAL-01, CORE-03, CORE-08 | Yes | 0 | No | Behavioral and literal-value | PASS |
| tests/synthetic_boundaries.c | CONF-02, CORE-08 | Yes | 0 | No | Behavioral and literal-value | PASS |
| tests/synthetic_session.c | Phase 01 regression | Yes | 0 | No | Behavioral and literal-value | PASS |
| tests/nesturbator_probe.c | Exact-pin source/lifecycle identity | Yes | 0 | No | Value and lifecycle | PASS |
| cmake/ExpectNesturbatorOracleFailure.cmake | REAL-01 oracle calibration | Yes | 0 | No | Behavioral, exact diagnostic | PASS |

The required CTests are discovered and pass. No skipped/disabled linked tests were found. The only test-file writer is the opt-in fixture emitter, which writes generated input bytes to a caller-selected path; expected RGB/PCM values remain independent literals, so the oracle is not circular.

### Prohibition Checks

| Prohibition | Status | Evidence |
|---|---|---|
| Do not present synthetic success, a route agreement, or a lifecycle-only probe as real-session completion or independent NES accuracy. | VERIFIED | The real consumer independently passes; the report and docs make no general accuracy claim. |
| Do not describe an error result or staged output as crash containment or a precise partial-JAM measurement. | VERIFIED | docs/nesturbator-profile.md:102-105 explicitly disclaims rollback, partial ticks, and protection from a faulty in-process core. |
| Do not renew the hosted-run allowance, run upstream campaigns, edit sibling repositories, or broaden the profile. | VERIFIED | Only local ./scripts/check.sh ran; workflow remains manual-only and the selected profile remains the exact local pin. |

### Explicitly Pending Scope

- CORE-03’s broad, unclassified parser-input space has not been tested comprehensively. The named malformed/truncated/unsupported cases and same-history transactional checks pass, but CORE-03 remains pending in REQUIREMENTS.md.
- Near-lifetime maximum real frame/tick counters are not runtime-qualified; normal cumulative frame/tick validity and checked extent behavior are covered.
- Concurrent calls, cancellation, interruption, crash recovery, arbitrary core failure, and signal safety are unsupported or unqualified. The evidence covers serialized calls and sequential independent-instance interleaving only.
- Hosted CI, other targets, hardware accuracy, general board/title compatibility, installed-consumer behavior, and save/restart are not established here. Save/restart belongs to Phase 03; installed-consumer acceptance belongs to Phase 04. No later-phase criterion specifically claims the broad CORE-03 parser-input space, so it is not represented as deferred work.

### Decision Coverage

No CONTEXT.md - nothing to check. Phase 02 has no phase-specific CONTEXT.md decisions to verify.

### Human Verification Required

N/A — this is an infrastructure/core-library phase with no user-facing UI or subjective behavior. The scoped requirements were verified by agent-run consumer tests; the pending CORE-03 parser coverage is an engineering evidence gap, not a user-run check.

### Gaps Summary

No Phase 02 roadmap success criterion or plan must-have failed. The selected real-core session, defined error cases, synthetic failure controls, exact-pin route, and local test aggregation are present, wired, and passed.

CORE-03 must remain pending: the current evidence proves the named Phase 02 parser/refusal/allocation cases, not broad parser-input coverage. This report does not mark CORE-03 complete. No hosted CI, hardware, installed-consumer, or save/restart claim is made.

---

_Verified: 2026-11-01T03:39:15Z_  
_Verifier: the agent (gsd-verifier)_

