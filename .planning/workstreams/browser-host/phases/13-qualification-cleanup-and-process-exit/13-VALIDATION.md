---
phase: "13"
slug: "qualification-cleanup-and-process-exit"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-22"
---

# Phase 13 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|---|---|
| **Framework** | Bash syntax checks and Node.js built-in test runner |
| **Config file** | None. Tests use the existing scripts and Node modules. |
| **Quick run command** | Run the exact command mapped to the changed task below. |
| **Full suite command** | `bash -n scripts/check-browser-host-worktree.sh && bash -n scripts/check-browser-macos-player.sh && node --check tests/browser/qualification-shell-cleanup.test.mjs && node --check tests/browser/docker-container-cleanup.mjs && node --check tests/browser/docker-container-cleanup.test.mjs && node --check tests/browser/api7-headless-readiness.mjs && node --check tests/browser/mac-player-build.test.mjs && node --test tests/browser/qualification-shell-cleanup.test.mjs && node --test tests/browser/docker-container-cleanup.test.mjs && node --test --test-name-pattern='API 7 diagnostic cleanup' tests/browser/mac-player-build.test.mjs` |
| **Estimated runtime** | Under 60 seconds for the focused local suite. Measure during execution. |

## Sampling Rate

- After each task, run its mapped command.
- After Wave 1, run the full focused suite.
- Before phase verification, rerun checks affected by any subsequent edits.
- Target feedback latency is under 60 seconds. The conditional real API 7 route is separate from this focused loop.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---|---|---|---|---|---|---|---|---|---|
| 13-01-01 | 01 | 1 | CLEAN-01 | T-13-01 / T-13-02 | Evidence or snapshot deletion errors do not hide the route status or stop an eligible removal attempt. | Scratch integration | `bash -n scripts/check-browser-host-worktree.sh && node --check tests/browser/qualification-shell-cleanup.test.mjs && node --test tests/browser/qualification-shell-cleanup.test.mjs` | `tests/browser/qualification-shell-cleanup.test.mjs` | ✅ pass |
| 13-01-02 | 01 | 1 | CLEAN-02 | T-13-01 / T-13-02 | Separately attempt every owned Mac input, retain the route failure, and preserve pinned archive and unrelated files. | Scratch integration | `bash -n scripts/check-browser-macos-player.sh && node --check tests/browser/qualification-shell-cleanup.test.mjs && node --test tests/browser/qualification-shell-cleanup.test.mjs` | `tests/browser/qualification-shell-cleanup.test.mjs` | ✅ pass |
| 13-02-01 | 02 | 1 | PROC-01 | T-13-03 / T-13-04 | Report direct exit and stdio closure separately; require both observations, required artifacts, and exact container retirement to qualify. A started worker cannot retain `not-run` after lifecycle failure. | Unit, real Node child, and call-site contract | `node --check tests/browser/docker-container-cleanup.mjs && node --check tests/browser/docker-container-cleanup.test.mjs && node --check tests/browser/api7-headless-readiness.mjs && node --check tests/browser/mac-player-build.test.mjs && node --test tests/browser/docker-container-cleanup.test.mjs && node --test --test-name-pattern='API 7 diagnostic cleanup' tests/browser/mac-player-build.test.mjs` | `tests/browser/docker-container-cleanup.test.mjs`, `tests/browser/mac-player-build.test.mjs` | ✅ pass |
| 13-02-02 | 02 | 1 | PROC-01 | T-13-03 / T-13-04 / T-13-05 | Bound signal requests, cease them after exit, and fail when exit and required logs remain unknown or timeout already occurred. | Controlled events and cleanup regression | `node --test tests/browser/docker-container-cleanup.test.mjs && node --test --test-name-pattern='API 7 diagnostic cleanup' tests/browser/mac-player-build.test.mjs` | `tests/browser/docker-container-cleanup.test.mjs`, `tests/browser/mac-player-build.test.mjs` | ✅ pass |

## Wave 0 Requirements

- [x] Create `tests/browser/qualification-shell-cleanup.test.mjs` with scratch-only tests of the real wrapper and the Mac cleanup handler. Tasks 13-01-01 and 13-01-02 own this work.
- [x] Extend `tests/browser/docker-container-cleanup.test.mjs` and update the existing API 7 call-site check in `tests/browser/mac-player-build.test.mjs`. Tasks 13-02-01 and 13-02-02 own this work.

The task owners create or extend the checks before implementing the corresponding behavior. The installed tools already cover the test infrastructure.

## Manual-Only Verifications

All phase acceptance behavior has an automated verification plan. An agent may run the existing API 7 headless route once if changed wiring leaves a distinct integration gap and the route prerequisites are present. Phase 13 requires no human UAT.

## Validation Sign-Off

- [x] All tasks have a passing automated check.
- [x] Sampling continuity is recorded for each task and the completed wave.
- [x] Wave 0 references cover every required behavior.
- [x] Checks run without watch mode.
- [x] Focused execution latency is measured at under 2 seconds for the local test commands in aggregate.
- [x] `nyquist_compliant: true` is set after validation passes.

**Approval:** Passed through automated evidence. No human UAT is required.

## Execution Note

The conditional Docker integration route used the preserved Phase 11 smoke bundle and a fresh ignored report path. The diagnostic verifier passed and confirmed cleanup, while readiness failed because that historical bundle's WebAssembly module does not expose a player factory. Both Docker processes had observed exit code 0 and observed stdio close; both run-owned container IDs were confirmed absent. This does not change the separate Phase 11 browser/player evidence.
