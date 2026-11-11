---
phase: muhtari-api-8-linux-qualification
plan: "01"
subsystem: build-and-testing
tags: [cmake, c17, muhtari, api8, linux, darwin]

requires:
  - phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
    provides: Existing public API 8 profile, generated fixture, literal replay oracle, and source A/B consumer route.
provides:
  - Native API 8 v0.12.0 pin while preserving browser API 8 v0.11.1 and API 7 v0.10.0 pins.
  - Linux-only private POSIX feature declaration and executable route/architecture contract.
  - Source checker support for Darwin/arm64 and Linux/x86_64 with target-verified metadata.
affects: [16-02, 16-03, 16-04, muhtari-api8]

actuals:
  tokens: 7662
  tasks: 2
  commits: 5

tech-stack:
  added: []
  patterns: ["Linux-only feature-test macro before headers", "Verify native executable target before reporting", "Keep native and browser core pins route-scoped"]

key-files:
  created:
    - tests/muhtari_native_route_contract.cmake
  modified:
    - CMakeLists.txt
    - cmake/MuhtariProbe.cmake
    - src/muhtari_adapter.c
    - tests/installed-consumer/muhtari_snapshot.c
    - scripts/check-muhtari-api8.sh

key-decisions:
  - "Native API 8 uses Muhtari v0.12.0; browser API 8 remains on v0.11.1 and API 7 remains on v0.10.0."
  - "Linux source builds keep strict C17 and define _POSIX_C_SOURCE=200809L privately before system headers."
  - "Qualification metadata must match the actual consumer executable architecture; cross-toolchain and emulator configurations are rejected."

patterns-established:
  - "Use the final consumer binary to verify the selected native tuple before producing route evidence."
  - "Keep Linux and Darwin build flags and hashing tools platform-specific while retaining one canonical checker."

requirements-completed: []
coverage:
  - id: D1
    description: Native/web/API 7 Muhtari route selection and wrong-pin mutations are checked by the production-selector contract.
    requirement: PORT-01
    verification:
      - kind: integration
        ref: "cmake -DPROJECT_ROOT=. -DBUILD_DIR=build/muhtari-api8 -P tests/muhtari_native_route_contract.cmake"
        status: pass
    human_judgment: false
  - id: D2
    description: The Linux feature declaration stays private and before headers; supported and incompatible POSIX levels are compiled, and the public consumer binary is checked as ELF64 x86_64 (or Mach-O arm64 on Darwin).
    requirement: PORT-01
    verification:
      - kind: integration
        ref: "Ubuntu 24.04 linux/amd64 emulation: native route contract; Linux syntax controls=pass and consumer ELF target verified"
        status: pass
      - kind: integration
        ref: "Darwin/arm64 native route contract; target architecture inspection passed; Linux syntax controls deferred on this host"
        status: pass
    human_judgment: false
  - id: D3
    description: The exact API 8 source consumer builds and exercises the profile plus fresh-process literal/refusal route on both selected targets.
    requirement: SNAP-23
    verification:
      - kind: integration
        ref: "ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_profile$' --output-on-failure --no-tests=error (Darwin/arm64)"
        status: pass
      - kind: e2e
        ref: "./scripts/check-muhtari-api8.sh --focus fresh-process (Darwin/arm64): 2/2 passed"
        status: pass
      - kind: e2e
        ref: "Ubuntu 24.04 linux/amd64 emulation: ./scripts/check-muhtari-api8.sh --focus fresh-process; 2/2 passed"
        status: pass
    human_judgment: false

duration: 38min
completed: 2026-11-11
status: complete
---

# Phase 16: Muhtari API 8 Linux Qualification — Plan 01 Summary

**The native API 8 source route now selects v0.12.0 and verifies the built consumer's actual target before emitting target-bound evidence.**

## Performance

- **Duration:** About 38 minutes
- **Started:** 2026-11-11T12:27Z
- **Completed:** 2026-11-11T13:05Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Scoped the Muhtari v0.12.0/API 8 pin to native builds while preserving browser v0.11.1 and API 7 v0.10.0 identities.
- Added a Linux-only `_POSIX_C_SOURCE=200809L` declaration before includes, with an explicit error for incompatible prior values.
- Extended the canonical source checker to the two selected native tuples. It rejects cross-toolchain/emulator settings, verifies the consumer as ELF64 x86_64 or Mach-O arm64, and reports the verified target.
- Added a required route contract for selector mutations, POSIX visibility, strict C17, and actual binary target inspection.

## Task Commits

1. **Task 1: Prove the strict-C17 native build and public profile path** — `6f78423` (contract-first red), `5e404c5` (native route and feature guard)
2. **Task 2: Run the existing source A/B route on both selected native tuples** — `c96684a` (portable source checker)
3. **Review correction:** `5b37dac` (verify actual native binary target and report target); `1552caa` (preflight required file utilities)

## Decisions Made

- Cross-target and emulator builds cannot qualify this native route, even if tests can run under an emulator.
- Linux emulation is useful for early feedback but does not establish hosted x86_64 qualification.
- No dependency, public API, ABI, state-format, snapshot semantic, or browser-runtime change was introduced.

## Verification Evidence

- The route contract passed on Darwin/arm64. Its output correctly reports that Linux syntax controls are deferred on Darwin.
- The source profile test passed on Darwin/arm64.
- The focused fresh-process source route passed 2/2 on Darwin/arm64.
- Ubuntu 24.04 `linux/amd64` emulation passed the focused fresh-process source route 2/2 and the route contract, including Linux POSIX positive/negative syntax controls and actual ELF64 x86_64 inspection. The Docker daemon is ARM/aarch64, so this remains emulated evidence.
- A deliberate nonempty `CMAKE_CROSSCOMPILING_EMULATOR=/bin/true` cache mutation was rejected before build or tests.
- `bash -n`, `git diff --check`, and the route contract passed after the review correction.
- The standard GSD code review was rerun after the correction and closed with zero open findings; see [16-REVIEW.md](./16-REVIEW.md).

Focused commands sample the source route. The no-argument full source/installed acceptance, native hosted x86_64 run, and API 7 regression have not run in this plan. The emulated Linux pass is not a portability or release claim.

## Deviations and Issues

- The initial route contract compared a relative `PROJECT_ROOT=.` with absolute compile-database paths. Normalizing the root fixed the test harness; the product build had passed.
- Code review found that host `uname` alone could mislabel a cross-compiled consumer as x86_64. The checker now rejects explicit cross/emulator configuration and checks the produced binary architecture; the contract inspects the actual executable on both operating systems.
- Review also noted missing preflight checks for `dirname` and `mv`; both are now included in the required utility list.

## Next Phase Readiness

Plan 01 is complete. Plan 02 can extend the relocated installed consumer and paired evidence validator; it must apply the same actual-binary target check to the installed executable. Plan 03 can proceed independently with the dedicated Linux workflow and scoped documentation. Full source/installed acceptance and hosted CI remain with Plan 04.

No user-run UAT is needed. The focused local checks do not replace the required hosted x86_64 run.

---
*Phase: muhtari-api-8-linux-qualification — Plan 01*
*Completed: 2026-11-11*
