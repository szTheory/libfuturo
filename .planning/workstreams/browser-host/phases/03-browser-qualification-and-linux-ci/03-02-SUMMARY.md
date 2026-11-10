---
phase: 03-browser-qualification-and-linux-ci
plan: "02"
subsystem: testing
tags: [browser, CDP, Emscripten, provenance, timing]
requires:
  - phase: 03-browser-qualification-and-linux-ci
    provides: One relocated-consumer suite covering seven browser scenarios
provides:
  - Versioned, mutation-tested browser provenance bound to actual compiler/link and served artifact identities
  - Host/container/Node stage timing with a strict host-side finalizer
affects: [03-03, 03-04, 03-05, VERIFY-01, VERIFY-02]
actuals:
  tokens: 32126
  tasks: 2
  commits: 5
tech-stack:
  added: []
  patterns: [ordered CMake link-command capture, monotonic timing domains, host-finalized qualification]
key-files:
  created: []
  modified:
    - scripts/check-browser-package.sh
    - tests/browser/cdp.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification.test.mjs
key-decisions:
  - "Derive ordered linker settings from CMake link.txt and preserve response-file content; do not evaluate captured shell text."
  - "Keep host, container and Node clocks in separate domains; container stages are nested inside docker_run and total."
  - "Use EXIT_RUNTIME=0 in the temporary browser consumer so public C callbacks remain available after main returns."
  - "Mark local queue time unavailable and keep runtime package inventory explicitly unpinned."
patterns-established:
  - "Identity and timing facts must agree across consumer, CDP scenario and aggregate reports before PASS."
  - "The container can emit only qualification-finalizing; host-side completion and strict validation create qualification-pass."
requirements-completed: []
coverage:
  - id: D1
    description: "All seven scenarios pass against a report bound to source/core/profile/fixture, actual link settings, installed archives, served JS/Wasm, browser and runtime identities."
    requirement: VERIFY-01
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh all; build/browser-host-worktree/all-20261110T170303Z-38405/browser-qualification.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Field mutations reject missing or mismatched identity and timing data; only complete host-finalized evidence can pass."
    requirement: VERIFY-02
    verification:
      - kind: unit
        ref: "node --test tests/browser/qualification.test.mjs (119/119 pass)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The report contains monotonic setup/build/install/browser/scenario/total durations with explicit clock domains, nesting, cache observations and local queue unavailability."
    requirement: VERIFY-01
    verification:
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261110T170303Z-38405/browser-qualification.json#timings"
        status: pass
    human_judgment: false
duration: 125min
completed: 2026-11-10
status: complete
---

# Phase 03 Plan 02: Observed Provenance and Stage Timing Summary

**Browser evidence now binds the real CMake link command and served artifacts to a validated, clock-domain-aware report; only host finalization can mark qualification passed.**

## Performance

- **Duration:** 125 min, from the Plan 03-01 closeout state timestamp to final diagnostic completion.
- **Started:** 2026-11-10T14:58:08Z
- **Completed:** 2026-11-10T17:03:03Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- Recorded the source snapshot, exact Muhtari API/ABI/behavior tuple, profile/configuration, generated fixture, SDK/compiler, package archives, complete generated link command, served JavaScript/WebAssembly, pinned Chrome archive/version/revision, Node runtime and installed package inventory.
- Bound all seven scenario reports to observed browser response hashes and the same aggregate identity. Captured ordered `link.txt` arguments and response-file digests without evaluating the command.
- Added host/container/Node monotonic timing with raw interval boundaries. The host finalizer validates the complete report and writes `qualification-pass` only after Docker returns.
- Corrected the browser test consumer to use `-sEXIT_RUNTIME=0`, so its public APIs remain available to asynchronous host event handlers after `main()` returns. The no-store history probe now waits for the freshly loaded runtime after BFCache declines restoration.
- Kept local queue timing unavailable, runtime package inventory classified as installed-unpinned, and identity assurance limited to lineage/mismatch detection rather than authentication.

## Verification

- `node --test tests/browser/qualification.test.mjs` — PASS, 119/119 field-level identity, timing and finalizer controls.
- `bash -n scripts/check-browser-package.sh`; `node --check tests/browser/qualification.mjs`; `node --check tests/browser/cdp.mjs`; embedded consumer-report JavaScript syntax check; `git diff --check` — PASS.
- `scripts/check-browser-host-worktree.sh all` — PASS, seven scenarios once against one relocated consumer. Finalized report: `build/browser-host-worktree/all-20261110T170303Z-38405/browser-qualification.json`; run ID `1794330293560-1690-6b0e5c15ff`.
- `node tests/browser/qualification.mjs --validate` — PASS after host finalization.
- Final local timing observations: outer setup/image 0.83 s; package configure 11.49 s; package build 24.07 s; install/relocation 10.01 s; consumer configure 2.47 s; consumer build 8.84 s; browser setup 19.73 s; seven serial scenarios 72.91 s; Docker interval 168.23 s; outer total 169.07 s. Container and scenario stages are nested inside the Docker and total intervals and must not be added twice.
- The observed route was local macOS arm64 through a linux/arm64 Docker daemon and an emulated linux/amd64 SDK container. This is a worktree-snapshot diagnostic, not canonical clean-archived-HEAD or hosted CI evidence. Queue time is explicitly unavailable locally.

## Task Commits

1. Task 1 RED identity/link controls — `35308f2`; live-runtime consumer correction — `47268c3`; provenance implementation — `05fee07`.
2. Task 2 RED timing controls — `8dfbcd6`; timing/finalizer implementation — `fd0e96a`.

## Deviations and Issues Resolved

- The browser consumer originally linked with `EXIT_RUNTIME=1`; the host calls its exported C functions after the consumer's `main()` returns. The temporary relocated consumer now uses `EXIT_RUNTIME=0`, and mutation controls require that exact final link setting. The [official Emscripten settings reference](https://emscripten.org/docs/tools_reference/settings_reference.html) describes `EXIT_RUNTIME=0` as keeping the runtime available to later JavaScript event handlers.
- The pinned Chromium route rejects BFCache for the `no-store` page and performs a new document/Wasm load. The test harness now waits for the runtime-ready signal before checking C exports after history navigation; it continues to report BFCache as not qualified.
- The container-side provisional pass was replaced by a finalizing state. The host-side finalizer supplies outer timing and is the sole path that emits canonical `qualification-pass`.

## Next Phase Readiness

Plans 03-03 (recurring CI) and 03-04 (consumer documentation) are independent and may proceed in parallel. Plan 03-05 remains after both and owns the final clean-source and hosted Linux evidence. Phase requirements VERIFY-01/02 and DOC-01 remain pending until their full phase acceptance paths pass.

---
*Phase: 03-browser-qualification-and-linux-ci*
*Completed: 2026-11-10*
