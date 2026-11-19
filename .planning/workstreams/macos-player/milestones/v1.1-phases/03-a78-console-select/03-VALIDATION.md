---
phase: "03"
slug: "a78-console-select"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-19"
---

# Phase 03 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake and CTest; existing C and Objective-C host tests |
| **Config file** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `cmake --build build/macos-player-sdk --target check_muhtari_select_probe --parallel 2` (after the Plan 01 configuration and target addition) |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Measure the first focused run and canonical route; avoid assuming a duration before evidence exists. |

---

## Sampling Rate

- **After every task commit:** Run that task's focused compile or CTest command below.
- **After each plan wave:** Retain the gate receipt, then the SDK consumer and refusal evidence, then the installed host evidence in dependency order.
- **Before `$gsd-verify-work`:** Run `./scripts/check.sh` after the final relevant change.
- **Max feedback latency:** Keep the direct-core probe and focused CTest selections as the fast feedback path; measure their first run before setting a numeric limit.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 03-01-01 | 01 | 1 | VERIFY-02 | T-03-01, T-03-02 | Discard the 54-sample partial frame. Require successful status, complete 320x242 oracle matches in high/low/high order, and an audio count of 800 or 801 per full frame. Both controls must produce their expected ordinary mismatches. | Direct-core integration | `cmake --build build/macos-player-sdk --target check_muhtari_select_probe --parallel 2` | Added here | Passed |
| 03-01-02 | 01 | 1 | VERIFY-02 | T-03-01 | The receipt binds the later plans to actual passing observations on the selected source. | Evidence | Exact `rg -Fx` receipt check in Plan 01 Task 2 | Added here | Passed |
| 03-02-01 | 02 | 2 | INPUT-02, ADAPT-01, VERIFY-02, REG-01 | T-03-03 | Normal API 7 NTSC scope, diagnostic refusal and full guest output through the public SDK. | Source consumer | `ctest --test-dir build/macos-player-sdk --no-tests=error --output-on-failure --verbose -R '^muhtari_(session|frame_boundaries|oracle_negative_control)$'` | Existing, extended here | Passed |
| 03-02-02 | 02 | 2 | VERIFY-02, REG-01 | T-03-04 | The moved consumer proves the same signal, a report without the Select observation is rejected, and the default-off package has no Muhtari profile. | Installed consumer and evidence | `sh tests/installed-consumer/relocate-consumer.sh --muhtari-session` and `ctest --test-dir build/check --no-tests=error --output-on-failure --verbose -R '^(muhtari_package_modes|required_result_controls)$'` | Existing, extended here | Passed |
| 03-03-01 | 03 | 3 | REG-01 | T-03-07 | API 8 NTSC and PAL both refuse Select and preserve valid pending input. | Unsupported profile regression | `./scripts/check-muhtari-api8.sh --focus profile` | Existing, extended here | Passed |
| 03-03-02 | 03 | 3 | REG-01 | T-03-08 | The SDK guide, docs validator and executable example reflect the normal API 7 NTSC input mask and scope. | SDK contract and example | `cmake -P cmake/CheckContract.cmake` and `ctest --test-dir build/macos-player-sdk --no-tests=error --output-on-failure -R '^muhtari_example$'` | Existing, extended here | Passed |
| 03-04-01 | 04 | 4 | HOST-04, VERIFY-03, REG-01 | T-03-05, T-03-06 | The session consumes only on real guest progress, coalesces repeats and clears on terminal stop or replacement. | Native session integration | `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|host_timing)$'` | Existing, extended here | Passed |
| 03-04-02 | 04 | 4 | HOST-03, HOST-04, VERIFY-03 | T-03-05 | The actual AppKit command validates state and invokes the serialized Select pulse. | Native menu integration | `./scripts/check-macos-player.sh --tests '^native_open_retry$'` | Existing, extended here | Passed |
| 03-04-03 | 04 | 4 | DOC-02, REG-01 | T-03-06 | Player guidance, fixture-free installed product, native regressions and PAL absence match the approved boundary. | Docs and canonical regression | `./scripts/check-macos-player.sh --docs`, `./scripts/check.sh` and `./scripts/check-macos-player-pal.sh --tests '^host_pal_view$'` | Existing, extended here | Passed |

Run each task's compiler, configuration and focused checks in the order specified in its plan. This table names the primary evidence commands.

The pinned Muhtari embedding guide documents 800 or 801 audio samples per full NTSC frame. The frame code carries the remainder forward when it divides `audio_rem + elapsed * sample_num` by `sample_den`. A full guest image match identifies the Select pin state. The first trial matched all three complete images (`0x35/0x62/0x35`) and both negative controls produced their intended ordinary mismatches, but its 801-only threshold rejected the documented `801/801/800` cadence. The corrected 800-or-801 criterion passed the focused rerun. See [the source rationale](03-RESEARCH.md#first-gate-exact-core-guest-timing) and [the gate receipt](03-SELECT-GATE.md).

---

## Wave 0 Requirements

- [x] Plan 01 supplies its own fixture, probe and independent oracle as the first executable gate. Establish both negative controls before the later waves can run.
- [x] Existing infrastructure covers CMake/CTest and the pinned Muhtari source; no new dependency or test framework is needed.

---

## Manual-Only Verifications

All phase behaviors have automated verification. No human-run test is required for this phase.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verification or a Wave 0 dependency.
- [x] Sampling continuity: no three consecutive implementation tasks lack automated verification.
- [x] Wave 0 covers the direct-core fixture and probe before public exposure.
- [x] No watch-mode flags.
- [x] Focused feedback latency measured after first run.
- [x] `nyquist_compliant: true` set in frontmatter after plan verification.

**Approval:** complete; all planned checks passed.

## Validation Audit 2026-11-19

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
