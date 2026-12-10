---
phase: "18"
slug: "save-retention-and-verification"
status: draft
nyquist_compliant: true
wave_0_complete: false
created: "2026-12-10"
---

# Phase 18 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|---------|
| **Framework** | CTest (CMake) for the installed macOS host suites + Python 3 stdlib `unittest` for the bundle/save verifier |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt`; verifier at `tests/installed-macos-host/diagnostics_evidence.py` |
| **Quick run command** | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|diagnostics_evidence_contract)$' --output-on-failure` |
| **Full suite command** | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` (installed-player journeys) |
| **Estimated runtime** | ~30–60 seconds for the phase-scoped suites; native diagnostics ~25 s |

---

## Sampling Rate

- **After every task commit:** Run the task's `<automated>` command from its plan.
- **After every plan wave:** Run `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics|host_diagnostics|diagnostics_evidence_contract)$'`.
- **Before `/gsd-verify-work`:** The phase-scoped suites must be green.
- **Max feedback latency:** ~60 seconds.

---

## Per-Task Verification Map

Filled from the PLAN.md files after planning; `validate-phase` audits and updates it after execution.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 18-01-T1 | 01 | 1 | SHR-02, VER-01 | T-18-01..T-18-04 | Symlink-safe destination; exclusive directory rename; no partial pair | native journey | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ✅ | ⬜ pending |
| 18-01-T2 | 01 | 1 | SHR-02 | T-18-01, T-18-02 | Existing-folder backup/rollback; cancel and forced-failure cleanup | unit + native | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|native_diagnostics)$' --output-on-failure` | ✅ | ⬜ pending |
| 18-01-T3 | 01 | 1 | SHR-02, VER-01 | T-18-04, T-18-05 | Bounded private read; exact copy; verify-save reject matrix | Python unittest + native | `ctest --test-dir build/macos-player-nes -R '^(diagnostics_evidence_contract\|native_diagnostics)$' --output-on-failure` | ✅ | ⬜ pending |
| 18-02-T1 | 02 | 2 | RET-01, VER-01 | T-18-07..T-18-10 | Symlink-safe enumeration; inspected-bundle protection | native journey | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ✅ | ⬜ pending |
| 18-02-T2 | 02 | 2 | RET-01 | T-18-07..T-18-10 | Physical delete; no non-bundle removal; failure-record prune | unit + native | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|native_diagnostics)$' --output-on-failure` | ✅ | ⬜ pending |
| 18-03-T1 | 03 | 3 | RET-02, VER-01 | T-18-11..T-18-14 | Physical recursive delete; root only if empty; arm/confirm | native journey | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ✅ | ⬜ pending |
| 18-03-T2 | 03 | 3 | RET-02 | T-18-11..T-18-14 | Partial failure; bytes only for fully removed; arm lifecycle | unit + native | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics\|native_diagnostics)$' --output-on-failure` | ✅ | ⬜ pending |
| 18-03-T3 | 03 | 3 | VER-01 | T-18-15 | Verifier reject matrix; docs pins; canonical route | Python unittest + shell + docs | `./scripts/check-macos-player.sh --build` | ✅ | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Existing infrastructure covers the phase; no new framework is installed.

- [x] `tests/installed-macos-host/LFHostDiagnosticsTests.m` — Foundation-only store/export unit tests
- [x] `tests/installed-macos-host/test_diagnostics_evidence.py` — accept/reject fixtures for saved pairs and pruning/delete shapes
- [x] `tests/installed-macos-host/run-native-diagnostics.sh` — save, prune, and delete-all journeys
- [x] `tests/installed-macos-host/CMakeLists.txt` — measured native diagnostics timeout

---

## Manual-Only Verifications

None expected. The save panel, pruning, and delete-all are proven through injectable seams at the installed-player boundary.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 60s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** pending execution
