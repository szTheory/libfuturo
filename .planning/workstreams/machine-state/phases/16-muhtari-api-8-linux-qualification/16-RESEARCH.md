---
phase: 16
slug: muhtari-api-8-linux-qualification
date: 2026-11-11
status: complete
---

# Phase 16: Muhtari API 8 Linux Qualification — Research

## Findings

### Platform declaration fix

`src/muhtari_adapter.c` calls `clock_gettime` while the project compiles as strict C17 (`CMAKE_C_EXTENSIONS OFF`). Linux system headers therefore need the POSIX feature level enabled before any include in this translation unit. The selected correction is Linux-only `_POSIX_C_SOURCE=200809L` at file scope, with a clear compile-time error for an already-defined value below the required level. Keep the existing monotonic clock path, strict C17 flags, public consumer definitions, and other translation units unchanged. `src/nesturbator_adapter.c` is the placement analogue; its macro is unconditional, so copy only the before-includes placement.

The glibc manual requires feature-test macros before system headers and defines the POSIX.1-2008 level at `200809L`; GCC documents ISO C17 separately from GNU dialect extensions. The temporary Docker prototype recorded in the machine-state knowledge note supports feasibility only; final reports must come from the current source and exact selected release.

### Version and route scoping

The current API 8 validation path binds Muhtari v0.11.1/source `d58f125…` and Darwin/arm64 in the probe, canonical checker, source/installed report producers, relocation helpers, package checks, CTest registrations, result validator, mutation controls, and profile documentation. These producers and the validator must move together to the selected v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` and accept only the two selected native tuples: Linux/x86_64 and macOS/arm64. API 7 remains on its existing default-off macOS route.

`cmake/MuhtariProbe.cmake` is also used by `LIBFUTURO_BUILD_WEB`. Browser packaging, its package tests and its documentation contracts independently bind Muhtari v0.11.1/source `d58f125…`. Keep the new native API 8 pin route-scoped; a global pin bump would change browser dependency identity outside this phase. Update only the native API 8 profile claims and validator expectations. The fixture protocol's older upstream version reference is provenance and should not be mass-updated.

### Consumer and evidence seams

Reuse the existing public A/B consumer, host-owned R2/R3 file transaction, literal replay oracle, refusal-preservation vector, process supervisors, and exact readback. The source consumer and relocated installed consumer must each produce a distinct report bound to the actual LibFuturo and Muhtari library bytes, consumer executable, target, release, profile, configuration, fixture, checkpoint, and required outcomes. Keep installed consumer builds outside the checkout and use moved-prefix-only package resolution; do not permit source/build-tree or ambient-package fallback.

The current source and installed scripts pass Apple architecture/sysroot arguments unconditionally and assert Darwin/arm64. Make platform-specific arguments conditional while preserving all moved-prefix, package-conflict, archive/config identity, path-exclusion and report-integrity checks. Update positive report fixtures and mutation controls in the same change so they still reject wrong identity, incomplete outcomes, skipped/cancelled/failed tests, missing or mutated artifacts, focused runs, and changed oracles. Do not retry a scenario or rewrite expected replay literals to match Linux output.

The browser Docker runner is a mechanics analogue only: it verifies an image platform and isolates the source mount, but its Emscripten report format does not qualify native API 8. Local Docker on the current Mac uses an ARM daemon to emulate Linux/x86_64; use it for fast iteration, label the architecture accurately, and keep the real hosted x64 run as distinct CI evidence.

### CI and product guidance

Add a dedicated single-job `.github/workflows` route that runs the no-filter `./scripts/check-muhtari-api8.sh` command on `ubuntu-24.04` for pull requests, `main` pushes, `merge_group` checks, and manual dispatch. Preserve pinned checkout, `contents: read`, and `persist-credentials: false`; do not mask skipped work, add conditional job gates, retries, caches, shards, or extra builds. Add its own structural contract and negative controls without changing the existing native/browser single-job workflow contracts. Keep the initial 20-minute timeout and inspect the first hosted queue/setup/build/test timings before any optimization.

Update `docs/muhtari-profile.md` and its scoped validator to state only v0.12.0/API 8 on Ubuntu 24.04 Linux/x86_64 and the separate macOS arm64 route, alongside the API 7/default-off regression and canonical command. Preserve orderly-restart, trusted in-process core, host-owned save/checkpoint, non-authentication, non-portability, and no crash/power-loss promise boundaries. The separate browser claim remains v0.11.1.

## Validation Architecture

- **Compile boundary:** Build the current API 8 adapter under unchanged strict C17 on Linux and macOS. The Linux build must see `clock_gettime` without a target-wide/public feature macro; incompatible predefinition must fail clearly. Confirm API 7/default-off behavior through the existing macOS canonical checker.
- **Source consumer boundary:** Run the complete API 8 source suite on Linux/x86_64 and macOS/arm64 at the exact v0.12.0 identity. Require the existing full public A/B journey, literal frame/video/audio/battery continuation, complete refusal state vector, and host-owned R3 commit/readback evidence.
- **Installed package boundary:** Independently configure/build/run the relocated consumer outside the source/build trees on both targets. Require actual moved-install libraries, executable and artifact digests and no fallback. Source and installed reports must match on run, target, core, fixture and oracle identity while remaining separate results.
- **Negative evidence boundary:** Exercise report mutation controls for missing, duplicate, stale, mismatched, wrong-target, wrong-oracle, failed/skipped/cancelled/timed-out, focused-only, and changed-artifact results. Structural workflow controls must reject missing/wrong triggers, runner, permissions, checkout pin, credential persistence, command, condition, retry, or success masking.
- **Recurring hosted boundary:** Execute the same no-filter canonical API 8 command on GitHub's Ubuntu 24.04 x64 runner. Bind the hosted result to the exact source commit. A Docker or structural-contract pass is not hosted CI evidence; CI-01 remains pending until the real hosted run passes.
- **Documentation boundary:** Run the scoped documentation contract and confirm native API 8 claims use v0.12.0/Linux and separate macOS evidence while browser claims retain v0.11.1.

## Primary references

- [glibc feature-test macros](https://sourceware.org/glibc/manual/latest/html_node/Feature-Test-Macros.html)
- [GCC C dialect options](https://gcc.gnu.org/onlinedocs/gcc/C-Dialect-Options.html)
- [Pinned Muhtari v0.12.0 CMake](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/CMakeLists.txt)
- [Pinned Muhtari runner clock](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/runner/clock.c)
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [GitHub merge queue required checks](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks)

## Evidence limits

This research used the active checkout and existing Docker feasibility record; it did not run product qualification or hosted CI. The current host's emulated Linux route cannot establish native x86_64 runner behavior. Existing macOS v0.11.1 results remain historical and do not qualify v0.12.0.
