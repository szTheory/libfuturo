---
phase: 02-real-browser-host
plan: 01
subsystem: browser-host
tags: [chromium, cdp, emscripten, muhtari, canvas, web-audio]

# Dependency graph
requires:
  - phase: 01-muhtari-emscripten-package-and-consumer
    provides: Relocated Muhtari API 8 package, public consumer, pinned SDK and browser route
provides:
  - Browser host controller for exact-profile file validation, public load/advance, indexed Canvas output and trusted Start audio graph
  - CDP scenarios for refusal/retry, oracle pixels, privacy boundaries, visibility and BFCache feasibility
  - Worktree-aware pinned-browser scenario runner that preserves the strict clean archived-HEAD default route
affects: [02-02, 02-03, 03-browser-qualification-and-linux-ci]

# Actuals (#2632)
actuals:
  tokens: 24433
  tasks: 2
  commits: 3
commits: 3
plan_head_before: f0bac6b3468ad5b2289bb876ce972de490c88c33
plan_head_after: 5952dbe3c310a47313c1cc28cb0e8cf5165559dd

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Node built-in CDP automation against pinned Chrome for Testing
    - Public C bridge owns LibFuturo records; browser controller validates bounds and renders INDEX8
    - Separate worktree snapshots for scenario iteration and clean archived-HEAD qualification

key-files:
  created:
    - scripts/check-browser-host-worktree.sh
    - tests/web-consumer/consumer-host.js
    - .planning/workstreams/browser-host/phases/02-real-browser-host/02-01-VERIFICATION.md
  modified:
    - scripts/check-browser-package.sh
    - tests/browser/cdp.mjs
    - tests/web-consumer/CMakeLists.txt
    - tests/web-consumer/consumer.c
    - tests/web-consumer/consumer.html

key-decisions:
  - "Keep browser behavior in a plain JavaScript test host and route guest operations through the installed public C consumer."
  - "Use generated local fixtures, independent frame literals, and bounded CDP observations; do not persist or report private file identifiers or bytes."
  - "Use worktree snapshots only for selected scenarios; direct no-argument qualification remains a clean archived-HEAD build."
  - "Keep BFCache restoration unclaimed when the pinned headless delegate reports it disabled; verify actual minimize/restore visibility separately."

patterns-established:
  - "Profile and size gates run before File.arrayBuffer; oversized and empty content is refused before Wasm copies or public load."
  - "Privacy observations retain raw request/console values only in memory for scanning; reports store allowlisted paths or unmatched plus sanitized error kinds."
  - "Runtime package archives are cached by pinned SDK digest/platform while apt update and signature checks remain enabled."

requirements-completed: [HOST-01, HOST-03]
coverage:
  - id: D1
    description: "Exact-profile local A78 validation, bounded public load, refusal boundaries and valid retry through the relocated consumer."
    requirement: HOST-01
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-content; build/browser-host-worktree/host-content-20261110T035902Z-16514/browser-report.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Generated fixture output matches independent raw INDEX8 and actual Canvas pixels; changed-pixel control is rejected."
    requirement: HOST-03
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-tracer; build/browser-host-worktree/host-tracer-20261110T031700Z-22713/browser-report.json"
        status: pass
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-content; valid retry frame oracle in build/browser-host-worktree/host-content-20261110T035902Z-16514/browser-report.json"
        status: pass
    human_judgment: false
  - id: D3
    description: "Trusted Start/audio graph, browser-window visibility and same-origin BFCache feasibility are recorded as browser evidence."
    verification:
      - kind: e2e
        ref: "build/browser-host-worktree/host-content-20261110T035902Z-16514/browser-report.json"
        status: pass
    human_judgment: false

# Metrics
duration: 145min
completed: 2026-11-09
status: complete
---

# Phase 02-01: Real Browser Host Tracer and Input Boundaries Summary

**The relocated Muhtari consumer now loads a generated A78 fixture through a real browser host, verifies the 320×242 Canvas output, and fails closed on invalid content.**

## Performance

- **Duration:** 145 minutes from the plan record through final verification and closeout.
- **Started:** 2026-11-09T20:50:48-05:00 (first plan commit; implementation work was in progress before the first task commit).
- **Completed:** 2026-11-09T23:15:57-05:00.
- **Tasks:** 2.
- **Files modified:** 7.
- **Measured change size:** 97,732 diff bytes / 4 = 24,433 estimate-scale tokens.

## Accomplishments

- Added the plain-JavaScript host controller and small public C bridge for exact profile checks, bounded file handling, one load/advance, independent INDEX8 and Canvas rendering, and a trusted 48 kHz Web Audio graph.
- Added browser assertions for empty, oversized, malformed and truncated content; zero progress/advance on refusals; valid retry; profile query/read order; public Wasm-copy boundaries; canary privacy; minimize/restore visibility; and BFCache outcome.
- Added the worktree-aware pinned-CFT scenario wrapper. It reports original checkout HEAD and the synthetic snapshot/tree identity, preserves scenario evidence after cleaning the temporary source copy, and leaves direct no-argument archived-HEAD qualification strict.
- Added digest-verified Chrome archive reuse and an SDK/platform-keyed apt archive cache. Apt refresh and package signature validation still run; repeated browser archive/package downloads were avoided.

## Task Commits

1. **Task 1 RED: browser host tracer gates** — `3b7cb29` (test).
2. **Task 1 GREEN: installed-consumer browser host** — `f4e69e6` (feat).
3. **Task 2: input refusal, retry and privacy boundaries** — `5952dbe` (test).

The final planning metadata commit is recorded after this file is self-checked.

## Verification Results

- `scripts/check-browser-host-worktree.sh host-tracer` passed. The report shows exact profile/configuration identity, public load and one progress step, trusted activation, 48 kHz audio graph activity, oracle-matching raw and Canvas pixels, and rejection of the changed-pixel control.
- `scripts/check-browser-host-worktree.sh host-content` passed on committed checkout `5952dbe`. Empty and oversized inputs had zero file reads, Wasm copies, public loads, progress and advances. Malformed and truncated inputs were rejected with blank Canvas and zero progress/advances; the valid retry then passed the frame and audio checks. Request, storage, console and report privacy checks passed with no network, console or CDP errors.
- The strict no-argument `scripts/check-browser-package.sh` route passed from a clean detached worktree at `5952dbe`. It retained `archived-head` source identity, built and relocated the package, ran positive and mismatch identity cases, and passed package export and cross-runtime identity CTests. Its report and compile log are preserved under `build/browser-package/20261110T040305Z-9012/evidence/`.
- `git diff --check`, both Node syntax checks, and `bash -n scripts/check-browser-package.sh` passed.
- Evidence timestamps put the host-tracer route at about 83 seconds end-to-end and host-content at about 182 seconds end-to-end. The host-content browser setup/execution stage was 55 seconds after package build; the strict route took about 201 seconds end-to-end, with a 57-second browser setup/execution stage. The pinned browser archive was reused after digest verification. Runtime package installation used the cached 48.1 MB archive set with zero archive bytes downloaded; apt index refresh took 6–10 seconds. These measurements describe this local route and do not establish a hosted CI bottleneck.

See [02-01-VERIFICATION.md](02-01-VERIFICATION.md) for the requirement-by-requirement evidence and browser limits.

## Decisions Made

- Keep this as a browser test consumer with a small explicit JS/C boundary; no new project dependency was needed.
- Keep raw URLs, query/body values, console text and generated canaries transient for scanning. Reports contain sanitized observations only.
- Keep official CFT artifact digest verification, signed apt metadata/package checks and the clean archived-HEAD route intact while reusing local artifacts.
- Treat BFCache as unsupported on this pinned delegate, not as a failed content or visibility check.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking environment] Use HTTPS for pinned SDK Ubuntu package sources.**
- **Found during:** Task 1 browser setup.
- **Issue:** The SDK image's HTTP Ubuntu package sources timed out in this environment while HTTPS endpoints responded.
- **Fix:** Rewrote only the in-container Ubuntu source URIs to HTTPS. Signed apt metadata and package verification remain enabled.
- **Files modified:** `scripts/check-browser-package.sh`.
- **Verification:** Both scenario routes and the strict archived-HEAD route installed the runtime and passed.
- **Committed in:** `5952dbe`.

**2. [Authorized efficiency improvement] Preserve repeatable browser setup artifacts with identity-bound caches.**
- **Found during:** Task 1 and Task 2 browser route setup.
- **Issue:** The isolated amd64 route repeatedly acquired a 122 MB browser archive and apt indexes/packages, delaying feedback.
- **Fix:** Reuse the official browser ZIP only after checking its full pinned SHA-256; retain apt lists and authenticated `.deb` archives under the SDK digest/platform key while running apt refresh and verification on each invocation. The empty docker-clean override is created safely and mounted read-only.
- **Files modified:** `scripts/check-browser-package.sh`, `scripts/check-browser-host-worktree.sh`.
- **Verification:** Subsequent routes reported the verified CFT archive reused and `0 B/48.1 MB` of apt packages fetched.
- **Committed in:** `3b7cb29` and `5952dbe`.

## Issues Encountered

- The pinned `linux/amd64` SDK runs under Docker's `linux/arm64` daemon emulation. The browser needed fontconfig and font packages for its approved `system-ui` stack; the runner now installs them in the ephemeral SDK container. No product dependency was added.
- `pageshow.persisted` was `false`. The delegate reported `BackForwardCacheDisabledForDelegate`, `BrowsingInstanceNotSwapped`, `JsNetworkRequestReceivedCacheControlNoStoreResource`, and `MainResourceHasCacheControlNoStore`. This outcome is recorded without blocking the supported minimize/restore visibility probe.
- The workstream state file used a legacy plan-position label that `state.advance-plan` could not parse. I normalized the current position and reran the SDK update; it now points to Plan 02-02.

## Carry-Forward to Plan 02-03

The current visibility/pagehide handler pauses before calling the guarded neutral-input helper. Because that helper returns while paused, held input may not be cleared. Plan 02-03 must add a real minimized/pagehide held-button assertion and fix the pause/clear ordering before claiming the phase lifecycle contract.

## User Setup Required

None. All in-scope checks ran locally without human-only verification.

## Next Phase Readiness

Plan 02-01 is complete and HOST-01/HOST-03 evidence is recorded. Plan 02-02 can implement input/cadence/audio behavior using this installed-consumer route. Plan 02-03 should pick up the held-input carry-forward above. This plan did not start either plan.

---
*Phase: 02-real-browser-host*
*Completed: 2026-11-09*

## Self-Check: PASSED

- Summary and plan verification artifacts exist.
- Task commits `3b7cb29`, `f4e69e6`, and `5952dbe` are ancestors of the committed plan head.
- The cited host-tracer, host-content, and archived-HEAD browser reports are present and report `browser-pass`.
