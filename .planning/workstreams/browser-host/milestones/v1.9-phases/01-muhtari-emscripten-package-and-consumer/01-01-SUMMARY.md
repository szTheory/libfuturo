---
phase: 01-muhtari-emscripten-package-and-consumer
plan: "01"
subsystem: build
tags: [cmake, emscripten, muhtari, api-8, browser-package]

requires: []
provides:
  - Exact Muhtari v0.11.1/API 8 Emscripten build through a Nesturbator-free graph.
  - Relocatable libfuturo::web package with colocated Muhtari dependency and source/toolchain identity.
affects: [browser-host-plan-02]

actuals:
  tokens: 10523.5
  tasks: 2
  commits: 6
plan_head_before: fface22ac087b3c4bcbe8df8cc5cc4e1a073b0a0
plan_head_after: ff517838b5d293192ca0a1aa5488b5aa42799eed

tech-stack:
  added: [Emscripten SDK 7.0.0 build toolchain]
  patterns:
    - Separate opt-in browser CMake graph that exits before native-only core setup.
    - Exported platform-qualified target with dependency, identity and relocation validation.
    - Browser package builds from a clean committed source archive whose SHA is embedded in package identity.

key-files:
  created:
    - cmake/libfuturoWebConfig.cmake.in
    - scripts/check-browser-package.sh
    - tests/web-package/CMakeLists.txt
    - tests/web-package/snapshot_identity_probe.c
    - tests/web-package/snapshot_identity_probe.cjs
  modified:
    - CMakeLists.txt
    - scripts/probe-process-tree-cleanup.sh
    - src/libfuturo_internal.h
    - src/synthetic.c
    - src/muhtari_adapter.c

key-decisions:
  - "Keep the browser build as a separate libfuturo::web package linked only to the exact Muhtari API 8 archive."
  - "Include the SDK digest, target/compiler settings, and full LibFuturo source SHA in the browser build fingerprint."
  - "Use timespec_get only for Emscripten clock acquisition; retain the native monotonic clock."
  - "Use a 24-byte Emscripten entropy nonce plus a module sequence for instance identity because this SDK's PID and wall clock are not unique enough; keep the API 8 battery-backed cross-runtime restore contract."
  - "Compile only a committed git archive and reject a dirty checkout so the reported source SHA always identifies the compiled bytes."

requirements-completed:
  - BUILD-01

coverage:
  - id: D1
    description: The exact Muhtari v0.11.1/API 8 adapter builds in the opt-in web graph without Nesturbator.
    requirement: BUILD-01
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh --package-only (build/browser-package/20261109T200707Z-77159/evidence/compile-route.log; source ff517838b5d293192ca0a1aa5488b5aa42799eed; graph=pass; Nesturbator=absent)
        status: pass
    human_judgment: false
  - id: D2
    description: The browser package installs and resolves its colocated Muhtari dependency after relocation with distinct web identity and no Nesturbator artifact.
    requirement: BUILD-01
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh --package-only (build/browser-package/20261109T200707Z-77159/evidence/compile-route.log; web_package_export=pass; relocated_identity=pass; Nesturbator=absent)
        status: pass
    human_judgment: false
  - id: D3
    description: Emscripten snapshot instance identities remain distinct across separate runtimes, while the qualified battery-backed snapshot restores successfully.
    requirement: BUILD-01
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh --package-only (build/browser-package/20261109T200707Z-77159/evidence/compile-route.log; web_snapshot_cross_runtime_identity=pass)
        status: pass
    human_judgment: false
  - id: D4
    description: The native default/API 7 route and its required installed-consumer checks remain green after the CMake changes.
    requirement: BUILD-01
    verification:
      - kind: integration
        ref: ./scripts/check.sh (build/check/verification-identity.txt; source commit 35b1f263072a7a856d327ed8e8a11cd4e282f540 plus the recorded CMakeLists.txt and scripts/probe-process-tree-cleanup.sh diff; build/check/ctest-output.log and build/check/required-results.tsv; 40/40 CTests in 217.33 seconds and 51/51 required results passed outside the restricted sandbox)
        status: pass
    human_judgment: false

duration: 57min
completed: 2026-11-09
status: completed
---

# Phase 01 Plan 01: Muhtari Emscripten Package and Consumer Summary

**Outcome:** Added an opt-in Muhtari-only Emscripten package for the exact v0.11.1/API 8 route. The existing native package identity remains separate, and the post-merge native regression route passes.

## Accomplishments

- Added an explicit `LIBFUTURO_BUILD_WEB` route that builds the Muhtari API 8 adapter and shared dispatcher before native-only Nesturbator setup. It produces `libfuturo-web.a` and does not fetch, define, compile, instrument, dispatch to, or link Nesturbator.
- Pinned Muhtari to `d58f125297c4d63a7a8108112a5eafff6f53a76a` (v0.11.1, API 8, ABI 1, behavior 6), the Emscripten image to `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, and the actual container platform to `linux/amd64`. Docker used x86_64 emulation on the local `linux/aarch64` daemon.
- Exported `libfuturo::web` through a distinct `libfuturo_web` package config. The package installs the Muhtari archive, config, header, license, and notices beside the web archive; relocation checks validate target paths, core/profile/configuration identity, SDK fingerprint, source SHA, and the absence of Nesturbator.
- Bound the source identity to the actual build input: the script refuses dirty or untracked checkout state and builds a read-only `git archive HEAD` snapshot whose full commit SHA is checked after relocation.
- Kept Emscripten clock adaptation under `__EMSCRIPTEN__`; native timing remains monotonic. Added a separate-runtime Wasm regression that freezes `Date.now`, verifies distinct instance identity, and confirms the documented battery-backed fresh-process restore succeeds.
- Made the existing process-tree cleanup regression tolerate slow worker startup with a bounded twelve-second setup window and an appropriately bounded CTest timeout. The timeout, termination, process ownership and cleanup assertions remain in place.

## Task Commits

1. `3ffafce` — Build the exact Muhtari adapter through an opt-in web-only graph.
2. `a1e3611` — Export a distinct web package and prove native route preservation.
3. `84d9f28` — Bind the full source SHA into package identity.
4. `dc1685d` — Preserve browser snapshot instance identity.
5. `9156fa4` — Use the Emscripten no-entry linker flag.
6. `ff51783` — Verify snapshot identity across runtimes.

## Checks

- `scripts/check-browser-package.sh --package-only` passed from clean committed source `ff517838b5d293192ca0a1aa5488b5aa42799eed`. The exact SDK build, graph control, separate-runtime snapshot test, package export test, and relocated identity check passed. The output reported `api=8`, the pinned Muhtari revision, `graph=pass`, `identity=pass`, and `nesturbator=absent`.
- `./scripts/check.sh` passed outside the workspace sandbox on macOS 26.6.2/arm64 after the final process-tree reaper adjustment. All 40 CTests passed in 217.33 seconds, including installed host audio initialization and the process-tree cleanup regression (9.40 seconds); all 51 required results passed, including relocated save/restart, fresh-process snapshot, battery snapshot, and Muhtari consumer routes. The hosted-current-profile row remained explicitly unsupported for this local Darwin-arm64 run. This is local timing evidence only; no hosted CI run occurred in this plan.
- The final focused `process_tree_cleanup` test passed 1/1 in 7.49 seconds. Shell syntax and patch whitespace validation also passed.

## Deviations and Review Fixes

1. **Emscripten snapshot instance identity:** Review showed that this SDK uses a fixed emulated PID and millisecond-resolution wall clock, so the initial identity tuple could collide across fresh runtimes. The Emscripten path now combines 24 bytes from `getentropy` with a module sequence; entropy failure refuses instance creation. The native identity path is unchanged. The cross-runtime test now checks both distinct identity and successful restore under the documented battery-backed contract.
2. **Emscripten link option:** The pinned SDK rejected `-sNO_ENTRY=1`; an exact-SDK linker probe established `-Wl,--no-entry` as the supported option. The package-only route now builds with it.
3. **Source provenance:** The container could not resolve the host worktree's linked `.git` path. The script now archives the clean committed source on the host, mounts it read-only, and passes the exact source SHA into CMake and package identity. A dirty-checkout control confirmed the route rejects dirty input before Docker.
4. **Native cleanup-test timing and failure cleanup:** The first post-merge run exposed a flaky readiness wait. The test now uses a bounded twelve-second setup window, deadline-derived diagnostics, a separate T+31 failure-cleanup window, and CTest's T+36 cap. Review also found and fixed an unbounded shell `wait`, macOS `ps` field/exit behavior, and a UID-validation mismatch. The bounded reaper checks one PID/parent/UID/state snapshot and only calls `wait` after exit is observable; its exceptional KILL fallback is limited to the released direct worker whose PID, ownership markers and script path match. The final focused run and full canonical route passed. An in-sandbox focused attempt exceeded its setup window; no test-owned processes remained, and the supported outside-sandbox route passed.

These are bounded LibFuturo-owned build/runtime and verification-harness adaptations. They add no shipped runtime dependency and do not change public API/ABI or native semantics.

## Scope and Next Step

Plan 01 completes `BUILD-01`. `BUILD-02` and `BUILD-03` remain pending: Plan 02 must build a separate public C consumer from relocated installed artifacts and prove that the final JavaScript/WebAssembly artifacts load in the selected Chromium environment. The package's Node runtime regression does not qualify that browser route.

---
*Phase: 01-muhtari-emscripten-package-and-consumer*
*Completed: 2026-11-09*

## Self-Check: PASSED

- Summary file exists at the planned workstream phase path.
- Task commits `3ffafce`, `a1e3611`, `84d9f28`, `dc1685d`, `9156fa4`, and `ff51783` are ancestors of the plan branch.
