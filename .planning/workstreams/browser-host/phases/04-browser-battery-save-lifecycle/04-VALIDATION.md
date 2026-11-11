---
phase: "04"
slug: "browser-battery-save-lifecycle"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-11"
---

# Phase 04 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Node.js built-in test runner; browser qualification uses pinned Chrome DevTools Protocol. |
| **Config file** | `package.json` test scripts and the existing browser package/host scripts. |
| **Quick run command** | `node --test tests/browser/battery-save-contract.test.mjs` |
| **Full phase route** | `scripts/check-browser-host-worktree.sh host-lifecycle` |
| **Estimated runtime** | ~240 seconds for clean snapshot, build, relocated consumer, and pinned browser. |

## Sampling Rate

- **After every task commit:** Run the task's focused Node test or package check.
- **After every plan wave:** Run the plan's full declared verification command.
- **Before phase verification:** The focused contracts and the exact-source pinned host-lifecycle route must pass.
- **Max feedback latency:** 36 seconds for the precompile contract set; the clean-snapshot route is a final integration check.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 04-01-01 | 01 | 1 | BROWSER-01 | T-04-01, T-04-02 | Bounded media copies and storage-independent guest advancement. | browser integration | `scripts/check-browser-host-worktree.sh host-lifecycle` | ✅ `tests/browser/cdp.mjs` | ✅ green |
| 04-01-02 | 01 | 1 | BROWSER-01 | T-04-01, T-04-02 | Reject malformed measurements and preserve the bounded copy contract. | unit | `node --test tests/browser/qualification.test.mjs` | ✅ `tests/browser/qualification.test.mjs` | ✅ green |
| 04-02-01 | 02 | 2 | BROWSER-01, BROWSER-05 | T-04-03, T-04-04, T-04-05 | Restore a matching validated record before play; save only changed media after commit and exact readback. | contract | `node --test tests/browser/battery-save-contract.test.mjs` | ✅ `tests/browser/battery-save-contract.test.mjs` | ✅ green |
| 04-02-02 | 02 | 2 | BROWSER-01, BROWSER-05 | T-04-03, T-04-04 | Refuse invalid or mismatched records without importing or overwriting them. | contract | `node --test tests/browser/battery-save-contract.test.mjs` | ✅ `tests/browser/battery-save-contract.test.mjs` | ✅ green |
| 04-03-01 | 03 | 3 | BROWSER-06 | T-04-06, T-04-07 | Preserve the prior row on pre-commit failures, reject stale writes transactionally, and report uncertain post-commit readback without acknowledgment. | contract | `node --test tests/browser/battery-save-contract.test.mjs` | ✅ `tests/browser/battery-save-contract.test.mjs` | ✅ green |
| 04-03-02 | 03 | 3 | BROWSER-07 | T-04-08 | Confirm and compare the selected row revision before exact-identity deletion. | package integration | `scripts/check-browser-package.sh --consumer-only` | ✅ `scripts/check-browser-package.sh` | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

## Wave 0 Requirements

Existing infrastructure covers all phase requirements. No dependency or Wave 0 setup was needed.

## Manual-Only Verifications

All Phase 4 plan tasks have automated checks. Actual browser IndexedDB reload/restore qualification is assigned to Phase 5 and is not represented as a completed Phase 4 result.

## Validation Sign-Off

- [x] All tasks have an automated `<verify>` command
- [x] Sampling continuity: no three consecutive tasks without automated verification
- [x] Wave 0 covers all missing references; no Wave 0 work was needed
- [x] No watch-mode flags
- [x] Focused feedback latency is under 36 seconds
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated 2026-11-11
