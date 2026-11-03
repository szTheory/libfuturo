---
phase: "08"
slug: "native-audio-output"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase)
status: validated
nyquist_compliant: true
wave_0_complete: true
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
| **Observed runtime** | Final canonical CTest run ended at 13:39 EST on 2026-11-03; it passed 30/30 top-level CTests and 35/35 required results. In the relocated host suite, `host_audio` took 0.20 s, `host_timing` 0.29 s, and the live output smoke 1.87 s. |

---

## Sampling Rate

- **After every task commit:** Run `./scripts/check.sh`; use a focused CTest only when it runs against the same fresh relocated consumer artifacts.
- **After every plan wave:** Run `./scripts/check.sh`.
- **Before `$gsd-verify-work`:** Full suite must be green, including the live system-output smoke.
- **Max feedback latency:** The canonical run took approximately 2 minutes based on the rounded 13:03–13:05 log timestamps; exact whole-command wall time is not recorded. The relocated native host CTest suite took 19 s; its live output smoke took 1.49 s.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 08-01-01 | 01 | 1 | HOST-05 | T-08-01, T-08-03 | The relocated installed consumer schedules generated Muhtari PCM through the live S16 mono 48 kHz route; acceptance requires lock-free callback atomics, a `.dataPlayedBack` completion, nonzero output format, and separate stopped-state postconditions. Exact 54/800/801-frame scheduling and sample order are checked by the manual-render test. | integration (live output) | `./scripts/check.sh` (required relocated live-audio smoke) | ✅ `native_window_smoke` | ✅ green |
| 08-01-02 | 01 | 1 | HOST-05 | T-08-04 | The native smoke parser validates the live-audio marker and rejects missing/contradictory fields, including missing or false PlayerNode/engine stopped states, zero completion/output rate, and zero output channels. | smoke protocol control | `./scripts/check.sh` (audio marker and stop-state/format negative controls) | ✅ `test-native-smoke-cleanup.sh` | ✅ green |
| 08-02-01 | 02 | 2 | HOST-05 | T-08-01, T-08-02, T-08-05 | The fixed pool enforces exact 54/800/801 frame lengths, checked bounds, drop-newest, token/generation ownership, duplicate/stale rejection, concurrent retirement and lock-free completion atomics. Production PlayerNode manual rendering proves S16 mono 48 kHz sample order and exact block lengths; report controls require the identity-bound live smoke marker and reject altered/missing evidence. | unit + integration (offline/evidence) | `./scripts/check.sh` (registered pool/manual-render and evidence controls) | ✅ `LFHostAudioTests.m`, `required_result_controls` | ✅ green |
| 08-02-02 | 02 | 2 | HOST-05 | T-08-03, T-08-07 | Close atomically seals audio schedule admission, waits for submissions already holding a lease, drains a reserved owner call, separately stops the player and engine, waits for callback quiescence, then destroys/releases once. Negative coverage verifies new leases are rejected while close waits for an active lease; false stopped-state evidence is rejected. | lifecycle + concurrency | `./scripts/check.sh` (`host_audio`, `host_timing`, live smoke, and stop-omission controls) | ✅ `LFHostAudioTests.m`, `LFHostTimingTests.m`, `required_result_controls` | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [x] Add a fixed AVAudioPCMBuffer pool and registered tests for slot ownership, exact frame lengths, bounded exhaustion policy, completion ordering, and generation reset.
- [x] Add AVAudioPlayerNode manual-render coverage for signed-16 mono 48 kHz blocks, exact 54/800/801-frame playback order, and completion accounting without a device.
- [x] Extend the relocated native-host smoke, identity-bound report/log validation, and missing-evidence controls for live output-node delivery.
- [x] Extend active-audio lifecycle coverage to prove stop and callback quiescence precede core destruction and buffer release.
- [x] No new test framework or third-party dependency was required; the existing CMake / CTest infrastructure was reused.

---

## Manual-Only Verifications

No user-run checks are assigned. The verified host profile is macOS 26.6.2 arm64; other OS/architecture combinations are not qualified by this phase. The required automated evidence proves the live macOS output node is active and reports `.dataPlayedBack` for generated nonzero PCM. It does not prove physical speaker audibility, loopback capture, listening quality, or behavior on other physical devices. A hung in-process core call can still delay close without a bounded-time promise.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency measured after adding the audio route
- [x] `nyquist_compliant: true` set in frontmatter after validation

**Validation:** Automated coverage audit complete; all four task rows are green. No user-run judgment is needed.

## Verification Evidence

- `build/check/Testing/Temporary/LastTest.log` records the final canonical CTest run on 2026-11-03, ending at 13:39 EST; all 30 top-level CTests passed. `build/check/verification-identity.txt` records run `libfuturo-relocate.Rrt9gQ` and 35/35 required results passed.
- `build/check/relocation-reports/relocate-libfuturo-relocate.Gv882y.txt` contains the identity-bound macOS host evidence, including the `close=lease-drained` test marker and live marker (`48,000 Hz`, 2 output channels, `dataPlayedBack=1`, both stop states true). Its host CTest artifacts record `host_audio` (0.20 s), `host_timing` (0.29 s), and `native_window_smoke` (1.87 s) as passed.
- `build/check/relocation-reports/host-artifacts/libfuturo-relocate.Gv882y/ctest-log.txt` records the passing live smoke and parser controls. `build/check/relocation-reports/host-artifacts/libfuturo-relocate.Gv882y/ctest-junit.xml` records per-test durations and results.
- A focused rerun after adding the zero-channel negative control passed: `ctest --test-dir build/phase08-plan02-host -R '^native_smoke_cleanup_controls$' --output-on-failure` (1/1, 0.15 s).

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

## Validation Audit 2026-11-03

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 1 |
| Escalated | 0 |

## Validation Audit 2026-11-03

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
