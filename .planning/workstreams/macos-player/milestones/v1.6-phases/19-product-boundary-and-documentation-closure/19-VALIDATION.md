---
phase: "19"
slug: "product-boundary-and-documentation-closure"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-10"
---

# Phase 19 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest (CMake) + Python 3 boundary checker + the canonical shell gate |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt`; checker at `tests/installed-macos-host/check-product-boundary.py` |
| **Quick run command** | `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(product_documentation\|product_launch_smoke\|product_bundle_boundary\|product_bundle_boundary_controls)$' --output-on-failure` |
| **Full suite command** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build` |
| **Estimated runtime** | ~2–4 minutes for the canonical gate (44 tests) |

---

## Sampling Rate

- **After every task commit:** Run the task's `<automated>` command from the plan.
- **After the plan:** Run the focused CTest selection, then the canonical gate.
- **Before `/gsd-verify-work`:** Both must be green.
- **Max feedback latency:** ~4 minutes (canonical).

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 19-01-T1 | 01 | 1 | VER-02 | T-19-01..T-19-03 | Four controls + real action paths; crash-handler absence (strings, linked text, and imported symbols); launch-idle including lifecycle callbacks; 7 calibration mutations | boundary checker | controls run requires `mutations=22 arguments=7 cleanup=confirmed result=pass` | ✅ | ✅ green |
| 19-01-T2 | 01 | 1 | VER-02 | T-19-04 | Every excluded surface documented and section-pinned | docs gate | `./scripts/check-macos-player.sh --docs` | ✅ | ✅ green |
| 19-01-T3 | 01 | 1 | VER-02 | T-19-05 | Canonical gate on delivered source; tracked paths; signed launch smoke | canonical build | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ... --build` exit 0 with markers | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Existing infrastructure covers the phase.

---

## Manual-Only Verifications

None. Menu presence and launch idleness are static proofs on the exact signed binary; the launch smoke proves process identity, picker visibility, and clean termination.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 4 minutes
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated 2026-12-10
