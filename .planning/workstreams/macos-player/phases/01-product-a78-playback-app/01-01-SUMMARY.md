---
phase: 01-product-a78-playback-app
plan: "01"
subsystem: macos-host
tags: [appkit, macos, a78, muhtari, dogfood]
plan_head_before: 0b864afe1491a1c954acacaf61f8dcc0cc38793b
plan_head_after: d7bb31c9301814fcea781b60ac1746b503959d45
commits: 3
requirements-completed: []
key-files:
  created:
    - src/macos-host/LFHostApplication.h
    - src/macos-host/LFHostApplication.m
    - src/macos-host/CMakeLists.txt
    - tests/installed-macos-host/product-app-supervisor.m
  moved:
    - LFHost.h
    - LFHostSession.m
    - LFContentReader.h
    - LFContentReader.m
    - LFInputState.h
    - LFInputState.m
  modified:
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh
key-decisions:
  - Product and test targets use the same AppKit controller/session implementation; test entry and controls are selected by test-only compilation.
  - The product launches into the native A78 picker and accepts no product content or test command-line options.
  - Native app checks on this managed host run outside the restricted workspace sandbox after an observed LaunchServices sandbox false failure.
coverage:
  - id: P1-LAUNCH
    description: The built product bundle has the expected identity, opens its initial picker, and exits cleanly under exact-process supervision.
    requirement: APP-02
    verification:
      - kind: integration
        ref: "cmake --build build/macos-player --target libfuturo_player product_app_supervisor --parallel 2; ctest --test-dir build/macos-player --no-tests=error -R '^product_launch_smoke$' --output-on-failure (1/1 passed outside the sandbox, 2.86s)"
        status: pass
    human_judgment: false
  - id: P1-SESSION
    description: Product and test targets build from the promoted session source; timing and tracer checks remain green after relocation.
    requirement: LIFECYCLE-01
    verification:
      - kind: integration
        ref: "cmake --build build/macos-player --parallel 2; ctest --test-dir build/macos-player --no-tests=error -R '^(host_tracer|host_timing|product_launch_smoke)$' --output-on-failure (3/3 passed, 7.45s)"
        status: pass
    human_judgment: false
  - id: P1-INPUT-CONTENT
    description: Focused bounded-reader, keyboard, session-sampling, and product-picker-launch checks pass with reader and input implementations located only in the product source tree.
    requirement: "HOST-01, INPUT-01"
    verification:
      - kind: integration
        ref: "cmake --build build/macos-player --parallel 2; ctest --test-dir build/macos-player --no-tests=error -R '^(host_content|host_input|host_input_session|product_launch_smoke)$' --output-on-failure (4/4 passed, 7.59s)"
        status: pass
    human_judgment: false
  - id: P1-RELOCATION-SYNTAX
    description: Relocated-consumer script syntax and explicit copied-source-root ownership were checked; the complete canonical relocated route remains for the final phase gate.
    requirement: HOST-01
    verification:
      - kind: static
        ref: "sh -n tests/installed-consumer/relocate-consumer.sh; git diff --check; source ownership check (pass)"
        status: pass
    human_judgment: false
---

## Outcome

Created the local `libfuturo_player.app` target and a separate launch supervisor. The test executable now enters through a thin driver while both targets compile the same product-owned controller. Promoted the serialized session, bounded content reader, and keyboard input implementation into `src/macos-host`; the relocated-consumer setup receives its source root explicitly. No public SDK API/ABI, runtime dependency, or additional core/profile was added.

## Planning note

The plan checker found no blockers and warned that each plan touches 13 paths. This is a cohesive source/build-ownership move, and the three calibrated plans remain within their context budgets (48k, 28k, and 42k tokens). Splitting them further would preserve the same sequential CMake/source dependency chain while adding orchestration overhead, so the existing three-plan structure was retained.

## Verification and limits

The focused product launch, session/tracer, content/input, and relocation-script checks passed. The first sandboxed LaunchServices attempt returned `NSCocoaErrorDomain:259`; bundle metadata and ad-hoc signature were valid, and the exact same app-level smoke passed outside the restricted sandbox with picker visibility and exact process/window cleanup. Do not repeat the sandboxed launch on this host. A full `./scripts/check.sh` and the complete relocated package route were not run for this plan; Plan 03 owns the single full phase-gate run. Product-bundle absence of test-only controls is not yet qualified; Plan 03 adds the binary/bundle boundary controls. A pre-existing unused-helper warning in `LFHostTests.m` remains outside this plan.

## Commits

- `2b47cc6` — launch the shared product app through its picker.
- `837f184` — promote session implementation into product sources.
- `d7bb31c` — promote bounded content and keyboard sources.

## Next

Plan 02 promotes display/audio sources, adds the reproducible player check helper, and updates user guidance. No maintainer action is needed.
