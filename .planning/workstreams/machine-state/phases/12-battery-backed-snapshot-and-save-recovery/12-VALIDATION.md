---
phase: "12"
slug: "battery-backed-snapshot-and-save-recovery"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-05"
---

# Phase 12 — Validation Strategy

> Draft validation contract for the exact local macOS arm64 battery-backed snapshot route.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, CTest |
| **Config files** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| **Focused source command** | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure -R 'nesturbator_(snapshot|save)'` |
| **Installed-consumer command** | `./scripts/check.sh` — source and relocated installed consumers plus identity-bound required-result validation |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | Phase 11 CTest baseline: 129.22 seconds. Phase 12 full-route runtime is not yet measured. |

---

## Sampling Rate

- **After snapshot/adapter task commits:** Run the focused source build and CTest command above.
- **After consumer, relocation, result-validator, or contract changes:** Run `./scripts/check.sh`.
- **Before phase verification:** Run `./scripts/check.sh` after the final implementation change.
- **Max feedback latency:** Phase 11 CTest baseline was 129.22 seconds; measure the Phase 12 route and update this record if it materially differs.

---

## Requirement Verification Map

| Requirement | Observable behavior and oracle | Test type | Automated command | Coverage status |
|-------------|--------------------------------|-----------|-------------------|-----------------|
| SNAP-06 / SNAP-07 | Public consumer captures and restores the generated battery-backed MMC1 fixture in the same process, instance, and successful-load session; literal continuation, video, audio, and complete battery bytes match. | Source and relocated installed consumers | `./scripts/check.sh` | Pending plan and implementation |
| SNAP-08 | Malformed, truncated, and incompatible snapshots are refused; continuation, complete battery bytes, generation, and exact host acknowledgment remain unchanged. | Source and relocated installed consumers; required-result negative controls | `./scripts/check.sh` | Pending plan and implementation |
| SAVE-07 | Changed restore reports the accepted profile-specific generation delta and `lf_copy_media` returns the exact restored battery span. | Public consumer assertion | `./scripts/check.sh` | Pending plan and implementation |
| SAVE-08 | A pre-rename staging failure preserves the previously selected payload and acknowledgment; successful replacement reopens a distinct restored payload. | Host save transaction integration | `./scripts/check.sh` | Pending plan and implementation |
| QUAL-01 | Source and relocated installed consumers bind results to the exact core release/source, profile/configuration, fixture, macOS arm64 target, and installed artifacts; wrong oracle, identity mismatch, or missing/failed evidence rejects qualification. | CTest, relocation report, required-result controls | `./scripts/check.sh` | Pending plan and implementation |
| DOC-01 | Public declaration, shared contract, Nesturbator profile, and traceability checks agree on battery restore effects, host acknowledgment, and same-session limits. | Contract traceability | `./scripts/check.sh` | Pending plan and implementation |

## Plan-Task Verification Map

Populate this map from the finalized PLAN.md task IDs and waves before phase execution. Each task must have an executable verification command with an observable failure condition; source and installed consumer evidence remain required for qualification.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| To assign from finalized plans | — | — | SNAP-06–08, SAVE-07–08, QUAL-01, DOC-01 | Per plan | Preserve state/media/save evidence and fail closed on invalid evidence | Integration | `./scripts/check.sh` | Yes | Pending |

---

## Wave 0 Requirements

- [ ] Add the battery-backed same-session snapshot and save-recovery journey to both public consumers.
- [ ] Add independent literal progress, video, audio, and complete media expectations for the generated battery fixture.
- [ ] Extend required result rows, relocation evidence, exact-identity validation, and wrong-oracle / identity-mismatch / missing-proof controls.
- [ ] Extend contract traceability checks for shared media semantics and the Nesturbator-specific generation effect.

---

## Manual-Only Verifications

None. All behavior in the accepted local macOS arm64 scope is agent-verifiable. Other platforms, hosted CI, hardware, and release/publication work are outside this phase.

---

## Validation Sign-Off

- [ ] All finalized tasks have an `<automated>` verify command and observable failure condition.
- [ ] Every plan wave has automated verification.
- [ ] Wave 0 covers the required consumer harness and evidence controls.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set only after the final implementation checks pass.

**Approval:** pending implementation and final validation
