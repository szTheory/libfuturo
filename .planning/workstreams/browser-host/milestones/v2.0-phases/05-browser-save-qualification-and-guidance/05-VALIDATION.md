---
phase: "05"
slug: "browser-save-qualification-and-guidance"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-11"
---

# Phase 05 — Validation Strategy

> Per-phase validation contract. Statuses below reflect recorded runs; plans not yet executed remain pending.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Node.js built-in test runner; pinned Chrome DevTools Protocol route in the existing Docker/Emscripten package check. |
| **Config file** | Existing `package.json`, `scripts/check-browser-package.sh`, and `.github/workflows/browser.yml`. |
| **Quick run command** | `node --test tests/browser/qualification.test.mjs` |
| **Full phase route** | `scripts/check-browser-host-worktree.sh all` locally when the checkout is dirty; this invokes the canonical no-argument `scripts/check-browser-package.sh` on a clean snapshot. The existing Linux job runs the canonical command directly on its clean checkout. |
| **Measured runtime** | Final current-source local full route: 154.33 seconds outer total, including a 153.57-second nested Docker run and 71.20 seconds of serial scenarios. This ran on a Darwin/arm64 host with linux/amd64 emulation. The 132.68-second v1.9 hosted Linux route is a different runner/source inventory and is comparison only; one run does not establish a recurring bottleneck. |

## Sampling Rate

- After each implementation task, run its focused Node contract or browser command from the plan.
- After each sequential plan wave, run the plan's declared verification command.
- Before phase verification, run the complete current-source route and inspect its strict aggregate and timing evidence.
- **Feedback latency:** Node contract suites are the fast feedback path. The pinned Chrome route is the required integration check and will take longer than 30 seconds; it is limited to the existing browser profile/job and one attempt.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|----------------|-----------|-------------------|-------------|--------|
| 05-01-01 | 01 | 1 | VERIFY-03 | T-05-01, T-05-02 | Native IndexedDB commit/readback, same-target reload, pre-advance 1/1 restore, and 2/2 continuation use the exact pinned MIT diagnostic without exposing payload or selected identity. | Browser integration | `./scripts/check-browser-package.sh --scenario=host-saves` | ✅ `tests/browser/cdp.mjs`; `scripts/check-browser-package.sh` | ✅ pass — `host-saves-20261111T053846Z-67994/browser-report.json` |
| 05-01-02 | 01 | 1 | VERIFY-03 | T-05-05 | Exact ordered inventory and focused selection remain serial, identity-bound, and one-attempt. | Unit/contract | `node --test tests/browser/qualification.test.mjs` | ✅ `tests/browser/qualification.test.mjs` | ✅ pass — 155/155, 2026-11-11 |
| 05-02-01 | 02 | 2 | VERIFY-03 | T-05-03, T-05-04, T-05-06 | Real IndexedDB abort, stale writer, refusal, selected-row deletion, and privacy controls preserve prior/unrelated records. | Node contract plus focused browser integration in plan verification | `node --test tests/browser/battery-save-contract.test.mjs` | ✅ `tests/browser/battery-save-contract.test.mjs`; `tests/browser/cdp.mjs` | ✅ pass — 23/23; Chrome report `build/browser-host-worktree/host-saves-20261111T063805Z-16996/browser-report.json` |
| 05-02-02 | 02 | 2 | VERIFY-03 | T-05-05, T-05-07 | Aggregate rejects incomplete, failed, retried, identity-mismatched, privacy-leaking, or timing-inconsistent browser evidence. | Unit/contract | `node --test tests/browser/qualification.test.mjs` | ✅ `tests/browser/qualification.test.mjs` | ✅ pass — 182/182, 2026-11-11; passing browser report includes strict `host-saves` evidence |
| 05-03-01 | 03 | 3 | DOC-02 | T-05-06 | Consumer guidance matches the exact qualified route and states best-effort/user-clearable limits without unsupported promises. | Documentation contract | `node --test tests/browser/browser-docs-contract.test.mjs` | ✅ `tests/browser/browser-docs-contract.test.mjs` | ✅ pass — 10/10, 2026-11-11 |
| 05-03-02 | 03 | 3 | VERIFY-03, DOC-02 | T-05-07 | The existing Linux browser job validates the full current-source route once, with source/artifact identity and nested timing evidence. | End-to-end/package integration | `scripts/check-browser-host-worktree.sh all` locally; CI runs `./scripts/check-browser-package.sh` | ✅ `scripts/check-browser-host-worktree.sh`; `.github/workflows/browser.yml` | ✅ Node preflight 274/274; final route 8/8 scenarios and 15/15 frozen PCM frames, report `build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json`; no hosted v2.0 run |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

## Wave 0 Requirements

Existing Node, CDP, Docker, pinned browser, relocated-consumer and CI infrastructure covers the plan. No new dependency or Wave 0 setup is required.

## Manual-Only Verifications

None. Deterministic browser and documentation behavior is agent-verifiable. No user-run UAT is required unless a future result reveals a genuinely subjective product judgment or unavailable authorization/access.

## Validation Sign-Off

- [x] Every planned task has an automated `<verify>` command.
- [x] Sampling continuity: every task has a focused check; no three consecutive tasks lack automation.
- [x] Wave 0: existing infrastructure covers all tasks; no setup task is missing.
- [x] No watch-mode commands or automatic retries are used.
- [x] Fast Node feedback remains available for contract and documentation changes; the real-browser route is retained for faults only a browser can establish.
- [x] `nyquist_compliant: true` is set in frontmatter; all task rows now record executed results for Plans 05-01 through 05-03.

**Validation design:** checked against the three Phase 5 plans on 2026-11-11. Plans 05-01 and 05-02 have passing focused browser and contract evidence. Plan 05-03 has a passing documentation contract and a passing single-attempt current-source full route after code, UI, and review follow-up fixes. The final route confirms stage-scoped fixture provenance, 15/15 digest-verified audio frames, and cleared per-session Stop diagnostics. The existing workflow invokes the canonical command, but no hosted v2.0 run or branch-protection enforcement was observed.
