---
phase: 07-silent-interactive-host
verified: 2026-11-03T08:35:20Z
status: human_needed
score: 10/10 must-haves verified
covered_files:
  - .planning/PRODUCT-ROADMAP.md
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
  - .planning/phases/07-silent-interactive-host/07-REVIEW.md
  - .planning/phases/07-silent-interactive-host/07-SECURITY.md
  - .planning/phases/07-silent-interactive-host/07-UAT.md
  - .planning/phases/07-silent-interactive-host/07-VALIDATION.md
  - CMakeLists.txt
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
covered_digest: "v4:sha256:28bf1092bcdbeda22ee5d9ac5960e964ccf6b78418f1ec25e47607ab3165aefa"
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
  - test: "Review the ten spec-less assumption flags listed in unresolved_assumptions and decide whether to supply normative acceptance boundaries, retain them as explicitly unresolved, or reopen phase scope."
    expected: "Each assumption remains visible and is not treated as resolved by finite test evidence; any desired normative contract is recorded explicitly."
    why_human: "The plans intentionally omit descriptors for these assumptions; test results cannot define the missing contract."
  - test: "Resolve or explicitly retain the caller-title path/bytes prohibition."
    expected: "A human decision records whether the current generated-only evidence is sufficient for this prohibition or whether additional specified coverage is required."
    why_human: "The prohibition is descriptor-less and its tests do not establish its full scope."
  - test: "Resolve or explicitly retain the cadence/realtime and bounded-cancellation prohibition."
    expected: "The accepted wording remains limited to the measured rational target and ordered drain, with no real-time or bounded-call-cancellation claim."
    why_human: "This is a normative claim boundary, not something passing scheduler tests can decide."
  - test: "Resolve or explicitly retain the palette/raster calibration prohibition."
    expected: "The palette and 320:242 raster remain described as an emulator approximation and are not represented as calibrated Atari/CRT output."
    why_human: "Local layer capture proves the selected presentation path, not hardware calibration or authority to make that claim."
---

# Phase 7: Silent Interactive Host Verification Report

**Phase Goal:** The maintainer can launch a separate macOS host from a relocated package, try a locally supplied A78 accepted by the selected Muhtari profile without audio, and control it with the keyboard. The generated diagnostic remains the automated fixture; trying a separate title is optional and does not gate completion.
**Verified:** 2026-11-03T08:35:20Z
**Status:** human_needed
**Verification refresh:** Yes — after finalizing the 07-06 summary and UAT handoff; code remains at `9cce985`

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A separate host configures and links only against relocated installed artifacts. | ✓ VERIFIED | Relocated report records source/build/staging unavailable during configure, build, and run; package resolution is `libfuturo,nesturbator,muhtari:relocated`; artifact identities are hashed. |
| 2 | Caller content uses only `muhtari-ntsc-v1`; the generated diagnostic exercises the same content path and content failures permit retry. | ✓ VERIFIED | The nine-test host inventory passed `host_content`, `native_open_retry`, and native CLI retry; report includes generic error and retry markers. No separate title run is claimed or required. |
| 3 | The native window presents 320 × 242 INDEX8 output through a deterministic documented palette while preserving raw indices. | ✓ VERIFIED | `host_display` marker records 13 indices, explicit RGBA8/opaque channels, raw unchanged, startup capture at scales 1 and 2, fit/letterbox/nonmultiple/downscale/nearest geometry, mailbox limits, and detected raw/RGB negative controls. The black screenshot canvas is not treated as a display failure. |
| 4 | Keyboard input maps all ten logical controls and samples the latest state at advance start; focus loss clears held keys. | ✓ VERIFIED | `LFInputState.m` maps by US physical key positions and falls back to typed `W/A/S/D/F` aliases; pressed controls are tracked per native key so aliases release independently. The view consumes every non-null event, including unmapped keys, avoiding `NSView` beep handling. `LFInputTests.m` covers typed aliases with non-US physical key codes, independent alias releases, and confirms an unmapped key is not sent to `interpretKeyEvents`. The fresh `host_input` marker records `mappings=10`, `layout=letters-and-US-position`, `aliases=independent`, `unmapped=consumed`; `host_input_session` also passed. |
| 5 | Guest work follows the immediate first interval and exact rational cadence, keeps one in-flight advance, and close drains reserved work before one destroy. | ✓ VERIFIED | `host_timing`, `host_tracer`, and `native_lifecycle` passed with immediate 54-sample start, rational ordinal/boundary checks, overload skip, max-inflight 1, stale callback filtering, responsive main sentinel, drained close/quit/error, and destroy-once markers. |
| 6 | The host stays silent while supplying bounded PCM scratch to Muhtari. | ✓ VERIFIED | `host_tracer` reports capacity 801 and PCM pass; public guide states scratch is discarded and no audio device is opened. Audio output remains Phase 8. |
| 7 | The canonical check requires fresh relocated host execution and identity evidence, and rejects incomplete or malformed host evidence. | ✓ VERIFIED | Current code registers a required `installed_macos_host` result, separates the host report from headless evidence, and runs calibrated controls through `CheckMacOSHostEvidence.cmake`; WR-01 full PID anchoring is fixed at source commit `4ec8055` with a rejecting malformed-PID control. |
| 8 | Host instructions match the moved-package launch form, controls, timing, palette limits, cleanup limits, and optional-title scope. | ✓ VERIFIED | `docs/native-macos-host.md` and `docs/development.md` document the AppKit `.app`, content routes, keys, timing, silent scratch, approximation, ordered close, and optional dogfooding boundary. |
| 9 | The project's completion evidence preserves unresolved assumption/prohibition flags and distinguishes finite tested behavior from normative intent. | ✓ VERIFIED | All ten assumptions and three prohibitions remain explicitly unresolved in the 07-06 summary and are copied verbatim into this report's frontmatter. |
| 10 | The phase's six requirements are covered by executable local evidence, while Phase 8 audio remains separate. | ✓ VERIFIED | The final recorded canonical run at commit `9cce985dd358eac6a0b0580a53e27634adba9d90` passed 30/30 CTests and 35/35 required results on macOS 26.6.2 arm64. The fresh relocated report `build/check/relocation-reports/relocate-libfuturo-relocate.OipK4p.txt` matches SHA-256 `86fecb19df246b4ceba442eded140519481659df1bef1fb86063e4cabdb015f1`; its exact nine-test inventory and moved artifact identities pass validation. The local title try is optional. |

**Score:** 10/10 truths verified (0 present, behavior-unverified)

## Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/installed-macos-host/CMakeLists.txt`, `main.m`, `LFHostSession.m`, `LFHostTests.m` | Relocated native consumer, AppKit entry, serial owner, and real-core oracle | ✓ VERIFIED | Plan 07-01 artifact query: 4/4 substantive; report records all nine host tests and native process evidence. |
| `LFContentReader.m`, `LFContentTests.m` | Bounded same-descriptor read and boundary coverage | ✓ VERIFIED | Plan 07-02 artifact query: 2/2; `host_content` and retry cases pass in report. |
| `LFInputState.m`, `LFInputTests.m` | Ten-control mapping and focus-release behavior | ✓ VERIFIED | Plan 07-03 artifact query: 2/2; ten mappings and focus paths in passing host markers. |
| `LFHostTimingTests.m`, `LFHostSession.m` | Deadline/reservation/stop behavior | ✓ VERIFIED | Plan 07-04 artifact query: 2/2; passing timing and lifecycle markers. |
| `LFDisplayAdapter.m`, `LFDisplayTests.m`, palette notices | Raw-to-RGB conversion, actual capture, geometry and provenance | ✓ VERIFIED | Plan 07-05 artifact query: 3/3; passing layer capture and controls. |
| `cmake/CheckMacOSHostEvidence.cmake`, `docs/native-macos-host.md`, `07-VALIDATION.md` | Evidence validator, user route, validation map | ✓ VERIFIED | Plan 07-06 artifact query: 3/3; implementation inspected at producer, root registration, and required-results consumer. |

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Root `installed_macos_host` CTest | Relocated host route | Required CTest invokes `relocate-consumer.sh --macos-host` | ✓ WIRED | `CMakeLists.txt` registration, `scripts/check.sh` inventory, and report's exact native marker. |
| Host content opening | Shared bounded reader | `--content` and Open-panel completion share the session load route | ✓ WIRED | `main.m`, `LFContentReader.m`, and passing content/open-retry markers. |
| Native input responder | Session advance | Latest synchronized mask sampled before `lf_set_input`/`lf_advance` | ✓ WIRED | `LFInputState.m`, `LFHostSession.m`, and `host_input_session` evidence. |
| Session snapshot | Display adapter and AppKit layer | Immutable raw frame converted to a separate surface and presented | ✓ WIRED | `LFHostSession.m`, `LFDisplayAdapter.m`, view wiring in `main.m`, and actual layer capture marker. |
| Required-results validator | Relocated report | Exact test names, markers, process facts, identities, and hashes | ✓ WIRED | `ValidateRequiredResults.cmake` passes `MACOS_HOST_REPORT` into shared validator; distinct consumer row is required. |

The installed link-check helper could not parse several descriptive component names in the plans as file paths; those checks returned `Source file not found` for malformed `from:` fields. Manual tracing above follows the corresponding real files and confirms the production links. This is a plan-link syntax limitation, not an observed missing implementation.

## Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| `LFHostSession.m` → `LFDisplayAdapter.m` → native view | Raw INDEX8 frame and immutable display surface | Installed Muhtari `lf_advance` result, copied into owned snapshot and converted for layer presentation | Yes; real installed core and actual native layer capture | ✓ FLOWING |
| `LFInputState.m` → session | Logical input mask | Typed or US-position aliases from native events, with per-native-key tracking and focus clearing; sampled immediately before the guest advance | Yes; unit alias/unmapped routing cases and real Muhtari frame responses | ✓ FLOWING |
| Native content route | Caller bytes | Same-descriptor bounded regular-file reader; generated A78 used by acceptance | Yes; separate title remains optional and untested | ✓ FLOWING |

## Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Canonical phase acceptance | Recorded final `./scripts/check.sh` run at commit `9cce985dd358eac6a0b0580a53e27634adba9d90` | 30/30 CTests and 35/35 required results passed on macOS 26.6.2 arm64; host report `libfuturo-relocate.OipK4p` matched the recorded SHA-256 | ✓ PASS |
| Relocated native suite | Fresh report `build/check/relocation-reports/relocate-libfuturo-relocate.OipK4p.txt` | Nine named host CTests and all native window, typed/physical keyboard alias, unmapped-key consumption, timing, content, display and lifecycle markers passed; moved artifact identities and process facts present. Report SHA-256: `86fecb19df246b4ceba442eded140519481659df1bef1fb86063e4cabdb015f1`. | ✓ PASS |
| Host evidence negative controls | `cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake` per final summary | Valid control passes; malformed PID, missing/invalid evidence mutations reject for expected reasons | ✓ PASS |
| Optional separate title | Not run | Explicitly optional; no compatibility claim follows | ? SKIP (out of scope) |

## Probe Execution

Not applicable: this phase is an installed native host/evidence-validator phase, and no probe script is declared by its plans or summaries.

## Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-01 | 07-01, 07-06 | Separate host resolves only relocated installation | ✓ SATISFIED | Denied source/build/staging path stages, package resolution, hashed moved artifacts, required host report. |
| HOST-02 | 07-01, 07-02, 07-06 | Caller A78 through default profile, generated fixture acceptance | ✓ SATISFIED | Bounded reader matrix; picker/CLI retry and profile markers. |
| HOST-03 | 07-01, 07-05, 07-06 | Deterministic palette, native display and raw index preservation | ✓ SATISFIED | Independent raw/RGB oracles, actual layer capture at 1×/2×, geometry and mismatch controls. |
| HOST-04 | 07-03, 07-06 | Every logical control and advance-start sampling | ✓ SATISFIED | Ten mappings, focus clearing, cross-queue sample oracle. |
| HOST-06 | 07-01, 07-03, 07-04, 07-05, 07-06 | Event responsiveness, one advance, exact cadence and first interval | ✓ SATISFIED | Installed timing/input/tracer/lifecycle checks with one in-flight and 54-sample startup evidence. |
| HOST-07 | 07-01, 07-02, 07-04, 07-06 | Ordered close and controlled invalid-content cleanup | ✓ SATISFIED | Close/quit/load-error lifecycle, retry and destroy-once markers. |

HOST-05 is assigned to Phase 8 and is not a Phase 7 requirement. Phase 7 opens no audio device and discards bounded PCM scratch.

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No unresolved debt markers, placeholder implementations, or user-facing hardcoded empty-data stubs found in reviewed phase files. | — | The `return NULL` matches in `main.m` and `LFDisplayAdapter.m` are checked error returns, not empty component implementations. |

## Human Verification Required

The code and local behavior evidence pass. Human input is needed only to decide how the intentionally descriptor-less assumptions and prohibitions should be represented as normative acceptance boundaries; the tests do not resolve them. These four decisions are saved as pending in [07-UAT.md](07-UAT.md); the exact unresolved items remain in frontmatter above. The display screenshot's black canvas is not evidence of a defect: generated diagnostic pixels passed actual layer capture. No separate title run is requested.

## Gaps Summary

No implementation gap was found in the six Phase 7 requirements. The final canonical local run and identity-bound relocated host evidence support goal achievement. The report remains `human_needed` because ten spec-less assumptions and three descriptor-less prohibitions are explicitly unresolved and require human disposition; no test result is used to silently close them. The security record is a tailored level-1 reference and makes no ASVS conformance claim. Audio output, broader platform coverage, hosted CI, hardware calibration, title compatibility, and bounded cancellation of a hung in-process core call are outside this phase's accepted scope.

---

_Verified: 2026-11-03T08:35:20Z_
_Verifier: the agent (gsd-verifier)_
