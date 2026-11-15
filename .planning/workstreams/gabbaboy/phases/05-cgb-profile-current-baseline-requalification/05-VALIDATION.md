---
phase: "05"
slug: "cgb-profile-current-baseline-requalification"
status: draft
nyquist_compliant: false
wave_0_complete: false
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
| **Estimated runtime** | Not measured for the current dirty baseline; record the final run duration |

## Sampling Rate

- **After each implementation task:** Run the smallest CGB source CTest matching the changed behavior; build `gabbaboy_source_consumer` first when its source or fixtures change.
- **Before any full native relocation route:** Run the exact-source CGB build and three-test source preflight above, plus the MBC5 relocation preflight when relocation staging or save helpers change.
- **After the final plan wave:** Run `./scripts/check.sh` once against the final worktree.
- **Max feedback latency:** Keep source checks under one minute where practical; measure the first full canonical run rather than guessing.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| TBD after planning | TBD | TBD | PROFILE-09, CONTENT-03, OUTPUT-04, REFUSAL-01 | TBD | Invalid content and spans are rejected before mutation; guest and caller spans remain intact | source consumer | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'` | ✅ | ⬜ pending |
| TBD after planning | TBD | TBD | CONS-05, COMPAT-05, CHECK-01 | TBD | Relocated process cannot read or write checkout/build paths; MBC1/MBC5 routes remain covered | installed consumer + canonical | `./scripts/check.sh` | ✅ | ⬜ pending |
| TBD after planning | TBD | TBD | DOC-05 | TBD | Docs state the tested software model and explicit support limits | documentation | `git diff --check` plus documentation review | ✅ | ⬜ pending |

## Wave 0 Requirements

Existing CMake/CTest and generated fixture infrastructure cover the phase requirements. Before the full canonical route, use the cheap source preflight and reconcile the installed consumer test-count marker: `scripts/check.sh` currently expects 16 while CMake and the relocation runner emit 19.

## Manual-Only Verifications

Review the profile guide and support ledger for accurate software-model and scope language. Hardware, perceptual, retail-game, and other-platform behavior are explicitly outside this phase and are not claimed.

## Validation Sign-Off

- [ ] Every planned task has an automated verify command or documented reason it is manual
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification
- [ ] Wave 0 preflight covers the CGB source scenarios
- [ ] No watch-mode flags
- [ ] Feedback latency is measured for the canonical run
- [ ] `nyquist_compliant: true` set after execution and validation

**Approval:** pending
