---
phase: "14"
slug: "correlated-replay-and-ci-evidence"
status: approved
nyquist_compliant: true
wave_0_complete: true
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
| **Quick run command** | `python3 -B tests/installed-macos-host/test_replay_evidence.py` (contract-test component of Plan 14-01 Task 2) |
| **Full suite** | Run all four commands in the per-task map; there is no single full-suite command. |
| **Estimated runtime** | Pure contract checks are expected to stay under 30 seconds; native replay runtime is not measured yet and is bounded to one generated scenario per invocation. |

---

## Sampling Rate

- **After each task:** Run that task's mapped automated command below; keep verification pending until it has actually run and passed.
- **After each plan wave:** Run the checks mapped to every task in that wave. Wave 1 contains the canonical replay/report check and contract/native check; Wave 2 contains failure-retention integration and YAML/docs/contract checks.
- **Before `$gsd-verify-work`:** Run all four mapped commands, including both independently attributed fixture-oracle checks and the failure-retention control, plus relevant existing macOS host checks.
- **Max feedback latency:** 30 seconds for report-contract feedback; native integration duration is not measured and remains one bounded replay.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 14-01-01 | 01 | 1 | TIME-01, FRAME-01 | T-14-01, T-14-02 | Independently gate consumer and installed-player fixture outcomes; reject malformed evidence and keep images diagnostic. | integration | `report_root=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-phase14-replay.XXXXXX") && (trap 'rm -rf -- "$report_root"' EXIT; LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --replay "$report_root/replay.json" && python3 -B tests/installed-macos-host/replay_evidence.py verify "$report_root/replay.json" --expect-app-checkpoints 3)` | ✅ | ✅ green |
| 14-01-02 | 01 | 1 | TIME-01, FRAME-01 | T-14-01, T-14-02 | Reject inconsistent, private, and over-limit event/frame evidence; prove event timing remains attached to the active host session. | contract + native test | `python3 -B tests/installed-macos-host/test_replay_evidence.py && cmake --build build/macos-player-nes --target host_input_session --parallel 2 && LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^host_nes_input$'` | ✅ | ✅ green |
| 14-02-01 | 02 | 2 | TIME-01, FRAME-01, CI-01 | T-14-03, T-14-04, T-14-05 | Preserve failure status and retain only bounded, redacted, allowlisted evidence; remove successful scratch. | failure-retention integration | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 python3 -B tests/installed-macos-host/test_replay_evidence.py --integration` | ✅ | ✅ green |
| 14-02-02 | 02 | 2 | FRAME-01, CI-01 | T-14-03, T-14-04 | Validate native workflow wiring, documentation agreement, and the report contract used by CI. | workflow/docs + contract | `ruby tests/installed-macos-host/check_replay_workflow.rb .github/workflows/native.yml .github/workflows/linux-player.yml && ./scripts/check-macos-player.sh --docs && python3 -B tests/installed-macos-host/test_replay_evidence.py` | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Existing Python, CMake/CTest, native replay, and macOS workflow infrastructure covers these requirements; Phase 14 extends it without adding a framework or dependency.

---

## Manual-Only Verifications

All Phase 14 behaviors are software-observable with generated fixtures and the installed player; no manual-only verification is planned.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 30s for pure report-contract checks
- [x] `nyquist_compliant: true` set in frontmatter after validation

**Approval:** approved 2026-12-08; all four mapped commands passed on the current source.
