---
phase: "02"
slug: cgb-public-consumer-qualification
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-13"
---

# Phase 2 — Validation Strategy

> Executable verification map for the selected source and relocated installed consumer route.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake and CTest; public C consumers and CMake evidence validators |
| **Config file** | `CMakeLists.txt`; `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | `cmake --build build/check --target gabbaboy_source_consumer && ctest --test-dir build/check --output-on-failure -R '^gabbaboy_cgb_source_'` |
| **Full suite command** | `./scripts/check.sh && ./scripts/check-muhtari-api8.sh` |
| **Observed runtime** | About 6–7 minutes for `scripts/check.sh`, plus about 75 seconds for the API 8 route on this local macOS arm64 host |

## Sampling Rate

- **After each implementation task:** Run the relevant focused GabbaBoy source-consumer CTest case(s); avoid rerunning the canonical route for every task.
- **After the implementation wave:** Run the complete source and relocated installed GabbaBoy route, including negative controls.
- **Before phase close:** Run `./scripts/check.sh` once, then `./scripts/check-muhtari-api8.sh` once.
- **Max feedback latency:** Keep routine feedback to the focused CTest selection; final full-suite duration is recorded separately.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 02-01 | 1 | PROFILE-04, PROFILE-05, OUTPUT-01, OUTPUT-02 | T-02-01, T-02-02 | Public CGB selection and checked RGB24 conversion with independent output oracle | Source consumer | `cmake --build build/check --target gabbaboy_source_consumer && ctest --test-dir build/check --output-on-failure -R '^gabbaboy_cgb_source_session$'` | `gabbaboy_source_consumer`; `gabbaboy_cgb_source_session` | ✅ pass |
| 02-01-02 | 02-01 | 1 | PROFILE-04, OUTPUT-01 | T-02-03 | Fixture rights/digest and source report bind the selected profile to the pinned source | Source consumer | `cmake --build build/check --target gabbaboy_source_consumer && ctest --test-dir build/check --output-on-failure -R '^gabbaboy_cgb_source_session$'` | Existing fixture/oracle/report path | ✅ pass |
| 02-02-01 | 02-02 | 2 | PROFILE-06, OUTPUT-03 | T-02-04 | Header/content and unsupported media/snapshot operations fail closed; copy/capture destinations stay unchanged and next advance matches control | Public consumer refusal cases; reused by installed route | `cmake --build build/check --target gabbaboy_source_consumer && ctest --test-dir build/check --output-on-failure -R '^gabbaboy_cgb_source_refusals$'` | `gabbaboy_source_consumer`; `gabbaboy_cgb_source_refusals` | ✅ pass |
| 02-02-02 | 02-02 | 2 | PROFILE-05, OUTPUT-01, OUTPUT-02, OUTPUT-03 | T-02-05, T-02-06 | Checked video/audio boundaries, untouched spans, complete stereo and measured frame/tail bounds | Public consumer boundary and oracle cases | `cmake --build build/check --target gabbaboy_source_consumer && ctest --test-dir build/check --output-on-failure -R '^(gabbaboy_cgb_source_boundaries|gabbaboy_source_oracle_controls)$'` | `gabbaboy_source_consumer`; CGB boundary and paired wrong-oracle controls | ✅ pass |
| 02-03-01 | 02-03 | 3 | CONS-02, CI-02 | T-02-07, T-02-08 | Relocated consumer proves same fixture/profile and cannot resolve checkout/build paths | Installed consumer route | `ctest --test-dir build/check --output-on-failure -R '^gabbaboy_installed_consumer$'` | The registered outer test relocates the package and runs nine downstream tests | ✅ pass |
| 02-03-02 | 02-03 | 3 | COMPAT-02, CI-02 | T-02-08 | Paired identity validator rejects stale/substituted CGB evidence and preserves old required routes | Required-result and negative controls | `ctest --test-dir build/check --output-on-failure -R '^(gabbaboy_result_controls|gabbaboy_package_modes|gabbaboy_package_controls)$'` | Existing validator/control harness; CGB identity and oracle mutations | ✅ pass |
| 02-03-03 | 02-03 | 3 | DOC-02, COMPAT-02, CI-02 | T-02-09 | Public guide/support record limit claims to the local fixture-level profile proof | Final local routes | `./scripts/check.sh && ./scripts/check-muhtari-api8.sh` | Existing canonical scripts; CGB result inventory | ✅ pass |

## Wave 0 Requirements

- [x] Extend the existing public consumer with native-CGB and compatibility fixtures, independent RGB/input/progress/audio literals, mode/content refusals and buffer/timing boundaries.
- [x] Add distinct required CGB source/installed result rows and identity/negative controls while retaining existing DMG rows and route isolation.

## Manual-Only Verifications

All phase behaviors have automated verification. The selected claim is limited to generated fixtures and the pinned software profile; no subjective color/audio judgment or physical hardware check is required.

## Validation Sign-Off

- [x] Planner maps each requirement to concrete task IDs and executable checks.
- [x] Every task has an automated verify command and an observable failure signal.
- [x] Sampling continuity: no three consecutive tasks without automated verify.
- [x] Wave 0 supplies any missing CGB consumer/fixture tests.
- [x] Final canonical API 7/default-off + GabbaBoy route and API 8 NTSC/PAL route pass.
- [x] `nyquist_compliant: true` set after the plan's checks are validated.

## Final Verification Evidence

- `./scripts/check.sh`: 55/55 CTests passed and the required-result validator accepted all 68 rows. Configure/build/CTest took 2/4/244 seconds. The three additional relocated routes took 45/34/23 seconds; full identity and evidence validation passed.
- `./scripts/check-muhtari-api8.sh`: 17/17 CTests passed; configure/build/install/CTest took 1/1/0/72.45 seconds.
- The installed macOS host route passed with checkout/build access denied for filesystem-isolated cases. The three argument-driven LaunchServices cases (`native_window_smoke`, `native_open_retry`, `native_lifecycle`) ran in an unsandboxed subset and were merged into canonical JUnit order. The host evidence validator requires both stages.
- One initial final attempt passed all 55 CTests but failed because the expected marker inventory omitted the new `launchservices-stage` marker. The focused `required_result_controls` test passed after the marker update, and the final canonical rerun passed all 55 tests and all 68 required rows.
- No hosted CI was dispatched because there is no exact tested-source/ref binding. Docker would not reproduce the native AppKit/AudioToolbox/LaunchServices route; no container, cache, sharding, or workflow change was justified by this local evidence.

## Spec-less Edge Probe Resolutions

- PROFILE-04/05/OUTPUT-01/02/03/CONS-02/CI-02 boundary cases are resolved by exact fixture/profile limits, minimum RGB stride and computed extent, exact/one-byte-short capacities, complete stereo pairs, overflow rejection, and matched source/installed evidence checks listed above.
- RGB555 precision is exact channel bit expansion with no rounding. Checked extent multiplication/addition overflow is rejected before core progress or caller writes.
- PROFILE-06 idempotency is a bounded assumption: one rejected replacement is tested for preservation; this phase adds no repeated-load contract.
- PROFILE-06 concurrency and COMPAT-02 interruption are bounded assumptions: no new atomic interruption or concurrent mutable-session guarantee is added.
- OUTPUT-01, OUTPUT-02 and DOC-02 unclassified probes are manually resolved by their generated fixture RGB/frame/input/audio oracle, public-consumer boundary, and explicit local-only support record respectively.

**Approval:** Executed under the maintainer's standing autonomous phase authorization; all selected acceptance behavior has agent-run evidence, so no maintainer UAT is needed.

## Validation Audit 2026-11-13

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
