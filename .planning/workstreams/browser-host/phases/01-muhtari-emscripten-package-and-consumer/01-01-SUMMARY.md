---
phase: 01-muhtari-emscripten-package-and-consumer
plan: "01"
subsystem: build
tags: [cmake, emscripten, muhtari, api-8, browser-package]

requires: []
provides:
  - Exact Muhtari v0.11.1/API 8 Emscripten static build and graph guard.
  - Relocatable libfuturo::web package with colocated Muhtari dependency and source/toolchain identity.
affects: [browser-host-plan-02]

actuals:
  tokens: 10523.5
  tasks: 2
  commits: 3
plan_head_before: fface22ac087b3c4bcbe8df8cc5cc4e1a073b0a0
plan_head_after: 84d9f28e730b66eeb53c03d71da8097c8437bc83

tech-stack:
  added: [Emscripten SDK 7.0.0 build toolchain]
  patterns:
    - Separate opt-in browser CMake graph that exits before native-only core setup.
    - Exported platform-qualified target with dependency and relocation validation.

key-files:
  created:
    - cmake/libfuturoWebConfig.cmake.in
    - scripts/check-browser-package.sh
    - tests/web-package/CMakeLists.txt
  modified:
    - CMakeLists.txt
    - src/libfuturo_internal.h
    - src/synthetic.c
    - src/muhtari_adapter.c

key-decisions:
  - "Keep the browser build as a separate libfuturo::web package linked only to the exact Muhtari API 8 archive."
  - "Include the SDK digest, target/compiler settings, and full LibFuturo source SHA in the browser build fingerprint."
  - "Use C11 timespec_get only for the Emscripten clock path; retain native monotonic timing and snapshot identity semantics."

requirements-completed: []

coverage:
  - id: D1
    description: Exact Muhtari v0.11.1/API 8 adapter compiles in a graph with no Nesturbator dependency.
    requirement: BUILD-01
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh --compile-only (build/browser-package/20261109T185633Z-19784/evidence/compile-route.log)
        status: pass
    human_judgment: false
  - id: D2
    description: The separately identified web package installs, relocates, and resolves its colocated Muhtari archive without Nesturbator.
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh --package-only (build/browser-package/20261109T193030Z-79247/evidence/compile-route.log)
        status: pass
    human_judgment: false
  - id: D3
    description: The native default and required API 7 checks remain green after the CMake graph change.
    requirement: BUILD-01
    verification:
      - kind: integration
        ref: ./scripts/check.sh (build/check/ctest-output.log#installed_macos_host)
        status: fail
    human_judgment: true
    rationale: The installed macOS host test aborts in AVFAudio while constructing AVAudioPlayerNode; a maintainer must establish the result on the supported macOS test environment before BUILD-01 can be marked complete.

duration: 57min
completed: 2026-11-09
status: halted
---

# Phase 01 Plan 01: Muhtari Emscripten Package and Consumer Summary

**Muhtari v0.11.1/API 8 Emscripten static package with a relocatable libfuturo::web target and source/toolchain fingerprint**

## Performance

- **Duration:** 57 min
- **Started:** 2026-11-09T18:36:58Z
- **Completed:** 2026-11-09T19:34:21Z
- **Tasks:** 2
- **Files created or modified:** 7

## Accomplishments

- Added an explicit `LIBFUTURO_BUILD_WEB` route that builds the Muhtari API 8 adapter and shared dispatcher before native-only Nesturbator setup. The browser archive is `libfuturo-web.a`.
- Added a pinned Emscripten 7.0.0 compile route and graph control. The selected Muhtari revision is `d58f125297c4d63a7a8108112a5eafff6f53a76a` (v0.11.1, API 8, ABI 1, behavior 6); no Nesturbator target, archive, fetch, or dispatcher is present in the browser package.
- Exported `libfuturo::web` and a distinct `libfuturo_web` config. The package installs the Muhtari archive, config, header, license, and notices beside the web archive; the relocated consumer check verifies target paths, core/profile/configuration identity, toolchain fingerprint, source SHA, and absence of Nesturbator.
- Recorded the exact SDK digest and `linux/amd64` target. Docker ran the pinned image on the `linux/aarch64` daemon with x86_64 emulation; Emscripten reported `emcc 7.0.0`, CMake `3.28.3`, and the LibFuturo build used `-O3 -DNDEBUG -std=c17`.

## Task Commits

1. **Task 1: Build the exact Muhtari adapter through an opt-in web-only graph** — `3ffafce` (`feat`)
2. **Task 2: Export a distinct web package and prove native route preservation** — `a1e3611` (`feat`)
3. **Task 2 follow-up: bind the full source SHA into the package identity** — `84d9f28` (`fix`)

## Files Created/Modified

- `CMakeLists.txt` — Early web-only build branch, exact SDK/core fingerprint, and package export rules.
- `cmake/libfuturoWebConfig.cmake.in` — Relocatable web package config and strict colocated Muhtari validation.
- `scripts/check-browser-package.sh` — Pinned compile-only and package-only routes with preserved logs.
- `tests/web-package/CMakeLists.txt` — Build graph and relocated export checks.
- `src/libfuturo_internal.h`, `src/synthetic.c` — Web build identity and dispatcher exclusion of native Nesturbator paths.
- `src/muhtari_adapter.c` — Emscripten-compatible clock acquisition while preserving native timing and identity behavior.

## Decisions Made

- Keep the web package separately named and platform-qualified so it cannot be mistaken for the native target.
- Include the full LibFuturo source SHA in the browser package metadata and build ID. The Linux container cannot resolve the host worktree’s linked `.git` path, so the build driver passes the host SHA explicitly and the relocated package test checks it.
- Use `timespec_get` only under `__EMSCRIPTEN__` after the pinned compiler rejected `clock_gettime` and `CLOCK_MONOTONIC`; the native path and snapshot identity fields remain unchanged.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Include the full LibFuturo source SHA in the browser package fingerprint**

- **Found during:** Task 2 package verification.
- **Issue:** The browser build ran in a container that could not resolve the linked worktree’s `.git` file. The route logged the host source SHA, but CMake fell back to an `unversioned` source fingerprint.
- **Fix:** Pass the full host SHA into the web CMake route, expose it in the exported package config, and assert the exact value after relocation.
- **Files modified:** `CMakeLists.txt`, `cmake/libfuturoWebConfig.cmake.in`, `scripts/check-browser-package.sh`, `tests/web-package/CMakeLists.txt`.
- **Verification:** The final committed-source `scripts/check-browser-package.sh --package-only` run passed both graph and relocation tests.
- **Committed in:** `84d9f28`.

**Total deviations:** 1 auto-fixed (Rule 1). **Impact:** The correction makes the browser package identity traceable to the committed source; it does not add a runtime dependency.

## Verification and Issues Encountered

- `scripts/check-browser-package.sh --compile-only` passed: the exact Muhtari source and adapter compiled and the graph CTest passed.
- `scripts/check-browser-package.sh --package-only` passed from committed source `84d9f28e730b66eeb53c03d71da8097c8437bc83`; graph and relocated export CTests passed, including the full source SHA assertion.
- `git diff --check` and `bash -n scripts/check-browser-package.sh` passed.
- The first `./scripts/check.sh` run reported 38/40 CTests passing. `process_tree_cleanup` initially exceeded its handshake window and retained its task-owned scratch at `/private/var/folders/f3/f0clj9rd2zb85n2c849wcsrc0000gn/T/libfuturo-process-tree.63E2ge`; the scratch is preserved. The final canonical run passed `process_tree_cleanup` (8.55 seconds), the API 7/default-off package mode, corpus, and relocated consumer checks.
- The final `./scripts/check.sh` run still exited 1: 39/40 CTests passed, while `installed_macos_host` failed because `host_timing` aborted in AVFAudio during `-[AVAudioPlayerNode init]` with `required condition is false: comp != nullptr`. Save/restart, fresh-process snapshot, and battery snapshot consumers passed. No out-of-plan host test files were changed.

## User Setup Required

None.

## Next Phase Readiness

The browser compile and relocated package are ready for the consumer plan, but the plan remains halted because its required native regression command is not green. The next action is to resolve or rule out the AVFAudio host condition on the supported macOS test environment, then rerun `./scripts/check.sh`. Keep BUILD-01 pending until that check passes; do not proceed to plan 02 yet.

---
*Phase: 01-muhtari-emscripten-package-and-consumer*
*Completed: 2026-11-09*

## Self-Check: PASSED

- Summary file exists at the planned workstream phase path.
- Task commits `3ffafce`, `a1e3611`, and `84d9f28` are ancestors of HEAD.
