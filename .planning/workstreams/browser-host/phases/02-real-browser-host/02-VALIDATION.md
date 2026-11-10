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
| **Quick run command** | `scripts/check-browser-host-worktree.sh <scenario>`; Wave 0 adds worktree snapshots and pinned-CFT scenario selection. Measure cold and warmed duration before setting any latency gate. |
| **Full suite command** | Strict final route: `scripts/check-browser-package.sh` (requires clean archived HEAD); native regression: `./scripts/check.sh` |
| **Estimated runtime** | Measured per scenario below; timings are for this local amd64-under-arm64 environment, not hosted CI. |

## Sampling Rate

- **After each implementation task:** Run its narrowest deterministic or browser scenario once Wave 0 exposes it; until then, run only the relevant existing route.
- **After each plan wave:** Run all affected installed-consumer scenarios against the same moved JS/Wasm artifacts and a fresh browser profile.
- **Before phase verification:** Require all HOST-01 through HOST-05 evidence through the installed consumer and run `./scripts/check.sh` after the final source/build change.
- **Max feedback latency:** Unmeasured. Aim for a warmed single-scenario path below 30 seconds only if measurement supports it; do not gate on an assumed target.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command / Seam | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|---------------------------|-------------|--------|
| 02-01-T1 | 02-01 | 1 | HOST-01, HOST-03 | T-02-01, T-02-03 | Exact-profile valid fixture loads and advances once; raw INDEX8 and actual Canvas pixels match frozen oracle; changed-pixel control fails; trusted Start executes a 48 kHz test graph | Installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-tracer` | Created and passed | ✅ pass |
| 02-01-T2 | 02-01 | 1 | HOST-01, HOST-04/05 feasibility | T-02-01, T-02-02, T-02-03 | Invalid files refuse at correct boundary and valid retry succeeds; probe records trusted activation/48 kHz graph and confirmed minimize/normal hidden-visible events; BFCache remains unsupported and unclaimed | Installed consumer plus pinned-CFT feasibility probe | `scripts/check-browser-host-worktree.sh host-content` | Created and passed | ✅ pass |
| 02-02-T1 | 02-02 | 2 | HOST-02 | T-02-04, T-02-05 | Five supported bits, key releases/repeats, rational cadence, one-call/no-overlap rule and deterministic no-catch-up pass; minimized hidden transition clears input and pauses guest work | Deterministic scheduler plus installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-input` | Created and passed | ✅ pass |
| 02-02-T2 | 02-02 | 2 | HOST-04 | T-02-06 | Trusted Start/Resume, actual Muhtari PCM counts/bounds, graph activity and interruption cleanup pass; changed sample control fails | Installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-input-audio` | Created and passed | ✅ pass |
| 02-03-T1 | 02-03 | 3 | HOST-05 | T-02-07, T-02-08 | Minimize/normal yields actual hidden/visible events; hidden/pagehide pauses and clears, restored visibility stays paused until explicit resume; pagehide cleanup, double Stop and stale-callback no-call pass; BFCache remains unclaimed | Pinned-CFT lifecycle integration | `scripts/check-browser-host-worktree.sh host-lifecycle` | ❌ To be implemented | ⬜ pending |
| 02-03-T2 | 02-03 | 3 | HOST-05 | T-02-09 | Approved control order/copy including accepted-file state, focus, status, canvas semantics, responsive layout and session-only warning are observable; hidden copy is checked during real minimized state | Installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-ui` | ❌ To be implemented | ⬜ pending |

## Wave 0 Requirements

- [x] `02-01-T1`: Wire generated fixture/oracle to raw INDEX8 and Canvas readback, with a deliberate pixel mutation control; add privacy-safe bridge counters for profile/load/advance/output/destroy.
- [x] `02-01-T2`: Cover pre-read size/empty refusal, malformed/truncated no-progress refusal, valid retry, request/persistence privacy and canary leakage.
- [x] `02-01-T2`: In the pinned Headless Shell, record trusted activation/audio graph success, query `/json/protocol`, and verify Browser window minimize/normal using page-observed hidden/visible states and events. Separately attempt BFCache and preserve `persisted=false` plus `BrowsingInstanceNotSwapped`/`BackForwardCacheDisabledForDelegate`; this does not waive or block supported HOST-05 lifecycle work.
- [x] `02-02-T1`: Add input/cadence controls and deterministic one-call/no-overlap controls.
- [x] `02-02-T2`: Add exact startup/steady PCM oracle, AudioBuffer/graph checks and audio interruption cleanup.
- [ ] `02-03-T1`: Add lifecycle pause/restore and captured stale-callback generation/destroy-once checks.
- [ ] `02-03-T2`: Assert approved document order, accessible control names, visible focus, status copy, canvas naming/fallback and responsive layout; make no full game-content WCAG claim.
- [x] Implement `scripts/check-browser-host-worktree.sh <scenario>` for runnable pinned-CFT scenarios over a temporary snapshot of the current worktree; it must permit uncommitted source, preserve source identity in reports, and clean up its temporary checkout. Keep `scripts/check-browser-package.sh`'s clean archived-HEAD requirement unchanged for final qualification.
- [x] Measure the warmed scenario commands after implementation; do not gate on an assumed latency target.

**Measured Plan 02-01 route times:** `host-tracer` completed in about 83 seconds and `host-content` in about 182 seconds end-to-end from evidence timestamps. The host-content browser setup/execution stage was 55 seconds after package build. The strict clean archived-HEAD route completed in about 201 seconds end-to-end, with a 57-second browser setup/execution stage. These measurements include this amd64-under-arm64 local environment and do not establish hosted CI timing.

**Measured Plan 02-02 route times:** `host-input` completed in about 87 seconds end-to-end with a 29-second browser setup/execution stage; the scenario itself took 4.3 seconds. `host-input-audio` completed in about 111 seconds end-to-end with a 32-second browser setup/execution stage; the scenario itself took 3.8 seconds. Both runs rebuilt the relocated consumer and installed the pinned runtime in the amd64 container under local arm64 emulation. These measurements do not establish a hosted CI bottleneck.

## Manual-Only Verifications

All in-scope host requirements should have agent-run browser evidence. Physical speaker output, alternate browsers/platforms, and game-content accessibility are explicitly out of scope.

## Validation Sign-Off

- [ ] Every planned task has an automated check or a named Wave 0 dependency.
- [ ] Sampling continuity: no three consecutive tasks without automated verification.
- [ ] Plans 02-01 through 02-03 cover every missing harness/oracle reference above; BFCache remains an unclaimed behavior distinct from required visibility pause/restore behavior.
- [ ] Commands are non-watch, use fresh relevant state, and fail on missing or mismatched evidence.
- [ ] Cold setup and warmed feedback timings are measured; no unmeasured optimization is treated as a bottleneck.
- [ ] Set `nyquist_compliant: true` only after Phase 2 verification confirms this map and all automated controls.

**Approval:** pending automated phase verification

## Planning Gates

- User activation and 48 kHz graph behavior were observed in pinned CFT 157.0.8103.50: CDP click yielded `isTrusted=true` and active user activation, the click-created context ran at 48 kHz, and AnalyserNode RMS was 0.200000003 for constant 0.2 PCM. These observations guide the early executable Start control but do not pre-pass actual Muhtari PCM acceptance.
- Target activation alone kept `document.visibilityState=visible` with no event; `Emulation.setPageVisibilityState` is unimplemented. `Page.setWebLifecycleState({state:"frozen"})` produced hidden but did not restore visible on `active`. The confirmed pinned-route window mechanism is `Browser.getWindowForTarget` plus `Browser.setWindowBounds`: minimized yielded page-observed `{state:hidden,hidden:true,events:[hidden]}` and normal yielded `{state:visible,hidden:false,events:[hidden,visible]}`. Use this browser-driven lifecycle for required hide/restore pause testing, without conflating it with target activation or BFCache. Same-origin `/` → `/next` → back emitted `pagehide/pageshow` with `persisted=false`; `Page.backForwardCacheNotUsed` reports `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`. BFCache remains unclaimed and does not block visibility lifecycle coverage.
- Scenario commands are `scripts/check-browser-host-worktree.sh host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-ui`; the wrapper tests uncommitted worktree snapshots. Final `scripts/check-browser-package.sh` still requires and archives clean HEAD. Keep Phase 3 responsible for the canonical local/required Linux CI route.
