---
phase: 01-dmg-public-consumer-qualification
verified: 2026-11-12T19:16:11Z
status: passed
score: 6/6 must-haves verified
behavior_unverified: 0
human_verification: []
nyquist_compliant: true
security_status: verified
---

# Phase 1: DMG Public Consumer Qualification Verification

**Phase goal:** A host integrator can use one explicitly selected GabbaBoy DMG profile through the public LibFuturo source and installed artifacts, with predictable frame/input/output behavior and truthful local limits.

**Result:** Passed for the selected generated-ROM route on macOS arm64. No user-run UAT is needed.

## Goal achievement

| # | Observable truth | Status | Evidence |
|---|---|---|---|
| 1 | The opt-in profile exposes the pinned GabbaBoy v0.3.0 identity, DMG configuration, input mask, frame timing, indexed shades, stereo audio and bounded capabilities without claiming CGB or persistence. | Verified | Source and installed consumer assertions in the canonical CTest log; profile guide and contract checks. See `evidence/plan06-canonical/ctest-output.log` and `docs/gabbaboy-profile.md`. |
| 2 | A public source consumer loads the project-generated ROM, applies advance-start input, advances frames and matches independent progress, pixel and stereo-audio expectations. | Verified | The seven source tests pass in `evidence/plan06-canonical/source-route.report`; fixture provenance and literal oracle are under `tests/fixtures/gabbaboy/`. |
| 3 | The relocated installed package reproduces the public behavior without checkout, build or staging access, and its outputs and package identity are independently checked. | Verified | Six installed tests pass in `evidence/plan06-canonical/installed-route.report`; the report records the moved-prefix consumer and unsanitized link. |
| 4 | Refusals, STOP wake, content and output boundaries, continuation preservation, and deliberate wrong-oracle controls fail closed through the consumer boundary. | Verified | Source and installed CTest cases and required-result mutation controls pass in the canonical evidence bundle. |
| 5 | The default-off package and existing API 7/default-off and API 8 NTSC/PAL behavior remain intact, with mandatory route results in the existing canonical check. | Verified | `bash scripts/check.sh` passed 51/51 CTests and 64/64 required results. `bash scripts/check-muhtari-api8.sh` passed 17/17 CTests with source and relocated NTSC/PAL consumers. |
| 6 | Public guidance, generated fixture rights/provenance and audio sample-count semantics match the implemented behavior and state only the qualified target. | Verified | `contract_traceability`, profile documentation, fixture provenance, and notice controls passed; the clean code review is in `01-REVIEW.md`. |

**Score:** 6/6 observable truths verified.

## Requirements coverage

| Requirement | Source plans | Status | Evidence |
|---|---|---|---|
| PROFILE-01 | 01-01, 01-02, 01-06 | Satisfied | Exact profile/configuration metadata, supported capabilities, timing, shade and audio formats are asserted in the source and installed consumers. |
| PROFILE-02 | 01-01, 01-02, 01-03, 01-06 | Satisfied | Generated-ROM frame, input, independent video/audio and guest-progress assertions pass in both routes. |
| PROFILE-03 | 01-01, 01-03, 01-04, 01-06 | Satisfied | Refusal, bounds and live-state/output-preservation cases pass with wrong-oracle controls. |
| CONS-01 | 01-01, 01-03, 01-04, 01-05, 01-06 | Satisfied | Source and relocated installed reports bind the same commit, declared-build-input fingerprint, core, fixture, profile and build identity. |
| COMPAT-01 | 01-02, 01-03, 01-04, 01-05, 01-06 | Satisfied locally | Default-off and existing API 7/API 8 regressions passed; public structs were not changed. |
| CI-01 | 01-05, 01-06 | Satisfied locally | The existing `scripts/check.sh` path requires the new source/installed results and mutation controls; the established workflow topology was retained. No hosted run is claimed. |
| DOC-01 | 01-01, 01-02, 01-04, 01-06 | Satisfied | Profile, stereo scalar-count, fixture-rights, notices and target-limit guidance pass their contract checks. |

All seven traceability IDs occur in phase summary `requirements-completed` records. No requirement is orphaned. The workstream registry is reconciled at milestone closeout.

## Source and installed identity

The canonical route captured LibFuturo commit `e3b06da215411579f9b290350d86dda9dce5de71` and declared-build-input fingerprint `88cf5874a460b2f2b6652a210a844bfa4bdfe78b072bcd91cd5c29af4538dcbd`. The source and installed GabbaBoy reports agree on that pair, core commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, profile/configuration, fixture digest and build identity. After implementation commit `12c79f3`, the recorded build-input fingerprint remained the same, so the committed code inputs match the tested inputs.

The aggregate `verification-identity.txt` also records `8c1b0df…` under the same generic fingerprint key. This is a different identity scope: it is copied from the Nesturbator battery-snapshot report and hashes the whole tracked-worktree diff; GabbaBoy’s `88cf…` hashes declared build inputs. `scripts/check.sh` checks its build-input fingerprint before and after the canonical run and passes it to the GabbaBoy result validator. The integration audit confirms this is a field-name/scope ambiguity, not an inconsistent GabbaBoy pair. See [the integration audit](01-INTEGRATION.md).

## Verification evidence

| Command | Retained result | Evidence |
|---|---|---|
| `bash scripts/check.sh` | Pass; 51/51 CTests and 64/64 required results | [`evidence/plan06-canonical/`](evidence/plan06-canonical/) |
| `bash scripts/check-muhtari-api8.sh` | Pass; 17/17 CTests; source and relocated NTSC/PAL routes | [`evidence/plan06-api8/`](evidence/plan06-api8/) |
| Focused API 8 relocation tuple contract, shell syntax and diff checks | Pass, recorded after the tuple correction and before the final full routes | [qualification record](01-QUALIFICATION.md) |

These are preserved results from the final relevant runs; no tests were rerun for this verification. The implementation review is clean after its recorded fixes. No hosted CI result is claimed.

## Limits and remaining work

Qualification covers the generated ROM and local macOS arm64 source/relocated-installed paths only. It does not establish retail-game breadth, hardware accuracy, CGB, persistence, snapshots for GabbaBoy, other platforms, browser support or hosted CI. This milestone produces an SDK/static core and test consumers, not a user-facing `.app`; there is no Applications installation or launch smoke to perform. No software release, tag or publication was selected.

**Human verification:** None required. All selected milestone acceptance behavior has agent-run evidence.

**Nyquist coverage:** Compliant. All 12 plan tasks map to existing automated checks in [01-VALIDATION.md](01-VALIDATION.md); no new test files or maintainer-run checks were needed.

**Security:** [01-SECURITY.md](01-SECURITY.md) verifies 19/19 declared threats at ASVS L1 with zero open threats. The known in-process trust boundary remains explicit.

**Verifier:** The agent, by review of the six plan summaries, retained reports and tests, integration audit, and code review. No additional checks were run.
