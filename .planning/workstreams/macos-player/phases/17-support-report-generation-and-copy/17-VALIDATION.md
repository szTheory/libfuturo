---
phase: "17"
slug: "support-report-generation-and-copy"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-10"
---

# Phase 17 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest (CMake) for the installed macOS host suites + Python 3 stdlib `unittest` for the independent bundle verifier |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt`; verifier at `tests/installed-macos-host/diagnostics_evidence.py` |
| **Quick run command** | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` |
| **Full suite command** | `./scripts/check.sh` (canonical project gate; the phase-scoped native diagnostics suite is run during execution) |
| **Estimated runtime** | ~30–60 seconds for the phase-scoped suites; native diagnostics ~25 s |

---

## Sampling Rate

- **After every task commit:** Run the task's `<automated>` command from its plan.
- **After every plan wave:** Run `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$'`.
- **Before `/gsd-verify-work`:** The phase-scoped suites must be green.
- **Max feedback latency:** ~60 seconds.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 17-01-01 | 01 | 1 | RPT-01 | T-17-01 / T-17-02 | Report pair carries identity, digest, bounds, numeric timing and bounded events only; atomic 0600 writes | integration | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` | ✅ | ✅ green |
| 17-01-02 | 01 | 1 | RPT-02 | T-17-03 | Timing summary capped at 512 KiB, 20 events, 16 MiB bundle | unit | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` | ✅ | ✅ green |
| 17-01-03 | 01 | 1 | PRIV-03 | T-17-01 | Verifier re-scans both report files for paths, filenames, sentinels, credentials, machine identifiers; legacy bundles still pass | unit | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` | ✅ | ✅ green |
| 17-02-01 | 02 | 2 | SHR-01 | T-17-04 | Copy reads only writer-produced `report.txt`; no network or upload | integration | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ✅ | ✅ green |
| 17-02-02 | 02 | 2 | SHR-01 | T-17-06 | Copy source set only by a successful finalize; unset source disables the action | integration | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ✅ | ✅ green |
| 17-02-03 | 02 | 2 | RPT-01 | T-17-05 | Bounded `O_NOFOLLOW` private-file read with pre/post SHA-256 equality | integration | `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics\|host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` | ✅ | ✅ green |
| 17-03-01 | 03 | 3 | PRIV-03 | T-17-07 | A report-write failure keeps the interrupted capture shape or publishes nothing | integration | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ✅ | ✅ green |
| 17-03-02 | 03 | 3 | RPT-02 | T-17-09 | Verifier bounds parsed from the compiled writer; drift fails by constant name | unit | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` | ✅ | ✅ green |
| 17-03-03 | 03 | 3 | SHR-01 | T-17-08 | Docs pin the local-only, disabled/zero-event, and no-upload contract in the Local diagnostics section | automation | `./scripts/check-macos-player.sh --docs` | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Existing infrastructure covers all phase requirements.

- [x] `tests/installed-macos-host/LFHostDiagnosticsTests.m` — writer-level report-pair, timing, tail, and no-partial tests
- [x] `tests/installed-macos-host/test_diagnostics_evidence.py` — accept/reject fixtures and writer-constant cross-check
- [x] `tests/installed-macos-host/run-native-diagnostics.sh` — eighteen installed-player journeys including copy and report-write-failure
- [x] `tests/installed-macos-host/CMakeLists.txt` — measured native diagnostics timeout
- [x] `scripts/check-macos-player.sh --docs` — section-scoped docs pins

---

## Manual-Only Verifications

All phase behaviors have automated verification. No subjective, identity-bound, hardware, or OS-action item remains.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 60s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated 2026-12-10
