---
phase: "02"
slug: "real-browser-host"
status: validated
nyquist_compliant: true
wave_0_complete: true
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
| **Estimated runtime** | The browser scenario itself took 3.7–4.0 seconds in the latest UI/audio/lifecycle reports; pinned browser setup and execution added about 24–30 seconds. Whole wrapper times also include a fresh relocated package build and varied by route. These measurements are local amd64-under-arm64 results, not hosted CI timings. |

## Sampling Rate

- **After each implementation task:** Run its narrowest deterministic or browser scenario once Wave 0 exposes it; until then, run only the relevant existing route.
- **After each plan wave:** Run all affected installed-consumer scenarios against the same moved JS/Wasm artifacts and a fresh browser profile.
- **Before phase verification:** Require all HOST-01 through HOST-05 evidence through the installed consumer and run `./scripts/check.sh` after the final source/build change.
- **Max feedback latency:** Unmeasured. Aim for a warmed single-scenario path below 30 seconds only if measurement supports it; do not gate on an assumed target.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command / Seam | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|---------------------------|-------------|--------|
| 02-01-T1 | 02-01 | 1 | HOST-01, HOST-03 | T-02-01, T-02-03 | Exact-profile valid fixture loads and advances once; raw INDEX8 and actual Canvas pixels match frozen oracle; changed-pixel control fails; trusted Start executes a 48 kHz test graph | Installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-tracer` — `build/browser-host-worktree/host-tracer-20261110T031700Z-22713/browser-report.json` (`browser-pass`, snapshot tree `c044fa2ad0e60d2ba2557397272480c0bacb55bd`) | `tests/browser/cdp.mjs`, `tests/web-consumer/consumer-host.js` | ✅ pass |
| 02-01-T2 | 02-01 | 1 | HOST-01, HOST-04/05 feasibility | T-02-01, T-02-02, T-02-03 | Invalid files refuse at correct boundary and valid retry succeeds; probe records trusted activation/48 kHz graph and confirmed minimize/normal hidden-visible events; BFCache remains unsupported and unclaimed | Installed consumer plus pinned-CFT feasibility probe | `scripts/check-browser-host-worktree.sh host-content` — `build/browser-host-worktree/host-content-20261110T035902Z-16514/browser-report.json` (`browser-pass`, snapshot tree `540a03c300dce90615a9d5bf2ed866ace8e6cb8c`) | `tests/browser/cdp.mjs`, `tests/web-consumer/consumer-host.js` | ✅ pass |
| 02-02-T1 | 02-02 | 2 | HOST-02 | T-02-04, T-02-05 | Five supported bits, key releases/repeats, rational cadence, one-call/no-overlap rule and deterministic no-catch-up pass; repeated mapped keys do not scroll; minimized hidden transition clears input and pauses guest work | Deterministic scheduler plus installed public-consumer browser integration | Final-tree refresh: `scripts/check-browser-host-worktree.sh host-input` — `build/browser-host-worktree/host-input-20261110T095055Z-46304/browser-report.json` (`browser-pass`, `repeat_default_prevented: true`, snapshot based on docs-only HEAD after product source `1911a59`) | `tests/browser/cdp.mjs`, `tests/web-consumer/consumer-host.js` | ✅ pass |
| 02-02-T2 | 02-02 | 2 | HOST-04 | T-02-06 | Trusted Start/Resume, actual Muhtari PCM counts/bounds, graph activity and interruption cleanup pass; changed sample control fails; injected failed Start/Resume preserve state and retry correctly | Installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-input-audio` — `build/browser-host-worktree/host-input-audio-20261110T083841Z-6162/browser-report.json` (`browser-pass`, exact tree `e84f0c508b86e9b6e5b74a3a757c50b90474c4f7`) | `tests/browser/cdp.mjs`, `tests/web-consumer/consumer-host.js` | ✅ pass |
| 02-03-T1 | 02-03 | 3 | HOST-05 | T-02-07, T-02-08 | Minimize/normal yields actual hidden/visible events; hidden/pagehide pauses and clears, restored visibility stays paused until explicit resume; pagehide cleanup, double Stop and stale-callback no-call pass; BFCache remains unclaimed | Pinned-CFT lifecycle integration | `scripts/check-browser-host-worktree.sh host-lifecycle` — `build/browser-host-worktree/host-lifecycle-20261110T092238Z-59757/browser-report.json` (`browser-pass`, worktree snapshot tree `f20524af0552a941a20cee762ecc67956e824439`) | `tests/browser/cdp.mjs`, `tests/browser/host-lifecycle.tdd.test.mjs` | ✅ pass |
| 02-03-T2 | 02-03 | 3 | HOST-05 | T-02-09 | Approved control order/copy including accepted-file state, focus, status, canvas semantics, responsive layout and session-only warning are observable; hidden copy is checked during real minimized state | Installed public-consumer browser integration | `scripts/check-browser-host-worktree.sh host-ui` — `build/browser-host-worktree/host-ui-20261110T091201Z-52080/browser-report.json` (`browser-pass`, worktree snapshot tree `f84c847edbc7027e965d160300008e1df6b6e194`) | `tests/browser/cdp.mjs`, `tests/web-consumer/consumer.html` | ✅ pass |

## Wave 0 Requirements

- [x] `02-01-T1`: Wire generated fixture/oracle to raw INDEX8 and Canvas readback, with a deliberate pixel mutation control; add privacy-safe bridge counters for profile/load/advance/output/destroy.
- [x] `02-01-T2`: Cover pre-read size/empty refusal, malformed/truncated no-progress refusal, valid retry, request/persistence privacy and canary leakage.
- [x] `02-01-T2`: In the pinned Headless Shell, record trusted activation/audio graph success, query `/json/protocol`, and verify Browser window minimize/normal using page-observed hidden/visible states and events. Separately attempt BFCache and preserve `persisted=false` plus `BrowsingInstanceNotSwapped`/`BackForwardCacheDisabledForDelegate`; this does not waive or block supported HOST-05 lifecycle work.
- [x] `02-02-T1`: Add input/cadence controls and deterministic one-call/no-overlap controls.
- [x] `02-02-T2`: Add exact startup/steady PCM oracle, AudioBuffer/graph checks and audio interruption cleanup.
- [x] `02-03-T1`: Add lifecycle pause/restore and captured stale-callback generation/destroy-once checks.
- [x] `02-03-T2`: Assert approved document order, accessible control names, visible focus, status copy, canvas naming/fallback and responsive layout; make no full game-content WCAG claim.
- [x] Implement `scripts/check-browser-host-worktree.sh <scenario>` for runnable pinned-CFT scenarios over a temporary snapshot of the current worktree; it must permit uncommitted source, preserve source identity in reports, and clean up its temporary checkout. Keep `scripts/check-browser-package.sh`'s clean archived-HEAD requirement unchanged for final qualification.
- [x] Measure the warmed scenario commands after implementation; do not gate on an assumed latency target.

**Measured Plan 02-01 route times:** `host-tracer` completed in about 83 seconds and `host-content` in about 182 seconds end-to-end from evidence timestamps. The host-content browser setup/execution stage was 55 seconds after package build. The strict clean archived-HEAD route completed in about 201 seconds end-to-end, with a 57-second browser setup/execution stage. These measurements include this amd64-under-arm64 local environment and do not establish hosted CI timing.

**Measured Plan 02-02 route times:** `host-input` completed in about 87 seconds end-to-end with a 29-second browser setup/execution stage; the scenario itself took 4.3 seconds. `host-input-audio` completed in about 111 seconds end-to-end with a 32-second browser setup/execution stage; the scenario itself took 3.8 seconds. Both runs rebuilt the relocated consumer and installed the pinned runtime in the amd64 container under local arm64 emulation. These measurements do not establish a hosted CI bottleneck.

**Measured Plan 02-03 route times:** The final recorded `host-ui` scenario took 3.7 seconds, and the refreshed `host-lifecycle` scenario took 4.0 seconds; pinned browser setup/execution took about 28–30 seconds for `host-ui` and 24 seconds for the lifecycle rerun. Each route builds a fresh relocated consumer in the amd64 container under local arm64 emulation. These measurements do not establish a hosted CI bottleneck.

## Manual-Only Verifications

All in-scope host requirements have agent-run browser scenario evidence. Physical speaker output, alternate browsers/platforms, and game-content accessibility are explicitly out of scope. BFCache restore remains unclaimed because the pinned delegate reported `pageshow.persisted=false` with `BackForwardCacheDisabledForDelegate` and `BrowsingInstanceNotSwapped`; minimize/restore and pagehide lifecycle evidence is independent and passes.

## Validation Sign-Off

- [x] Every planned task has an automated check or a named Wave 0 dependency.
- [x] Sampling continuity: no three consecutive tasks without automated verification.
- [x] Plans 02-01 through 02-03 cover every missing harness/oracle reference above; BFCache remains an unclaimed behavior distinct from required visibility pause/restore behavior.
- [x] Commands are non-watch, use fresh relevant state, and fail on missing or mismatched evidence.
- [x] Cold setup and warmed feedback timings are measured; no unmeasured optimization is treated as a bottleneck.
- [x] Set `nyquist_compliant: true` after Phase 2 verification confirmed this map and all automated controls.

**Validation audit:** All six plan-task browser scenarios have passing behavioral evidence; the final-tree HOST-02 refresh at `host-input-20261110T095055Z-46304` also exercises the post-review repeated-key scroll-prevention assertion. `wave_0_complete: true` records that every listed harness/oracle prerequisite is present. Phase-level browser-package and native regression gates passed at product source `1911a59955189e890ac7647f1e6843848561e44d`; Nyquist compliance is confirmed.

## Phase-Level Checks

| Check | State | Evidence / reason |
|-------|-------|-------------------|
| Strict clean archived-HEAD package qualification: `scripts/check-browser-package.sh` | ✅ pass | Ran from a clean detached worktree at source `1911a59955189e890ac7647f1e6843848561e44d`. Package graph, relocated package identity, pinned Chrome positive consumer, and identity-mismatch refusal passed. Report: `build/browser-package/20261110T093155Z-97240/evidence/browser-report.json`; compile route: `build/browser-package/20261110T093155Z-97240/evidence/compile-route.log`. |
| Native regression suite: `./scripts/check.sh` | ✅ pass | Same source commit `1911a59955189e890ac7647f1e6843848561e44d`; CTest passed 40/40 in 176.07 seconds, required-result validation passed 51/51, and installed save/restart plus fresh-process snapshot and battery-snapshot consumers passed. Evidence: `build/native-check/phase2-1911a59/ctest-output.log`, `verification-identity.txt`, and `relocation-reports/`. |

All six task-level browser routes and both phase-level regression checks pass. The goal-backward Phase 2 verification confirms this map; `nyquist_compliant: true` is therefore retained.

## Planning Gates

- User activation and 48 kHz graph behavior were observed in pinned CFT 157.0.8103.50: CDP click yielded `isTrusted=true` and active user activation, the click-created context ran at 48 kHz, and AnalyserNode RMS was 0.200000003 for constant 0.2 PCM. These observations guide the early executable Start control but do not pre-pass actual Muhtari PCM acceptance.
- Target activation alone kept `document.visibilityState=visible` with no event; `Emulation.setPageVisibilityState` is unimplemented. `Page.setWebLifecycleState({state:"frozen"})` produced hidden but did not restore visible on `active`. The confirmed pinned-route window mechanism is `Browser.getWindowForTarget` plus `Browser.setWindowBounds`: minimized yielded page-observed `{state:hidden,hidden:true,events:[hidden]}` and normal yielded `{state:visible,hidden:false,events:[hidden,visible]}`. Use this browser-driven lifecycle for required hide/restore pause testing, without conflating it with target activation or BFCache. Same-origin `/` → `/next` → back emitted `pagehide/pageshow` with `persisted=false`; `Page.backForwardCacheNotUsed` reports `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`. BFCache remains unclaimed and does not block visibility lifecycle coverage.
- Scenario commands are `scripts/check-browser-host-worktree.sh host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-ui`; the wrapper tests uncommitted worktree snapshots. Final `scripts/check-browser-package.sh` still requires and archives clean HEAD. Keep Phase 3 responsible for the canonical local/required Linux CI route.

## Validation Audit 2026-11-10

| Metric | Count |
|---|---|
| Gaps found | 2 |
| Resolved | 2 |
| Escalated | 0 |
