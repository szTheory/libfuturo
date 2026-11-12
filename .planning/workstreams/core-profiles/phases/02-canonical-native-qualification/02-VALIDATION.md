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
| **Measured current runtime** | Focused contract pair: 17.00 seconds. Full unfiltered route: 79.33 seconds of CTest time; configure 1 second, build 1 second, install 0 seconds. |

## Sampling Rate

- **After each focused contract change:** Run the corresponding existing CTest; combine the documentation and result-control tests after both changes.
- **After each plan wave:** Run the focused pair if it covers changed behavior; avoid a full route until the final relevant source change.
- **Before phase verification:** Run the unfiltered `./scripts/check-muhtari-api8.sh` once on macOS arm64 after final edits.
- **Max feedback latency:** 17.00 seconds for the current focused pair; 79.33 seconds of CTest time for the current unfiltered route.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 02-01 | 1 | CI-01, DOC-01 | T-02-01, T-02-02 | Missing source/installed PAL registration and a skipped PAL JUnit testcase cannot produce accepted evidence; rendered PAL claims remain exact and scoped. | CMake mutation contracts | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$'` | Existing tests; add only direct PAL mutations and scoped PAL documentation controls. | ✅ pass — both tests ran; 23.84 seconds. |
| 02-01-02 | 02-01 | 1 | CI-01, DOC-01 | T-02-03 | The unfiltered source and relocated-installed API 8 route and required result checks pass on macOS arm64; source/artifact identities are recorded. | Public consumer integration | `./scripts/check-muhtari-api8.sh` | Existing canonical route. | ✅ local pass — current route 17/17 CTests; 79.33 seconds CTest time; PAL fixture identity independently bound. |

Native Linux/x86_64 and hosted exact-source qualification remain externally gated; no macOS, emulated, focused, or stale-source result can satisfy that evidence requirement.

## Execution Results

- The plan's original focused and full route results are historical. Quick `261111-pcs` corrected the PAL identity binding, removed the PAL/NTSC size coupling, and added a line-boundary spoof control after code review.
- Current focused pair: `muhtari_api8_docs_contract` and `muhtari_api8_result_controls` passed 2/2 in 17.00 seconds. It includes independent PAL/NTSC size validation and rejects an identity marker embedded in unrelated log text.
- Current unfiltered `./scripts/check-muhtari-api8.sh` route passed 17/17 CTests on Darwin arm64: run ID `api8-20261111T235435Z-37076`; configure 1 second, build 1 second, install 0 seconds, CTest 79.33 seconds. The source and relocated-installed PAL tests both ran and passed; required-result validation reported qualification for both routes.
- Source identity: pre-route commit `98f935c99ad2fcb3b55b0d3779d5b27937422be1`; worktree fingerprint `sha256:1c2e6fb02ece7b53a3909ddc0794abf93b1933a7246370cdce49af5eb9f4a7b4`. The tested working tree included the subsequently committed parser fix `4fb7d1c4c991c7e2e8a4c7d22be3e07fc9c7b34`; the source-worktree fingerprint identifies those exact bytes. This is local evidence and does not establish a hosted source/ref/workflow match.
- PAL evidence reports: `build/muhtari-api8/evidence/api8-20261111T235435Z-37076/source-route.report`, `installed-route.report`, `required-results.tsv`, and paired CTest/JUnit records. Both reports bind PAL to five matching standalone identity records in their own logs, separately from the NTSC snapshot digest. The reports also hash the PAL consumer source, executable and oracle artifacts for source and relocated-installed routes.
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
- [x] Full local evidence-integrity coverage is complete; the historical PAL fixture digest report-field caveat is closed by Quick `261111-pcs`.
- [ ] Native Linux/x86_64 and hosted exact-source qualification are complete.

**Approval:** Local checks and PAL fixture identity integrity are verified. Phase validation remains partial only because native Linux/x86_64 and hosted exact-source qualification are pending.
