---
phase: quick-261104-ajd
verified: 2026-11-04T14:38:13Z
status: gaps_found
score: 4/6 must-haves verified
covered_files:
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-PLAN.md
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/host-failures/libfuturo-relocate.5rPVET/macos-host.junit.xml
  - build/check/required-results.tsv
  - tests/installed-macos-host/LFHostAudioMetadata.h
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/relocation-reports/relocate-libfuturo-relocate.gg2LWQ.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/relocation-reports/host-artifacts/libfuturo-relocate.gg2LWQ/ctest-junit.xml
covered_digest: "v4:sha256:b1161cc6f9b4058aef345ca720626322b757e8986863838943b9dadfd2aa6b93"
behavior_unverified: 2
overrides_applied: 0
re_verification:
  previous_status: gaps_found
  previous_score: 2/6
  gaps_closed:
    - "The required current-source canonical route reached and passed host_audio and every relocated host test."
    - "The established installed audio-output format, ordering, and system-path shutdown markers passed."
  gaps_remaining:
    - "No malformed advance-result tuple is injected through advanceOne."
    - "Unsupported-profile and invalid-result session error/cleanup transitions remain source-reviewed, not fault-injected."
  regressions: []
gaps: []
behavior_unverified_items:
  - truth: "Every successful advance rejects a mismatched result tuple before any PCM scheduling, copying, or frame publication."
    test: "Exercise advanceOne with supported profile metadata and an unsupported lf_run_result tuple, including zero produced samples."
    expected: "The advance fails before scheduleSamples, observer PCM copying, frame construction, or publication."
    why_human: "The passing matrix calls the pure predicates directly; the pinned real-core tracer exercises only the valid result. No test injects malformed result metadata through advanceOne."
  - truth: "Unsupported profile or result metadata follows the existing session error and cleanup path."
    test: "Exercise profile rejection during open and result rejection during startup and steady advance, then observe completion and destruction."
    expected: "The host reports failure, stops scheduling, drains/stops the session, destroys the instance once, and releases owned buffers."
    why_human: "Source review confirms both advance callers enter stopWithCompletion and profile rejection does too, but no fault-injected session exercised those metadata failure paths."
---

# Quick 261104-ajd Verification Report

**Phase Goal:** Validate and reject unsupported or mismatched audio metadata before the macOS host interprets PCM.
**Verified:** 2026-11-04T14:38:13Z
**Status:** gaps_found
**Re-verification:** Yes — the single outside-sandbox canonical run from quick task 261104-cop was inspected; this record update did not rerun tests.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The macOS host accepts a profile only for S16-native, interleaved, exactly 48000/1 Hz, mono audio. | ✓ VERIFIED | `LFHostAudioMetadata.h:7-20` checks the exact five fields and rejects null; `LFHostSession.m:212-228` calls the profile predicate before content access. The passing `host_tracer` marker confirms the supported installed real-core profile opens. |
| 2 | Every successful advance declares the accepted tuple before scheduling samples, copying PCM, or publishing a frame. | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | `LFHostSession.m:275-289` checks the result tuple before `scheduleSamples` (`:290-298`), PCM copying (`:317-321`), and publication (`:323`). The matrix tests the predicate, but no test injects an invalid result through `advanceOne`; the ordering invariant is source-reviewed, not dynamically exercised. |
| 3 | Unsupported profile/result metadata follows the existing session error and cleanup path without reinterpretation or silent continuation. | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | Profile rejection calls `stopWithCompletion` before content read/allocation (`LFHostSession.m:560-576`); both startup and steady advance failures call it (`:688-696`, `:510-512`). The stop path disarms output, cancels the timer, stops audio, destroys the instance, and releases resources (`:725-760`), but the metadata rejection path was not fault-injected. |
| 4 | Independent metadata regressions reject unsupported fields and the pinned real-core session remains valid. | ✓ VERIFIED | The current nested `host_tracer` passed; its success marker is emitted after `verify_audio_metadata()` and the real-core assertions. The matrix independently changes encoding/layout, rate numerator/denominator, channels, tests 96000/2 and zero-sample invalid metadata; the tracer also checks startup/steady PCM, immutability, capacity, serialization, and one-time destruction. Evidence: `build/check/relocation-reports/host-failures/libfuturo-relocate.5rPVET/macos-host.junit.xml#host_tracer`. |
| 5 | The existing installed host audio output format, ordering, and shutdown behavior remain valid. | ✓ VERIFIED | The fresh outside-sandbox run reported `host_audio` passing and the installed route emitted `audio=system source=s16-native,mono,48000 output-rate=48000 output-channels=2 dataPlayedBack=1 ... player-stopped=true engine-stopped=true result=pass`. These are measured system-path and completion markers; they do not establish physical audibility. See quick task 261104-cop's `gg2LWQ` report and nested JUnit. |
| 6 | The required canonical check completes the relocated installed-host route, including `host_audio`. | ✓ VERIFIED | The sole quick task 261104-cop canonical run exited 0; root CTest passed 30/30 and required-result validation passed 35/35. Its required `installed_macos_host` row references `relocate-libfuturo-relocate.gg2LWQ.txt`, whose run ID matches the report and copied `host-artifacts/libfuturo-relocate.gg2LWQ` directory. Nested JUnit records all 12 tests passed. The earlier exit-1 AVFAudio run remains preserved as historical evidence. |

**Score:** 4/6 truths verified (2 present, behavior-unverified).

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/installed-macos-host/LFHostAudioMetadata.h` | Shared private tuple predicates | ✓ VERIFIED | Substantive null-safe profile/result wrappers use the shared exact-tuple predicate. Included by both production session and tracer; not installed or public. |
| `tests/installed-macos-host/LFHostSession.m` | Profile/result guards before PCM interpretation | ✓ VERIFIED | Profile guard precedes content reading and buffer allocation; result guard precedes sample scheduling, observer copy, frame creation, and publication. |
| `tests/installed-macos-host/LFHostTests.m` | Metadata matrix and installed real-core tracer | ✓ VERIFIED | Matrix runs before asynchronous session start; passing tracer evidence confirms it ran before the stable success marker. |

Artifact query: 3/3 passed. The automated key-link query reported 0/3 because its exact-path scan did not resolve header basenames or the CMake/CTest route; manual source tracing confirmed the links below.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `LFHostSession.m` | `LFHostAudioMetadata.h` | Include plus calls in `profileIsSupported` and `advanceOne` | ✓ WIRED | The production methods call the exact predicates tested by the tracer. |
| `LFHostTests.m` | `LFHostAudioMetadata.h` | Include plus direct matrix calls before session start | ✓ WIRED | `verify_audio_metadata()` exercises both predicates before the real-core session begins. |
| `scripts/check.sh` | `LFHostTests.m` | Relocated host build and `host_tracer` CTest | ✓ WIRED | The fresh canonical route passes `host_tracer`, continues through `host_timing` and `host_audio`, and completes all 12 nested installed-host tests. |

### Data-Flow Trace

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| `LFHostSession.m` | `result` / `_audio` | `lf_advance` on the pinned real core; result tuple checked before use | Yes for the supported path; `host_tracer` verified actual PCM. Invalid metadata is predicate-tested but not injected through the session. | ✓ FLOWING for valid PCM; invalid-result transition remains behavior-unverified. |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Metadata matrix and pinned real-core session | Recorded nested `host_tracer` in `build/check/relocation-reports/host-failures/libfuturo-relocate.5rPVET/macos-host.junit.xml` | Stable `host_tracer: ... pcm=pass ... result=pass` marker | ✓ PASS |
| Historical canonical installed-host attempt | Original AJD run's `.exit`, root results, and `5rPVET` failure evidence | Exit 1; root CTest 29/30; `host_timing` aborted before `host_audio` | Historical failure retained |
| Full canonical installed-host route | Sole quick task 261104-cop run; retained root results and `gg2LWQ` report/JUnit | Exit 0; root CTest 30/30, required 35/35, nested host 12/12 | ✓ PASS |
| Established audio output checks | `host_audio` and system-path markers in `gg2LWQ` JUnit/report | Format, ordering, completion and orderly player/engine stop markers passed | ✓ PASS — not a physical-audibility claim |

No runtime test was rerun while updating this report. The evidence comes from the one canonical execution recorded in quick task 261104-cop.

### Probe Execution

Not applicable — this quick task does not declare or imply migration/tooling probes.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-05 | `261104-ajd-PLAN.md` | Plan identifies an archived audio-output advisory; the current `.planning/REQUIREMENTS.md` has no HOST-05 entry. | Not mapped in current requirements | The task goal and plan must-haves were verified directly; no current requirement description or phase assignment exists to claim coverage against. |

### Anti-Patterns Found

None in the three task implementation files. The debt-marker and placeholder scan found no matches.

### Human Verification Required

No maintainer-only judgment is required. The remaining agent-owned gaps are live injection of unsupported result metadata through `advanceOne`, and dynamic exercise of the associated profile/result cleanup paths. The full canonical route is already complete; do not repeat it for this reconciliation.

### Gaps Summary

The exact tuple predicate, production call sites, independent metadata matrix, and valid pinned real-core path are present and wired. The fresh full route now passes through `host_audio` and native windows; the passing tracer supplies the independent metadata matrix and real-core checks. The earlier AVFAudio failure remains in the original task's historical report and is explained by the resolved workspace-sandbox boundary. Invalid-result injection through `advanceOne` and dynamic metadata-error cleanup remain unverified, so the task stays `gaps_found`.

The summary retains code commit `ec38140f15bbc361ab8bbb0c6b8c04266b70504c`; no implementation source changed during reconciliation. See quick task 261104-cop for the exact run and retained evidence.

---
*Verified: 2026-11-04T14:38:13Z*
*Verifier: the agent (gsd-verifier)*
