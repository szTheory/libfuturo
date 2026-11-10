---
phase: "02"
slug: "real-browser-host"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-10"
---

# Phase 2 — Validation Strategy

> Prove host behavior through the exact moved public consumer in pinned Chrome for Testing. Keep the native route green; do not claim browser behavior from C source tests alone.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Existing CMake/CTest plus dependency-free Node built-ins and direct Chrome DevTools Protocol |
| **Config file** | `CMakeLists.txt`, `scripts/check-browser-package.sh`, and the Phase 1 `tests/browser/cdp.mjs` runner |
| **Quick run command** | Not available yet. Wave 0 must add a warmed scenario-level path; measure it before setting a latency gate. |
| **Full suite command** | `scripts/check-browser-package.sh` after Phase 2 extension, plus `./scripts/check.sh` for native regression |
| **Estimated runtime** | Unmeasured; record cold setup and warmed critical path separately. |

## Sampling Rate

- **After each implementation task:** Run its narrowest deterministic or browser scenario once Wave 0 exposes it; until then, run only the relevant existing route.
- **After each plan wave:** Run all affected installed-consumer scenarios against the same moved JS/Wasm artifacts and a fresh browser profile.
- **Before phase verification:** Require all HOST-01 through HOST-05 evidence through the installed consumer and run `./scripts/check.sh` after the final source/build change.
- **Max feedback latency:** Unmeasured. Aim for a warmed single-scenario path below 30 seconds only if measurement supports it; do not gate on an assumed target.

## Per-Task Verification Map

Task and plan IDs are requirement-level until the planner assigns the final task breakdown. Replace this map with exact plan/task IDs before execution.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command / Seam | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|---------------------------|-------------|--------|
| HOST-01 | TBD | 0/1 | HOST-01 | — | Oversized input is rejected before reads/copies; rejected content makes zero guest progress; valid retry runs | Browser integration + public consumer | Wave 0 scenario path; instrument read/copy/load/progress and retry | Partial: Phase 1 identity consumer only | ⬜ pending |
| HOST-02 | TBD | 0/1 | HOST-02 | — | Only supported port-0 bits reach the serialized core; no overlap or hidden-time catch-up | Browser integration + deterministic scheduler | CDP keyboard events, timestamp-controlled scheduler, actual visibility observation | ❌ Wave 0 | ⬜ pending |
| HOST-03 | TBD | 0/1 | HOST-03 | — | Only validated bounded INDEX8 output is drawn; independent frame/pixel oracle detects mutation | Browser integration | Compare raw frame and actual `CanvasRenderingContext2D.getImageData()` against frozen oracle | Partial: fixture/oracle exists; host canvas absent | ⬜ pending |
| HOST-04 | TBD | 0/1 | HOST-04 | — | Web Audio starts only from trusted Start/Resume; queue is bounded; interruption drops stale PCM | Browser integration | CDP activation/state evidence, exact PCM/AudioBuffer checks, non-silent graph and interruption control | ❌ Wave 0 | ⬜ pending |
| HOST-05 | TBD | 0/1 | HOST-05 | — | Hidden/restored pages stay paused; Stop destroys once; stale callbacks make no later calls | Browser lifecycle integration | Observe actual `visibilityState` and `pageshow.persisted`; capture stale callback and public-call counters | ❌ Wave 0 | ⬜ pending |

## Wave 0 Requirements

- [ ] Add privacy-safe bridge counters for file reads, copies, load, progress, advance, audio output, and destroy; keep user bytes and identifiers out of reports.
- [ ] In the pinned Headless Shell, prove trusted user activation, actual hidden visibility after switching targets, and same-origin BFCache restoration. If a method is unsupported, preserve that exact limitation; do not use synthetic lifecycle events as evidence.
- [ ] Add a warmed scenario-level runner path and measure it before claiming a fast command or optimizing the CI path.
- [ ] Connect the generated fixture/oracle to raw INDEX8 and real Canvas readback, exact startup/steady PCM, and deliberate pixel/sample mutation controls.
- [ ] Capture and reject unexpected requests, persistence writes, private filename/path/content leakage, stale callbacks and post-Stop public calls.
- [ ] Assert the UI contract's accessible control names, visible focus, status copy, canvas naming/fallback, and responsive text/canvas behavior in the browser.

## Manual-Only Verifications

All in-scope host requirements should have agent-run browser evidence. Physical speaker output, alternate browsers/platforms, and game-content accessibility are explicitly out of scope.

## Validation Sign-Off

- [ ] Every planned task has an automated check or a named Wave 0 dependency.
- [ ] Sampling continuity: no three consecutive tasks without automated verification.
- [ ] Wave 0 covers every missing harness/oracle reference above.
- [ ] Commands are non-watch, use fresh relevant state, and fail on missing or mismatched evidence.
- [ ] Cold setup and warmed feedback timings are measured; no unmeasured optimization is treated as a bottleneck.
- [ ] Set `nyquist_compliant: true` only after Phase 2 verification confirms this map and all automated controls.

**Approval:** pending automated phase verification

## Planning Gates

- The exact pinned browser must provide document-observed user activation, hidden visibility and BFCache evidence before those claims pass. Failure blocks only the dependent criterion: continue independent Phase 2 implementation and record the exact unsupported behavior; never weaken the control or silently switch browsers.
- Planning must replace requirement-level mapping rows with actual task IDs and concrete scenario commands. Prefer distinct automated evidence at the public installed-consumer boundary; keep Phase 3 responsible for the canonical local/required Linux CI route.
