---
phase: "02"
slug: "canonical-native-qualification"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-11"
---

# Phase 02 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake script contracts and CTest; public source and relocated-installed consumer route |
| **Config file** | Root `CMakeLists.txt`; existing API 8 CTest registration |
| **Quick run command** | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$'` |
| **Full suite command** | `./scripts/check-muhtari-api8.sh` (unfiltered) |
| **Estimated runtime** | Not measured for the Phase 2 edits; use the focused pair during iteration and record the full-route timing once. |

## Sampling Rate

- **After each focused contract change:** Run the corresponding existing CTest; combine the documentation and result-control tests after both changes.
- **After each plan wave:** Run the focused pair if it covers changed behavior; avoid a full route until the final relevant source change.
- **Before phase verification:** Run the unfiltered `./scripts/check-muhtari-api8.sh` once on macOS arm64 after final edits.
- **Max feedback latency:** Not measured for these Phase 2 contract checks; report measured duration from the first focused run.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-* | Phase 2 | 1 | CI-01 | — | Missing source/installed PAL registration and a skipped PAL JUnit testcase cannot produce accepted required evidence. | CMake mutation contract | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^muhtari_api8_result_controls$'` | Existing test; add only direct PAL mutations. | ⬜ pending |
| 02-* | Phase 2 | 1 | DOC-01 | — | Rendered PAL profile claims state the selected identity, exact output bounds, local verified target, pending Linux/hosted targets, unsupported snapshots/media operations, and hardware/gameplay limits; overclaims are rejected. | CMake documentation contract | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^muhtari_api8_docs_contract$'` | Existing validator and contract test. | ⬜ pending |
| 02-* | Phase 2 | Final | CI-01, DOC-01 | — | The unfiltered source and relocated-installed API 8 route and all required result checks pass on macOS arm64; reports bind the tested source and artifacts. | Public consumer integration | `./scripts/check-muhtari-api8.sh` | Existing canonical route. | ⬜ pending |

Native Linux/x86_64 and hosted exact-source qualification remain externally gated; no macOS, emulated, focused, or stale-source result can satisfy that evidence requirement.

## Wave 0 Requirements

Existing CMake/CTest, validator mutation helpers, documentation validator, and required CTest inventory cover the phase. No fixture, framework, or dependency installation is needed.

## Manual-Only Verifications

All in-scope local behavior is agent-verifiable. No maintainer-run UAT is required. Native Linux/hosted evidence is unavailable until the exact-source/ref/workflow mapping gate opens; it is not a manual UAT task.

## Validation Sign-Off

- [ ] All plan tasks have an automated verify command or an explicit external gate.
- [ ] Sampling continuity has no three consecutive tasks without automated verification.
- [ ] Wave 0 covers all missing test infrastructure references.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set only after required automated coverage is implemented and checked.

**Approval:** Pending plan review and automated phase verification.
