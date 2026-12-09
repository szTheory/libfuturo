---
phase: "01"
slug: "pal-host-runtime-and-presentation"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-19"
---

# Phase 1 — Validation Strategy

> Retroactive Nyquist map for PAL-02 through PAL-08. All listed behaviors have automated coverage; no new tests were needed.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest with native Objective-C and C test executables; shell documentation and build checks |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `./scripts/check-macos-player-pal.sh --tests '<CTest regex>'` |
| **Full suite command** | `./scripts/check-macos-player-pal.sh --build` (host suite; explicitly does not run canonical API 8 source/relocation qualification) |
| **Estimated runtime** | Not separately measured for this audit |

## Sampling Rate

- **After each plan task:** run its focused PAL/API 7 CTest or documentation check.
- **After each plan wave:** run the plan's integrated local checks before moving on.
- **Before phase verification:** run the final PAL app-view and native lifecycle checks in the supported macOS context.
- **Feedback latency:** focused runs complete in seconds; app/audio integration checks require the documented unsandboxed macOS context.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Secure Behavior | Test Type | Automated Command / Evidence | File Exists | Status |
|---------|------|------|-------------|-----------------|-----------|------------------------------|-------------|--------|
| 01-01-01 | 01-01 | 1 | PAL-04 | PAL host config binds to the API 8 prefix and compiles profile-specific targets before tests. | integration | `bash -n scripts/check-macos-player-pal.sh && ./scripts/check-macos-player-pal.sh --configure` — passed | ✅ | ✅ green |
| 01-01-02 | 01-01 | 1 | PAL-04 | PAL profile metadata, frame bounds, and rational deadlines are validated through the public API consumer. | integration | `./scripts/check-macos-player-pal.sh --tests 'host_pal_(session|timing)'` — passed 2/2 | ✅ | ✅ green |
| 01-01-03 | 01-01 | 1 | PAL-08 | PAL load, replacement, advance-failure, retry, stop, and resource-release paths are exercised. | integration | `./scripts/check-macos-player-pal.sh --build` — passed 2/2 PAL session/timing tests; API 8 canonical route was reported unrun | ✅ | ✅ green |
| 01-02-01 | 01-02 | 2 | PAL-06 | Audio queue and AVAudio output use the profile capacity and reject over-capacity packets. | integration | PAL `host_audio_pal` and API 7 `host_audio` — passed 1/1 each outside the restricted sandbox | ✅ | ✅ green |
| 01-02-02 | 01-02 | 2 | PAL-06, PAL-08 | 961/962/963 PAL and 800/801/802 API 7 boundaries are exercised; maximum-size callback drains before release. | integration | `ctest --test-dir build/macos-player-pal/host --output-on-failure --no-tests=error -R '^host_audio_pal$'` — passed 1/1; API 7 `host_audio` passed 1/1; integrated PAL `--build` passed 3/3 | ✅ | ✅ green |
| 01-03-01 | 01-03 | 3 | PAL-05 | Independent pixel literals at rows 0, 146, and 291 survive conversion and actual view presentation; truncation controls reject loss. | automated UI | PAL `host_display` and `host_pal_view` — passed; final view reported 320×292 and all three rows | ✅ | ✅ green |
| 01-03-02 | 01-03 | 3 | PAL-02, PAL-07 | API 7 keeps its NTSC profile, Button 2 and Reset behavior; PAL masks unsupported input. | integration | API 7 `host_display`, `host_input`, and `host_input_session` passed 3/3; PAL `host_pal_controls` and `host_pal_session` passed; current API 7 `product_bundle_boundary` passed 1/1 | ✅ | ✅ green |
| 01-03-03 | 01-03 | 3 | PAL-03 | PAL help and documentation name supported/unsupported controls and capability limits without overclaiming. | contract | `./scripts/check-macos-player-pal.sh --docs` and `./scripts/check-macos-player.sh --docs` — passed | ✅ | ✅ green |
| 01-03-04 | 01-03 | 3 | PAL-08 | App close, quit, and load-error close drain resources; session and audio tests cover other terminal paths. | integration | PAL `native_lifecycle` passed for advance-close, advance-quit, and load-error-close; `host_pal_session` and `host_audio_pal` passed | ✅ | ✅ green |

## Wave 0 Requirements

Existing infrastructure covers all phase requirements. The PAL host suite and tests were added during execution; this audit found no uncovered behavior requiring another test.

## Manual-Only Verifications

All PAL-02 through PAL-08 behaviors have automated verification. The canonical API 8 source/relocation route was not run because it invokes Git and the active no-Git boundary prohibits it. This does not weaken the Phase 1 host-behavior results; exact-source/relocated package qualification remains Phase 2 work.

## Validation Sign-Off

- [x] Every Phase 1 task has an automated verification command or recorded focused test.
- [x] PAL-02 through PAL-08 each map to passing behavioral evidence.
- [x] API 7 profile, controls, Reset, display, lifecycle, and product identity regression evidence is recorded.
- [x] No test-only gap remained; no test files were added or modified during this audit.
- [x] `nyquist_compliant: true` set in frontmatter.

**Approval:** validated 2026-11-19

## Validation Audit

| Gaps found | Resolved | Escalated |
|------------|----------|-----------|
| 0 | 0 | 0 |
