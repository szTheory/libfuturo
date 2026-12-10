---
phase: "18"
slug: "save-retention-and-verification"
status: draft
nyquist_compliant: false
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
| — | — | — | SHR-02, RET-01, RET-02, VER-01 | — | — | — | — | — | ⬜ pending |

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

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
