---
phase: 07-silent-interactive-host
verified: 2026-11-03T10:04:01Z
status: human_needed
score: 9/10 must-haves verified
covered_files:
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
  - .planning/phases/07-silent-interactive-host/07-CONTEXT.md
  - .planning/phases/07-silent-interactive-host/07-RESEARCH.md
  - .planning/phases/07-silent-interactive-host/07-REVIEW-DISPOSITION.md
  - .planning/phases/07-silent-interactive-host/07-REVIEW.md
  - .planning/phases/07-silent-interactive-host/07-SECURITY.md
  - .planning/phases/07-silent-interactive-host/07-UAT.md
  - .planning/phases/07-silent-interactive-host/07-UI-REVIEW.md
  - .planning/phases/07-silent-interactive-host/07-VALIDATION.md
  - .planning/phases/07-silent-interactive-host/COVERAGE.md
  - CMakeLists.txt
  - build/check/ctest-inventory.json
  - build/check/ctest-output.log
  - build/check/ctest-process-facts.txt
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.yKfwhM/ctest-inventory.json
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.yKfwhM/ctest-junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.yKfwhM/ctest-log.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.yKfwhM/ctest-process-facts.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.lTSWL3.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.yKfwhM.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/development.md
  - docs/native-macos-host.md
  - scripts/check.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFContentReader.h
  - tests/installed-macos-host/LFContentReader.m
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFDisplayAdapter.h
  - tests/installed-macos-host/LFDisplayAdapter.m
  - tests/installed-macos-host/LFDisplayTests.m
  - tests/installed-macos-host/LFHost.h
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/LFInputState.h
  - tests/installed-macos-host/LFInputState.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/run-native-lifecycle.sh
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/run-native-smoke.sh
covered_digest: "v4:sha256:3821717955a56a1e6b390f83ba6ffdb2b815975b5f254f8ef87d69f6590c4331"
behavior_unverified: 0
overrides_applied: 0
unresolved_assumptions:
  - requirement_id: HOST-01
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-01 spec-less moved-prefix/native-launch probe remains flagged; evidence covers the selected local launch boundary, not a wider contract."
  - requirement_id: HOST-02
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-01 spec-less default-profile/content probe remains flagged; the finite reader matrix does not establish arbitrary parser safety."
  - requirement_id: HOST-03
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-05 spec-less presentation probe remains flagged; local layer capture does not establish calibrated hardware colors."
  - requirement_id: HOST-04
    category: adjacency
    status: unresolved
    flagged: true
    statement: "07-03 spec-less adjacent/repeated key-transition probe remains flagged; finite native sequences do not establish a broader event-order contract."
  - requirement_id: HOST-04
    category: empty
    status: unresolved
    flagged: true
    statement: "07-03 spec-less empty/single/null input probe remains flagged; observed released, supported-key and no-mutation cases are finite evidence only."
  - requirement_id: HOST-04
    category: ordering
    status: unresolved
    flagged: true
    statement: "07-03 spec-less equal-time ordering probe remains flagged; the tested main-thread and advance-start sequence does not establish a general ordering guarantee."
  - requirement_id: HOST-06
    category: adjacency
    status: unresolved
    flagged: true
    statement: "07-04 spec-less deadline/stop adjacency probe remains flagged; tested equality and reservation order do not resolve an absent specification."
  - requirement_id: HOST-06
    category: empty
    status: unresolved
    flagged: true
    statement: "07-04 spec-less idle/initial/stopped probe remains flagged; finite zero-idle and immediate-start cases do not resolve an absent specification."
  - requirement_id: HOST-06
    category: ordering
    status: unresolved
    flagged: true
    statement: "07-04 spec-less duplicate/stale ordering probe remains flagged; scheduler and generation tests do not establish a broader ordering contract."
  - requirement_id: HOST-07
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-02 spec-less cleanup probe remains flagged; core crash containment and cancellation of a hung synchronous core call remain outside the demonstrated boundary."
unverified_prohibitions:
  - statement: "MUST NOT persist caller-supplied title paths or bytes in logs, fixtures, reports, or tracked artifacts."
    status: unresolved
    verification: judgment
  - statement: "MUST NOT represent the exact cadence target or ordered close as a real-time delivery or bounded core-call cancellation guarantee."
    status: unresolved
    verification: judgment
  - statement: "MUST NOT present the emulator palette approximation or exposed 320:242 raster as calibrated Atari hardware or CRT output."
    status: unresolved
human_verification:
  - test: "Inspect one rendered frame from the production LFHostView or native window."
    expected: "The visible window shows the generated diagnostic with the documented orientation, colors, 320:242 fit, and letterboxing."
    why_human: "The passing pixel oracle captures a test-created CALayer. The native smoke confirms visible-window presentation callbacks and production layer contents, but it does not capture production-view pixels."
  - test: "Retain or revise the prohibition on persisting caller-title paths or bytes."
    expected: "The accepted decision to keep this prohibition unresolved remains explicit; no wider privacy guarantee is inferred from generated-fixture evidence."
    why_human: "This is a normative boundary that the current finite tests cannot decide."
  - test: "Retain or revise the prohibition on real-time cadence and bounded cancellation claims."
    expected: "Claims stay limited to the rational cadence target and ordered drain; no real-time or bounded hung-call cancellation guarantee is made."
    why_human: "The tests demonstrate selected scheduler and teardown cases, not a normative real-time or cancellation contract."
  - test: "Retain or revise the prohibition on hardware-calibration claims."
    expected: "The palette remains an emulator approximation and the raster is not described as calibrated Atari or CRT output."
    why_human: "Local layer captures do not establish hardware calibration or authority to make that claim."
---

# Phase 7: Silent Interactive Host Verification Report

**Phase Goal:** The maintainer can launch a separate macOS host from a relocated package, try a locally supplied A78 accepted by the selected Muhtari profile without audio, and control it with the keyboard. The generated diagnostic remains the automated fixture; trying a separate title is optional and does not gate completion.
**Verified:** 2026-11-03T10:04:01Z
**Status:** human_needed
**Verification refresh:** Initial-mode verification against current code and current supplied run evidence; source HEAD is `69c34584c11cc9fd65839a87a3c35ccf30c9ceaa`.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A separate native host configures and links only against relocated installed artifacts, launches a visible window, and presents startup and steady frames. | ✓ VERIFIED | `./scripts/check.sh` evidence at the stated HEAD: `installed_macos_host` passed; the fresh host report records the moved-prefix resolution `libfuturo,nesturbator,muhtari:relocated`, denied-path configure/build/run stages, and native window/presentation/close markers. |
| 2 | Caller A78 content and the generated diagnostic share one bounded path and use only the default `muhtari-ntsc-v1` profile; invalid opens recover to idle and can retry. | ✓ VERIFIED | `host_content`, `native_open_retry`, and the picker/CLI retry cases passed in the nine-test relocated suite. `LFContentReader.m` implements the bounded regular-file read; `main.m` routes both entry points through `LFHostSession.openContentAtPath`. No separate-title compatibility claim is made. |
| 3 | The production native view displays the expected literal colors and startup pixels with the documented 320:242 geometry, nearest scaling, and letterboxing. | ? UNCERTAIN | `host_display` passed independent raw/RGB checks, literal palette samples, startup capture, geometry cases, and negative controls. The production `LFHostView` uses the same `LFDisplayAdapter` image and geometry helpers, and the native smoke confirms a visible window and completed presentation callbacks. However, the pixel capture uses a test-created `CALayer`, not the production view/window; its final rendered pixels were not captured. |
| 4 | Keyboard input maps all ten logical controls, clears held keys on focus loss, and samples the latest mask immediately before each advance. | ✓ VERIFIED | `host_input`, `host_input_session`, and native smoke input cases passed. `LFInputState.m` tracks native key transitions and focus clears; `LFHostSession.m` submits the current mask before `lf_advance`. |
| 5 | The first advance runs immediately, each call advances at most one frame, and later work follows the exact rational cadence without catch-up bursts or overlap. | ✓ VERIFIED | `host_tracer` and `host_timing` passed, including the 54-sample initial interval, 801-sample scratch capacity, rational boundary/deadline checks, overload skipping, and maximum in-flight count of one. |
| 6 | Stop prevents new reservations, drains already-reserved work, destroys/frees once afterward, and invalid content cleanup leaves the host usable. | ✓ VERIFIED | `native_lifecycle`, `native_open_retry`, `host_content`, and `host_timing` passed. Session reservation/stop share synchronization; teardown is serialized after reserved guest work. No bounded cancellation of a hung synchronous core call is promised. |
| 7 | The host provides bounded PCM scratch to Muhtari without opening an audio device. | ✓ VERIFIED | `host_tracer` confirms 801 offered samples and expected fixture output. The relocated report and `docs/native-macos-host.md` confirm the host discards PCM and has no output-device path. Audio output remains Phase 8. |
| 8 | The canonical check requires fresh relocated-host execution and identity evidence, and rejects incomplete or malformed evidence. | ✓ VERIFIED | The current run reports 35/35 required rows and 30/30 root CTests. `CheckMacOSHostEvidence.cmake` is called through `ValidateRequiredResults.cmake`; required-result controls exercise missing, altered, disabled/skipped/cancelled, and identity/evidence failure cases. |
| 9 | Public host instructions match the moved-package launch, content, controls, timing, palette, cleanup limits, and optional-title boundary. | ✓ VERIFIED | `docs/native-macos-host.md` and `docs/development.md` were inspected against the current host parser and session implementation; they describe the default profile, reader bound, controls, cadence, no-audio scratch, approximation, ordered close, and optional title try. |
| 10 | Evidence keeps all ten spec-less assumptions and three prohibitions visibly unresolved and does not infer broader guarantees. | ✓ VERIFIED | The exact ten assumptions and three prohibitions are retained in this report and the phase artifacts; `07-UAT.md` records all four scope decisions as accepted passes with no widened contract. |

**Score:** 9/10 truths verified (0 present, behavior-unverified; 1 requires human verification)

### Required Artifacts

| Artifact group | Expected | Status | Details |
|---|---|---|---|
| Plan 07-01 artifacts | Relocated native consumer, AppKit entry, serial session owner, installed-core oracle | ✓ VERIFIED | Supported artifact query passed 4/4; implementation and current host report inspected. |
| Plan 07-02 artifacts | Bounded reader and boundary tests | ✓ VERIFIED | Artifact query passed 2/2; `host_content` and retry evidence passed. |
| Plan 07-03 artifacts | Ten-control mapping and focus release | ✓ VERIFIED | Artifact query passed 2/2; `host_input` and session input evidence passed. |
| Plan 07-04 artifacts | Cadence and reservation/stop behavior | ✓ VERIFIED | Artifact query passed 2/2; `host_timing` and lifecycle evidence passed. |
| Plan 07-05 artifacts | Display adapter, display tests, palette provenance | ✓ VERIFIED | Artifact query passed 3/3; raw/RGB and test-layer pixel oracles passed. Production-view pixel capture remains the human item in truth 3. |
| Plan 07-06 artifacts | Evidence validator, launch guide, validation map | ✓ VERIFIED | Artifact query passed 3/3; wiring traced through root registration and required-results validation. |

All 16 declared plan artifacts passed the GSD artifact query. No missing or stub artifact was found.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Root `installed_macos_host` CTest | `relocate-consumer.sh --macos-host` | Registered required test route | ✓ WIRED | `CMakeLists.txt`, `scripts/check.sh`, relocated report, and required result row agree. |
| Open panel and `--content` | `LFContentReader` | Both reach `LFHostSession.openContentAtPath` | ✓ WIRED | Production route and content/retry tests inspected. |
| Native input responders | Session advance | Current mask is submitted before `lf_advance` | ✓ WIRED | `LFInputState.m` and `LFHostSession.m`; exercised by `host_input_session`. |
| Session snapshot | Adapter and AppKit display layer | Owned INDEX8 snapshot converts to separate surface and is passed to `LFHostView` | ✓ WIRED | `LFHostSession.m`, `LFDisplayAdapter.m`, and `main.m`; actual window callbacks pass. Pixel-level production-view result remains uncertain as recorded above. |
| Host report producer | Required-results validator | Current inventories, process facts, markers, source/pin identities, and hashes | ✓ WIRED | `relocate-consumer.sh`, `CheckMacOSHostEvidence.cmake`, and `ValidateRequiredResults.cmake` use a distinct relocated-host report. |

The GSD key-link helper could not parse some descriptive plan `from:` labels as source paths. Manual tracing of the actual files confirms these links; this is a plan-link syntax limitation, not an observed broken connection.

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| Session → display adapter → `LFHostView` | Raw INDEX8 frame and immutable RGBA surface | Installed Muhtari `lf_advance`, copied into the owned snapshot | Yes; current real-core relocated tests and native presentation callbacks | ✓ FLOWING |
| Input state → session | Logical input mask | Native key events and focus state, sampled before guest advance | Yes; physical/typed key and real-session tests pass | ✓ FLOWING |
| Content route | Caller bytes | Same-descriptor bounded file read; generated A78 is the acceptance fixture | Yes for the generated fixture and tested local file route; separate title remains optional | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Canonical local acceptance | Supplied current `./scripts/check.sh` run at HEAD `69c34584c11cc9fd65839a87a3c35ccf30c9ceaa` | macOS 26.6.2 arm64; 30/30 root CTests, 9/9 relocated-host CTests, 35/35 required rows | ✓ PASS |
| Relocated native process | `build/check/relocation-reports/host-artifacts/libfuturo-relocate.yKfwhM/ctest-process-facts.txt` | `exit_status=0`, `signal=none`, `timed_out=no`; nested result inventory has all nine tests passing | ✓ PASS |
| Current report identity | `build/check/verification-identity.txt` and `build/check/relocation-reports/relocate-libfuturo-relocate.yKfwhM.txt` | Run `libfuturo-relocate.lTSWL3`; fresh host report contains the native marker and artifact identities | ✓ PASS |

The canonical command was not rerun during this refresh, as requested. No plan was rerun and no implementation file was changed.

### Probe Execution

Not applicable. This host/evidence phase declares no `probe-*.sh` probe; no probe path was found in plans or summaries.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-01 | 07-01, 07-06 | Separate host resolves the relocated installed package | ✓ SATISFIED | Fresh package-resolution, denied-path stages, artifact identities, and native host result. |
| HOST-02 | 07-01, 07-02, 07-06 | Local A78 uses the selected default profile and shared content route | ✓ SATISFIED | Generated diagnostic, bounded-reader cases, picker/CLI retry, and no title-specific branch. No arbitrary-title guarantee is inferred. |
| HOST-03 | 07-01, 07-05, 07-06 | Native display preserves indices and applies documented palette/raster | ? NEEDS HUMAN | Adapter, literal palette and test-layer geometry/pixels pass; production view/window pixels were not directly captured. |
| HOST-04 | 07-03, 07-06 | All logical keyboard controls work and sample at advance start | ✓ SATISFIED | Ten mappings, focus clearing, and cross-queue input sampling tests pass. |
| HOST-06 | 07-01, 07-03, 07-04, 07-05, 07-06 | Responsive native loop, one frame per advance, exact target and first interval | ✓ SATISFIED | Timing, input, tracer, and lifecycle results pass; claims stay limited to the documented target and observed cases. |
| HOST-07 | 07-01, 07-02, 07-04, 07-06 | Ordered close and invalid-content cleanup | ✓ SATISFIED | Close/quit/error lifecycle, retry, and destroy-once results pass. |

HOST-05 is assigned to Phase 8. Phase 7 provides/discards bounded PCM scratch and opens no audio device. A separate title run is optional and is not an acceptance gate.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No actual TODO/FIXME/XXX debt markers, placeholder implementations, empty user-visible data paths, or console-only implementations were found in the covered implementation files. | — | Grep false positives were temporary-name `XXXXXX` templates and ordinary `exit` calls; neither is a stub or debt marker. |

### Human Verification Required

1. **Production-view pixels** — inspect a rendered frame from the production `LFHostView` or native window. Expected: the diagnostic appears upright with the expected colors, 320:242 fit, and letterboxing. The automated pixel oracle constructs a separate test layer; the native smoke checks presentation callbacks but does not capture production-view pixels.
2. **Caller-path/bytes prohibition** — retain its accepted unresolved wording; no broader privacy guarantee is inferred from the generated-fixture evidence.
3. **Cadence/cancellation prohibition** — retain its accepted unresolved wording; no real-time or bounded hung-call cancellation guarantee is inferred.
4. **Palette/raster prohibition** — retain its accepted unresolved wording; no hardware-calibration claim is inferred. A separate title run or canonical test rerun is not requested.

The ten spec-less assumptions remain visible as unresolved in frontmatter. `07-UAT.md` already records the accepted disposition to retain them, so no additional assumption review is requested here.

### Gaps Summary

No missing implementation artifact or disconnected required code path was found. The current supplied canonical run and relocated-host reports support the local macOS arm64 flow, keyboard input, no-audio operation, file retry, cadence, and ordered cleanup. Status is `human_needed` because the production view's final pixels were not directly captured and the three judgment prohibitions remain explicitly unresolved. This does not block the automated local checks or imply a separate-title, broader compatibility, hardware-calibration, real-time, or hung-call-cancellation guarantee.

---

_Verified: 2026-11-03T10:04:01Z_  
_Verifier: the agent (gsd-verifier)_
