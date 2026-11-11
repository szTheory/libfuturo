---
phase: "02"
slug: "canonical-native-qualification"
status: partial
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
| **Estimated runtime** | Focused contract pair: 23.84 seconds. Full unfiltered route: 97.52 seconds of CTest time; configure 2 seconds, build 2 seconds, install 0 seconds. |

## Sampling Rate

- **After each focused contract change:** Run the corresponding existing CTest; combine the documentation and result-control tests after both changes.
- **After each plan wave:** Run the focused pair if it covers changed behavior; avoid a full route until the final relevant source change.
- **Before phase verification:** Run the unfiltered `./scripts/check-muhtari-api8.sh` once on macOS arm64 after final edits.
- **Max feedback latency:** 23.84 seconds for the final focused pair; 97.52 seconds of CTest time for the final unfiltered route.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 02-01 | 1 | CI-01, DOC-01 | T-02-01, T-02-02 | Missing source/installed PAL registration and a skipped PAL JUnit testcase cannot produce accepted evidence; rendered PAL claims remain exact and scoped. | CMake mutation contracts | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$'` | Existing tests; add only direct PAL mutations and scoped PAL documentation controls. | ✅ pass — both tests ran; 23.84 seconds. |
| 02-01-02 | 02-01 | 1 | CI-01, DOC-01 | T-02-03 | The unfiltered source and relocated-installed API 8 route and required result checks pass on macOS arm64; source/artifact identities are recorded. | Public consumer integration | `./scripts/check-muhtari-api8.sh` | Existing canonical route. | ✅ local pass with one report-field caveat — 17/17 CTests; 97.52 seconds CTest time. |

Native Linux/x86_64 and hosted exact-source qualification remain externally gated; no macOS, emulated, focused, or stale-source result can satisfy that evidence requirement.

## Execution Results

- Focused pair: `muhtari_api8_docs_contract` and `muhtari_api8_result_controls` both passed in 23.84 seconds. This includes the PAL visible-section documentation mutations and the three new source registration, installed registration, and installed JUnit-status refusal controls.
- One final unfiltered `./scripts/check-muhtari-api8.sh` run passed on Darwin arm64: run ID `api8-20261111T225041Z-16009`; configure 2 seconds, build 2 seconds, install 0 seconds, and 17/17 CTests in 97.52 seconds. The source and relocated-installed PAL tests both ran and passed. Required-result validation reported qualification for both routes.
- Source identity: commit `00822d0500ccfa7cf160200ed8c0279e5234360d`; worktree fingerprint `sha256:fba0082d2923f7da8211a1dbfc91f2ad2178abedab58579d3a3df31adc44a1a7`; build fingerprint `sha256:02a74b67158335ae93deee02c70c12bc4490adc046fcc0ff13d771a058a703`.
- Evidence reports: `build/muhtari-api8/evidence/api8-20261111T225041Z-16009/source-route.report`, `installed-route.report`, `required-results.tsv`, and paired CTest/JUnit records. They identify Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state format 1, `muhtari-pal-v1`, and `muhtari-pal-joystick-default`; the PAL consumer source/binary/oracle are separately hashed for source and relocated-installed routes.
- **Report-field caveat:** `pal_fixture_sha256` in both reports is copied from the first `muhtari_api8_fixture_identity` line in the combined CTest log, emitted by the NTSC snapshot fixture test. The PAL consumer constructs its input with `lf_build_muhtari_fixture`, while the snapshot fixture builder starts with that base fixture and then overwrites its title and ROM. The report therefore labels the snapshot fixture digest as PAL's generated-input digest. The route does bind the PAL consumer source and executable, so its fixture-generation code is identifiable; the PAL input digest itself is not measured by this field. See [`deferred-items.md`](./deferred-items.md). The route script and production result validator were explicit read-only scope, so they were not changed here.
- Phase 1's API 7/default-off evidence is reused unchanged; no API 7 rerun was made. No hosted CI was dispatched.
- Native Linux/x86_64 and hosted exact-source qualification remain pending. The maintainer must establish an authorized ref containing the exact final source and selected workflow; the agent then validates that binding and runs the existing native Linux workflow. No maintainer UAT is required.

The report-field caveat and external Linux/hosted gate keep phase validation and milestone acceptance open. The successful local route is not hosted or native Linux evidence.

## Wave 0 Requirements

Existing CMake/CTest, validator mutation helpers, documentation validator, and required CTest inventory cover the phase. No fixture, framework, or dependency installation is needed.

## Manual-Only Verifications

All in-scope local behavior is agent-verifiable. No maintainer-run UAT is required. Native Linux/hosted evidence is unavailable until the exact-source/ref/workflow mapping gate opens; it is not a manual UAT task.

## Validation Sign-Off

- [x] All plan tasks have an automated verify command or an explicit external gate.
- [x] Sampling continuity has no three consecutive tasks without automated verification.
- [x] Wave 0 covers all missing test infrastructure references.
- [x] No watch-mode flags are used.
- [ ] Full evidence-integrity coverage is complete; the PAL fixture digest report-field caveat remains open.
- [ ] Native Linux/x86_64 and hosted exact-source qualification are complete.

**Approval:** Local checks recorded; phase validation remains partial pending correction or explicit resolution of the PAL fixture digest field and the separate native Linux/hosted gate.
