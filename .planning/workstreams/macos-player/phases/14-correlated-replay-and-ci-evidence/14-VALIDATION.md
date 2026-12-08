---
phase: "14"
slug: "correlated-replay-and-ci-evidence"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-08"
---

# Phase 14 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Python `unittest`, CMake/CTest, and the canonical installed macOS host replay harness |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt`; `.github/workflows/native.yml` |
| **Quick run command** | `python3 -B tests/installed-macos-host/test_replay_evidence.py` |
| **Full suite command** | `./scripts/check-macos-player.sh --replay "$report_dir/replay.json"` with `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1` |
| **Estimated runtime** | Pure contract checks are expected to stay under 30 seconds; native replay runtime is not measured yet and is bounded to one generated scenario per invocation. |

---

## Sampling Rate

- **After every task commit:** Run `python3 -B tests/installed-macos-host/test_replay_evidence.py`
- **After every plan wave:** Run the focused host test and one canonical generated replay for the changed boundary.
- **Before `$gsd-verify-work`:** Run the full Phase 14 native replay and failure-retention controls, plus the relevant existing macOS host checks.
- **Max feedback latency:** 30 seconds for report-contract feedback; native integration duration is not measured and remains one bounded replay.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 14-01-01 | 01 | 1 | TIME-01, FRAME-01 | — | Reject malformed, unbounded, or cross-run evidence; keep reports free of content bytes and private paths. | unit | `python3 -B tests/installed-macos-host/test_replay_evidence.py` | ✅ | ⬜ pending |
| 14-01-02 | 01 | 1 | TIME-01 | — | Keep event timestamps monotonic and distinguish guest advances/frames from host callbacks. | native test | `cmake --build build/macos-player-nes --target host_input_session --parallel 2 && LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^host_nes_input$'` | ✅ | ⬜ pending |
| 14-02-01 | 02 | 2 | FRAME-01, CI-01 | — | Retain only bounded, allowlisted replay evidence on deliberate failure; success scratch remains disposable. | integration | `report_dir=$(mktemp -d) && (trap 'rm -rf "$report_dir"' EXIT; LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --replay "$report_dir/replay.json" && python3 -B tests/installed-macos-host/replay_evidence.py verify "$report_dir/replay.json" --expect-app-checkpoints 3)` | ✅ | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Existing Python, CMake/CTest, native replay, and macOS workflow infrastructure covers these requirements; Phase 14 extends it without adding a framework or dependency.

---

## Manual-Only Verifications

All Phase 14 behaviors are software-observable with generated fixtures and the installed player; no manual-only verification is planned.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s for pure report-contract checks
- [ ] `nyquist_compliant: true` set in frontmatter after validation

**Approval:** pending
