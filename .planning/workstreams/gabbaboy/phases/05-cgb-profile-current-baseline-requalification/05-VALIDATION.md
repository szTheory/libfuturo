---
phase: "05"
slug: "cgb-profile-current-baseline-requalification"
status: blocked
nyquist_compliant: false
wave_0_complete: true
created: "2026-11-14"
---

# Phase 05 — Validation Strategy

> Current-source qualification contract for the GabbaBoy CGB profile.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest |
| **Config file** | `CMakeLists.txt`; canonical config is in `scripts/check.sh` |
| **Quick run command** | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'` |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | 171 seconds; canonical command exited 1 because the child sandbox could not be applied |

## Sampling Rate

- **After each implementation task:** Run the smallest CGB source CTest matching the changed behavior; build `gabbaboy_source_consumer` first when its source or fixtures change.
- **Before any full native relocation route:** Run the exact-source CGB build and three-test source preflight above, plus the MBC5 relocation preflight when relocation staging or save helpers change.
- **After the final plan wave:** Run `./scripts/check.sh` once against the final worktree.
- **Max feedback latency:** Keep source checks under one minute where practical; measure the first full canonical run rather than guessing.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 05-01 source | 05-01 | 1 | PROFILE-09, CONTENT-03, OUTPUT-04, REFUSAL-01 | T-05-06 | Invalid content and spans refuse before mutation; guest and caller spans remain intact | source consumer | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'` | ✅ | ✅ passed |
| 05-02 installed preflight | 05-02 | 2 | CONS-05, COMPAT-05, CHECK-01 | T-05-06, T-05-SC | Relocation staging and 19-test marker are consistent; child denies checkout/build access | installed preflight + result controls | `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check`; `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake` | ✅ | ✅ passed |
| 05-03 Task 1 | 05-03 | 3 | DOC-05 | T-05-06 | Support claim stays within pinned model, generated fixtures, RGB24 mapping, and explicit limits | contract + documentation | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P cmake/CheckContract.cmake && git diff --check -- docs/gabbaboy-profile.md docs/support/gabbaboy-cgb-v1.md cmake/CheckContract.cmake` | ✅ | ✅ passed |
| 05-03 Task 2 | 05-03 | 3 | CONS-05, COMPAT-05, CHECK-01 | T-05-06, T-05-SC | Installed consumer must deny checkout/build access and bind current source/package identities | canonical source + installed consumer | `./scripts/check.sh` (one invocation; 171s; exit 1) | ✅ | ❌ blocked: sandbox denied child launch; 80 required results, 15 failed |

## Wave 0 Requirements

Existing CMake/CTest and generated fixture infrastructure cover the phase requirements. Plan 02 reconciled the installed inventory to 19 and its 16/19 result controls passed. The final canonical run passed the source CGB cases, but the host refused child `sandbox-exec` for relocated consumers; current installed evidence and the accepted exact-source identity pair remain missing.

## Manual-Only Verifications

Review the profile guide and support ledger for accurate software-model and scope language. Hardware, perceptual, retail-game, and other-platform behavior are explicitly outside this phase and are not claimed.

## Validation Sign-Off

- [x] Every planned task has an automated verify command or documented reason it is manual
- [x] Sampling continuity: no 3 consecutive tasks without automated verification
- [x] Wave 0 preflight covers the CGB source scenarios
- [x] No watch-mode flags
- [x] Feedback latency is measured for the canonical run
- [ ] `nyquist_compliant: true` set after execution and validation

**Approval:** blocked — the one final canonical invocation failed before it established relocated consumer isolation; do not claim qualification from source-only results.
