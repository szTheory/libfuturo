---
phase: 05-installed-muhtari-session
plan: "01"
subsystem: core-integration
tags: [muhtari, c17, cmake, installed-consumer, index8, independent-oracle]
requires:
  - phase: 04-reproducible-installed-consumer
    provides: relocated consumer and controlled path-isolation route
provides:
  - Exact-pinned Muhtari profile through the public installed C API
  - Owned A78 joystick/audio diagnostic and independent 15-interval video/PCM oracle
  - Explicit Muhtari opt-in in the canonical check and required installed-session result
affects: [05-02, 05-03, phase-06, muhtari-session]
actuals:
  tokens: 36351
  tasks: 2
  commits: 7
  plan_head_before: ca38fb3c72077d57c30007664031e2a382a2aafa
  plan_head_after: 3c8d8f8845ea1e6af4683af563a5339fe6d7fdc2
tech-stack:
  added: [Muhtari 0.10.0 static core at the declared exact source pin]
  patterns: [default-off optional core, colocated installed dependency config, separate fixture and expectation oracle]
key-files:
  created:
    - src/muhtari_adapter.c
    - cmake/MuhtariProbe.cmake
    - cmake/muhtariConfig.cmake.in
    - tests/installed-consumer/muhtari_fixture.h
    - tests/installed-consumer/muhtari_oracle.h
    - tests/installed-consumer/muhtari_session.c
    - docs/muhtari-profile.md
    - docs/muhtari-session-fixture.md
  modified:
    - include/libfuturo/libfuturo.h
    - src/libfuturo_internal.h
    - src/synthetic.c
    - src/nesturbator_adapter.c
    - CMakeLists.txt
    - scripts/check.sh
    - tests/installed-consumer/relocate-consumer.sh
    - docs/contract.md
key-decisions:
  - "Keep Muhtari optional and default-off; the canonical proof explicitly enables it and asserts the configured cache value."
  - "Use a project-authored diagnostic with literal expected indexed pixels, sample counts, and canonical PCM hashes derived before runtime comparison."
  - "Report guest frame advances and native core ticks separately; the selected Muhtari API does not expose source tick values."
patterns-established:
  - "Fixture generation and independent expected-value logic live in separate test-owned headers."
  - "The installed route verifies a normal downstream link and runs the consumer with checkout, build, and staging paths blocked."
requirements-completed: []
coverage:
  - id: D1
    description: "The enabled public profile reports exact cadence, input mask/sample point, INDEX8 geometry, audio format, bounds, and unsupported capabilities."
    requirement: CORE-09
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh (required Muhtari installed-session row)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The selected exact-pinned core loads the owned diagnostic through the public consumer; refused-load continuation remains for Plan 05-02."
    requirement: REAL-03
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session"
        status: pass
    human_judgment: false
  - id: D3
    description: "All ten joystick bits, released and mixed controls, repeated held state, startup sampling, raw indexed output, the full finite PCM sequence, and caller-owned output lifetimes pass the independent consumer oracle."
    requirement: CORE-10
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh (21/21 CTests; required-result validation 24/24)"
        status: pass
    human_judgment: false
  - id: D4
    description: "The separate installed consumer configures, links and runs after prefix relocation without checkout, build, or staging paths."
    requirement: CONS-03
    verification:
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh (combined relocated save/restart route)"
        status: pass
    human_judgment: false
duration: 51min
completed: 2026-11-02
status: complete
---

# Phase 5 Plan 1: Installed Muhtari Session Summary

**The exact-pinned Muhtari core now runs through a moved public installation, with all ten joystick controls checked against independent INDEX8 and PCM expectations.**

## Performance

- **Duration:** 51 min
- **Started:** 2026-11-02T17:39:29Z
- **Completed:** 2026-11-02T18:30:29Z
- **Tasks:** 2
- **Files modified:** 24
- **Task time:** Task 1 took about 32 min through the tracer commit; Task 2 took about 13 min through the expanded fixture and PCM-model documentation commits.
- **Latest canonical route:** about 93 sec across configure (2 sec), required build (4 sec), CTest (64 sec), and relocated-consumer stages (23 sec), as recorded in `build/check/verification-identity.txt`.

## Accomplishments

- Added the optional `muhtari-ntsc-v1` adapter and colocated installed Muhtari target at source pin `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`; the base package remains default-off.
- Ran the generated 16,512-byte A78 diagnostic through the relocated public consumer. The complete input sequence covers all ten control bits, release, both-fire, mixed and repeated masks, and a later input change.
- Independently checked the startup partial image, each steady raw index image, sample counts, and complete PCM hashes for 15 calls. The expanded fixture digest is `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`.
- Made `scripts/check.sh` explicitly configure Muhtari ON and assert the cache remains ON; required-result validation includes the distinct installed Muhtari session.

## Task Commits

1. **Task 1: Installed Muhtari tracer** — `e6049d4` (test, RED), `71b019d` (feat, GREEN).
2. **Task 2: All supported port controls and independent oracle** — `3a474ec`, `ba8af4e`, `e02ce3e` (test, RED/refined oracle), `15a50d2` (test, GREEN), `3c8d8f8` (docs, PCM derivation).

## Files Created/Modified

- Public contract and adapter: `include/libfuturo/libfuturo.h`, `src/libfuturo_internal.h`, `src/muhtari_adapter.c`, `src/synthetic.c`, `src/nesturbator_adapter.c`.
- Optional dependency and package: `cmake/MuhtariProbe.cmake`, `cmake/muhtariConfig.cmake.in`, `cmake/libfuturoConfig.cmake.in`, `CMakeLists.txt`.
- Verification: `scripts/check.sh`, `cmake/ValidateRequiredResults.cmake`, `cmake/CheckInstrumentationScope.cmake`, and the installed-consumer CMake, fixture, oracle, test, and relocation files.
- Documentation and RED evidence: `docs/contract.md`, `docs/muhtari-profile.md`, `docs/muhtari-session-fixture.md`, and four task evidence JSON records under this phase directory.

## Decisions Made

- Keep the real core optional and default-off, with the enabled install carrying its own declared Muhtari config, archive, header, license, and third-party notices.
- Use raw MARIA color numbers as the public INDEX8 value and keep profile frame-advance units distinct from unavailable native core ticks.
- Keep the 6502 fixture, independently derived expected values, and consumer comparator separate. The PCM oracle hashes canonical little-endian S16 bytes.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Canonical route inherited Muhtari OFF from the build cache.**
- **Found during:** Task 1, first canonical route.
- **Issue:** `scripts/check.sh` did not explicitly enable the optional proof, so the existing cache left Muhtari OFF and the required consumer result was absent.
- **Fix:** The script now configures `LIBFUTURO_ENABLE_MUHTARI=ON` and immediately asserts the cache value, preventing a future configure from silently dropping the proof. Two malformed boolean predicates in the required-result validator were also corrected when diagnosing that route.
- **Verification:** The final canonical run passed all 21 CTests and validated 24 required results.
- **Committed in:** `71b019d`.

**2. [Rule 1 - Test oracle] Expanded sample-count vector used the old call positions after two controls were inserted.**
- **Found during:** Task 2 focused consumer run.
- **Issue:** The extra released and both-fire intervals advance the 88/13,125 accumulator, shifting the later expected counts.
- **Fix:** Recomputed all 15 counts directly from the documented 8,190-tick startup interval and 119,402-tick steady intervals; no observed count was copied into the oracle.
- **Verification:** The old fixture now fails specifically on the missing direction response, and the expanded fixture passes the source test, relocated consumer, and canonical route.
- **Committed in:** `e02ce3e` (oracle RED evidence) and `15a50d2` (GREEN fixture).

**Total deviations:** 2 auto-fixed. **Impact:** Both corrections were necessary to keep the canonical proof required and the independent oracle correctly indexed; no scope was added.

## Verification and Evidence Scope

- Focused source consumer: `cmake --build build/check --target muhtari_session`; `ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error` — passed.
- Focused relocated install: `sh tests/installed-consumer/relocate-consumer.sh --muhtari-session` — passed; ordinary installed link required no sanitizer runtime, and checkout/build/staging paths were unavailable during the consumer run.
- Canonical `./scripts/check.sh` after the final implementation and documentation changes — passed: 21/21 CTests and `required_result_validation: required=24 passed=24`. It also reran the combined relocated save/restart route with the Muhtari session.
- Evidence is local to macOS 26.6.2 arm64, Apple Clang 21.0.0, CMake/CTest 4.4.3, and macOS SDK 26.5. Hosted CI, hardware, other platforms, sibling repositories, publication, and release were not exercised.
- No authentication gates, skipped checks, or implementation stubs were found. Phase requirements remain pending because Plans 05-02 and 05-03 still cover refused-load/boundary behavior and the default-off/example/documentation acceptance.

## User Setup Required

None.

## Next Phase Readiness

Plan 05-01 is complete. Plans 05-02 and 05-03 remain in Phase 5; the parent orchestrator should continue them sequentially. No Phase 6 work was started.

---
*Phase: 05-installed-muhtari-session*
*Completed: 2026-11-02*

## Self-Check: PASSED

The summary exists and all seven task/documentation commits listed above are ancestors of the current plan branch.
