---
phase: "10"
slug: "api-7-web-package-and-relocated-consumer"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-21"
---

# Phase 10 — Validation Strategy

> Per-phase validation contract for API 7 package feasibility, the API 8 regression route, and hosted evidence boundaries.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Node.js built-in `node:test`; CMake/Bash installed-consumer integration routes |
| **Config file** | None; tests use the Node.js built-in runner |
| **Quick run command** | `node --test tests/browser/profile-contract.test.mjs tests/browser/hosted-evidence-contract.test.mjs` and `node --test --test-name-pattern=browser tests/browser/workflow-contract.test.mjs` |
| **Full suite command** | `scripts/check-browser-host-worktree.sh all` |
| **Estimated runtime** | ~2 seconds for focused contracts; 196 seconds for the final package/browser route under its recorded emulated Linux/amd64 container |

## Sampling Rate

- **After every task change:** Run the focused profile, hosted-evidence, and browser workflow contracts that cover the changed behavior.
- **After the final plan:** Run `scripts/check-browser-host-worktree.sh all` against an isolated dirty-worktree snapshot.
- **Before phase verification:** Run current-source focused contracts and inspect the preserved final route evidence.
- **Max feedback latency:** about 2 seconds for the focused contract commands.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 10-01-01 | 10-01 | 1 | BUILD-05 | — | N/A; no threat IDs in plan | contract | `node --test tests/browser/profile-contract.test.mjs` — included in fresh 71-test profile/hosted-evidence run | ✅ | ✅ pass |
| 10-01-02 | 10-01 | 1 | HOST-11 | — | Consumer reads only the relocated package under checkout/build/staging denial | integration | Current exact-source `scripts/check-browser-host-worktree.sh mac-player` passed 10/10 and exercised its nested API 7 package and relocated-consumer route | ✅ | ✅ pass |
| 10-02-01 | 10-02 | 2 | CI-03 | — | Hosted API 7, API 8, and canonical route reports bind to the same run, source, workflow and artifacts | contract | `node --test tests/browser/profile-contract.test.mjs tests/browser/hosted-evidence-contract.test.mjs` — 71/71 passed; focused API 7-before-API 8 / Docker identity contract — 2/2 passed | ✅ | ✅ pass |
| 10-02-02 | 10-02 | 2 | CI-03, BUILD-05, HOST-11 | — | Local and hosted evidence remain separate; Firefox stop is retained | integration | Current-source `scripts/check-browser-host-worktree.sh all` passed on snapshot tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`: API 7 relocated consumer passed; all eight API 8 Chrome scenarios passed on attempt 1. `node --test tests/browser/workflow-contract.test.mjs` passed 13/13 and `bash -n scripts/check.sh` passed. | ✅ | ✅ pass |

## Requirement Coverage

| Requirement | Existing automated evidence | Status |
|---|---|---|
| BUILD-05 | Profile/package contract plus the API 7 and API 8 identities in the final canonical route report | COVERED |
| HOST-11 | API 7 relocated public consumer report and the canonical route; generated fixture, control cases, profile/capability checks and path isolation | COVERED |
| CI-03 | Browser workflow contracts, hosted-evidence contract including authorized-ref controls and same-run API 7/API 8/canonical report binding, plus the current-source API 7 → API 8 route recorded below | COVERED |

**Coverage:** All three phase requirements have automated checks. No test file is missing and no new test was required. The current-source route now passes both package paths and all eight API 8 browser scenarios. Hosted exact-source qualification remains a separate pending boundary; it is not user UAT and is not inferred from local evidence.

**Current-source route (2026-11-22):** `scripts/check-browser-host-worktree.sh all` passed with synthetic snapshot revision `b700106b213bc5881614bd66d533e698990c30e2` and source tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`. The API 7 relocated consumer passed; the API 8 qualification passed all eight scenarios on attempt 1. The route report records 196.37 seconds total, with verified SDK-image and browser-archive cache hits; the API 8 package build and serial scenario run are the largest measured stages. This single local run does not establish a hosted queue/setup bottleneck, and no CI topology or quality gate change is justified by it.

**Historical 2026-11-21 focused results:** the combined browser docs, hosted-evidence, profile, and qualification group passed 332 tests; hosted-evidence alone passed 61; browser workflow contracts passed 7. The added null-qualification negative case covers the validator's guarded result projection and keeps CI-03 same-run identity and digest checks fail-closed.

## Wave 0 Requirements

Existing Node.js and CMake/Bash integration infrastructure covers all phase requirements. No Wave 0 setup is needed.

## Manual-Only Verifications

No human-only verification is required. Hosted CI remains pending without an authorized exact-source remote ref; local emulated Linux/amd64 evidence does not claim native Linux or hosted qualification.

## Validation Sign-Off

- [x] All tasks have automated verification.
- [x] Sampling continuity: no three consecutive tasks without automated verification.
- [x] Wave 0 covers all missing references; no missing references were found.
- [x] No watch-mode flags.
- [x] Focused feedback latency is below 2 seconds.
- [x] `nyquist_compliant: true` set in frontmatter; the current-source API 7/API 8 route and mapped contracts pass.

**Approval:** compliant — the mapped behaviors have automated coverage, and no human-run UAT is required for this phase.

The broad browser `*.test.mjs` diagnostic remains separate from this coverage result: it was stopped while a duplicate lifecycle route was running, and it exposed an unrelated dirty native-script digest mismatch. The focused Phase 10 contracts and canonical route evidence passed; the canceled route is not counted as passing.

## Validation Audit 2026-11-21

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Validation Audit 2026-11-21

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
| Coverage checks updated | 1 |

## Validation Audit 2026-11-21

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
| Hosted evidence tests | 61 |
| Focused browser group | 332 |
| Browser workflow contracts | 7 |

## Validation Audit 2026-11-22

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Historical Validation Audit 2026-11-22 — Current-source runner refresh (superseded below)

| Metric | Result |
|---|---|
| Automated coverage gaps | 0 missing test files; all phase requirements retain automated coverage |
| Focused profile and hosted-evidence contracts | 71/71 passed |
| Focused API 7/API 8 route-order and Docker identity contracts | 2/2 passed |
| Full workflow-contract suite | 12/13; the canonical native-route SHA assertion failed because the protected worktree `scripts/check.sh` digest is `a30982ecd679285c46b8a3afdaab817cfd255271b00b6d905a73e92a7436f740`, while the guard pins `7a737aef3027a1246a0caec1e3ae309aec0b6194bb940b4c25e2490c711a86ce` |
| Canonical current-source API 7 → API 8 route | Stopped at the same hash guard; API 8 scenarios did not run |
| Resolution | Preserve the guard; do not replace its pinned digest. Record Nyquist as partial until the complete route can run on a source tree that satisfies it. |
| New tests | None; existing contracts cover the changed runner boundary. |

## Validation Audit 2026-11-22

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 0 |
| Escalated | 1 |

## Validation Audit 2026-11-22

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 1 |
| Escalated | 0 |

## Validation Refresh 2026-11-22 — shared worktree wrapper

Phase 12.1 changed the shared `scripts/check-browser-host-worktree.sh` wrapper after the preserved Phase 10 package route. The change adds an early foreground-app preflight for native Mac routes; it does not change the API 7 package/consumer or API 8 browser behavior.

| Coverage area | Current evidence | Result |
|---|---|---|
| Wrapper preflight ordering | `tests/browser/mac-player-build.test.mjs` in the focused host/build run (`node --test tests/browser/mac-player-host.test.mjs tests/browser/mac-player-build.test.mjs`) | 45/45 passed; the regression asserts the native route checks foreground access before cache creation, snapshot creation, or Docker work. |
| Current wrapper route | `scripts/check-browser-host-worktree.sh mac-player`; reports and source identity in Phase 12.1 `evidence/mac-player-run/` | 10/10 passed on source revision `4da5c5e0c80f6e68937bd2eb6d7a7fce6c811662`, tree `7a00e620d22ebb7ad680571ef8e6d98cf0ed01c9`. |
| Phase 10 package and API 8 behavior | Preserved API 7 relocated-consumer and combined API 7/API 8 reports referenced above and in `evidence/10-final-route.md` | Existing evidence retained; the long Phase 10 route was not repeated because its implementation and tests did not change. |

This refresh closes the stale shared-wrapper verification input only. It does not requalify the Phase 10 package or API 8 route on the Phase 12.1 source tree, and it does not change the hosted exact-source boundary. No coverage gap or human UAT remains for Phase 10.
