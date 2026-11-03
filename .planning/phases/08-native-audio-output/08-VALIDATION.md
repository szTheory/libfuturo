---
phase: "08"
slug: "native-audio-output"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-03"
---

# Phase 08 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake / CTest; C17 and Objective-C in the installed macOS host consumer |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `./scripts/check.sh` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Existing baseline is about 2 minutes; added AVFAudio setup and live output time are unmeasured and must be recorded on first run. |

---

## Sampling Rate

- **After every task commit:** Run `./scripts/check.sh`; use a focused CTest only when it runs against the same fresh relocated consumer artifacts.
- **After every plan wave:** Run `./scripts/check.sh`.
- **Before `$gsd-verify-work`:** Full suite must be green, including the live system-output smoke.
- **Max feedback latency:** The existing canonical route takes about 2 minutes; measure the added audio path during its first run.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 08-01-01 | 01 | 1 | HOST-05 | T-08-01, T-08-03 | The relocated installed consumer delivers generated 54/800/801-frame PCM to the active output route; callback atomics are lock-free and `.dataPlayedBack`, nonzero output format, and stopped-state postconditions are required. | integration (live output) | `./scripts/check.sh` (required relocated live-audio smoke) | ❌ W0 | ⬜ pending |
| 08-01-02 | 01 | 1 | HOST-05 | T-08-04 | The native smoke result parser requires the live-audio fields and separately rejects missing or contradictory player/engine stopped-state fields. | smoke protocol control | `./scripts/check.sh` (audio marker and stop-state negative controls) | ❌ W0 | ⬜ pending |
| 08-02-01 | 02 | 2 | HOST-05 | T-08-01, T-08-02, T-08-05 | The fixed pool enforces exact 54/800/801 frame lengths, bounded drop accounting, token/generation ownership and lock-free completion atomics; manual rendering preserves S16 mono 48 kHz order, while relocation/evidence requires the live smoke marker. | unit + integration (offline/evidence) | `./scripts/check.sh` (registered pool/manual-render and evidence controls) | ❌ W0 | ⬜ pending |
| 08-02-02 | 02 | 2 | HOST-05 | T-08-07 | Closing during an in-flight guest call and playback disarms scheduling, drains completion references, proves both stopped-state postconditions and their omission controls, then destroys/releases once. | lifecycle | `./scripts/check.sh` (audio-active close race and stop-omission controls) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] Add a fixed AVAudioPCMBuffer pool and registered tests for slot ownership, exact frame lengths, bounded exhaustion policy, completion ordering, and generation reset.
- [ ] Add AVAudioPlayerNode manual-render coverage for signed-16 mono 48 kHz blocks, exact 54/800/801-frame playback order, and completion accounting without a device.
- [ ] Extend the relocated native-host smoke, identity-bound report/log validation, and missing-evidence controls for live output-node delivery.
- [ ] Extend active-audio lifecycle coverage to prove stop and callback quiescence precede core destruction and buffer release.
- [ ] No new test framework or third-party dependency is required; the existing CMake / CTest infrastructure is present.

---

## Manual-Only Verifications

No user-run checks are assigned. The required automated evidence proves the live macOS output node is active and consumes generated nonzero PCM. Speaker playback, loopback capture, listening quality, and physical-device behavior are outside HOST-05 and are not claimed.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency measured after adding the audio route
- [ ] `nyquist_compliant: true` set in frontmatter after validation

**Approval:** pending plan and validation review

## Source Audit

| Source | Item | Plan | Status | Notes |
|---|---|---|---|---|
| GOAL | Native host delivers Muhtari PCM to macOS output, keeps libfuturo calls outside audio callback execution, and preserves safe shutdown. | 08-01, 08-02 | COVERED | Live installed route, owner/completion boundary, and audio-active close histories. |
| REQ | HOST-05: signed-16 mono PCM at 48 kHz reaches macOS audio path with no libfuturo calls from audio callback. | 08-01, 08-02 | COVERED | Every plan carries HOST-05; live output is required and offline rendering cannot substitute. |
| RESEARCH | AVAudioEngine + AVAudioPlayerNode, fixed preallocated buffers, exact produced lengths, ordered scheduling, bounded drop-newest and generation tokens. | 08-01, 08-02 | COVERED | Tracer implements; tests exercise capacities, exact lengths, and token ownership. |
| RESEARCH | Completion callback constraints; separate player/engine stop; quiescence before releasing core or buffers. | 08-01, 08-02 | COVERED | Production ordering and callback race controls are explicitly planned. |
| RESEARCH | Every callback atomic is checked with `atomic_is_lock_free`; startup refuses playback on a non-lock-free macOS arm64 result. | 08-01, 08-02 | COVERED | Production performs the preflight; offline/pool tests inspect each callback atomic and force a negative preflight result. |
| RESEARCH | Live `.dataPlayedBack` plus active nonzero output format; offline-only is insufficient; no physical speaker claim. | 08-01, 08-02 | COVERED | Required live smoke, offline tests marked nonqualifying, and docs boundary. |
| RESEARCH | Relocated installed consumer, fresh evidence, no second SDK build or native launch, sanitized output. | 08-01, 08-02 | COVERED | Plan 08-01 creates one fail-closed native result; Plan 08-02 binds it to the existing identity-bound report/validator route. |
| RESEARCH | Phase 07 verification/roadmap discrepancy. | — | OUT OF SCOPE, PRESERVED | It remains explicitly unresolved; Phase 08 makes no Phase 07 status or artifact changes. |
| CONTEXT | No Phase 08 CONTEXT.md; maintainer chose to continue with research. | — | COVERED | No inferred user decisions are invented; provisional pool/prime values remain labeled as assumptions. |
| EDGE PROBE | HOST-05 unclassified/unresolved edge result. | 08-01, 08-02 | FLAGGED | Preserved as an unresolved assumption in each plan; no resolution fabricated. |
| PROHIBITION PROBE | No SPEC prohibitions; precision pass keeps privacy/evidence-boundary constraints. | 08-01, 08-02 | FLAGGED | Must-NOTs remain descriptor-less and flagged-unverified in plan frontmatter. |
