---
phase: companion-packaging-and-installed-qualification
plan: "02"
subsystem: macos-player
tags: [PAL, moved-prefix, API-7-regression, packaging]
requires: [02-01]
provides:
  - A fresh PAL host build that resolves all API 8 package inputs from a staged moved prefix.
  - PAL product and host CTest evidence against the moved cached package.
  - API 7 product, control, display, audio, and lifecycle regression evidence.
affects: [02-03]
actuals:
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [fresh build-tree relocation, explicit imported-path confinement, direct API 7 rebuild without installer]
key-decisions:
  - "The moved-prefix result is cached-package product-host evidence; canonical API 8 source identity remains unqualified."
  - "The relocated scratch tree is removed after a passing run and retained on failure."
requirements-completed: [PAL-09, PAL-11]
coverage:
  - id: R1
    description: "A fresh PAL host build resolves package configs, imported archives, and public includes under a unique moved API 8 prefix, with package-registry and CMake environment lookup disabled and no reference to the original prefix."
    requirement: "PAL-09"
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player-pal.sh --relocated-tests '^(pal_product_bundle_boundary|pal_product_launch_smoke|host_pal_session|host_pal_timing|host_audio_pal|host_display|host_pal_controls|host_pal_view|native_lifecycle)$'; configure/link-path checks passed from relocated.2SQjBl3x; scratch removed on success."
        status: pass
    human_judgment: false
  - id: R2
    description: "The moved-prefix PAL product, generated diagnostics, independent output oracles, audio/input limits, and lifecycle checks pass."
    requirement: "PAL-09"
    verification:
      - kind: integration
        ref: "Moved-prefix CTest group: pal_product_bundle_boundary, pal_product_launch_smoke, host_pal_session, host_pal_timing, host_audio_pal, host_display, host_pal_controls, host_pal_view, native_lifecycle; 9/9 passed."
        status: pass
    human_judgment: false
  - id: R3
    description: "The unchanged API 7 product identity, controls, display, audio, and lifecycle regressions pass after rebuilding the existing API 7 host tree."
    requirement: "PAL-11"
    verification:
      - kind: integration
        ref: "cmake -S tests/installed-macos-host -B build/macos-player; explicit API 7 target build; ./scripts/check-macos-player.sh --tests '^(host_display|host_input|host_input_session|host_audio|product_bundle_boundary|product_bundle_boundary_controls|native_lifecycle)$'; 7/7 passed."
        status: pass
      - kind: contract
        ref: "./scripts/check-macos-player.sh --docs; product_documentation: result=pass."
        status: pass
    human_judgment: false
completed: 2026-11-19
status: complete
---

# Phase 2 Plan 02 Summary

**The PAL product host passes against a moved API 8 package, and the existing API 7 regression set remains green.**

## Accomplishments

- Added `--relocated-tests REGEX` to stage the existing API 8 installation into a unique ignored build directory and configure a separate PAL host against that exact location.
- Disabled CMake package registries and environment-path fallback for the moved build. The consumer configure checks constrain package configs, every imported archive location, and public include paths to the moved prefix; a fresh-build scan rejects references to the original prefix.
- Consolidated target building so the moved host is configured once and its test targets are built once. Successful runs remove only the unique relocation scratch; failures retain it for diagnosis.
- Kept output explicit that this is cached API 8 package evidence and that canonical API 8 qualification remains unrun.

## Verification

- Shell syntax, Python checker compilation, PAL documentation, and API 7 documentation checks passed before native builds.
- The moved-prefix API 8 PAL suite passed 9/9, including the signed bundle boundary and visible product launch smoke. The supervisor confirmed exact app termination. The fixture identity was 16,512 bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`.
- The direct API 7 configure and requested target build passed, followed by 7/7 regression CTests and the API 7 documentation check. The API 7 installer path was not invoked.
- The successful relocation scratch path `build/macos-player-pal/relocated.2SQjBl3x` was removed by the bounded cleanup trap.

The macOS native launch checks ran in the supported host context because Launch Services reports the signed app as corrupt inside the restricted shell sandbox. No app was installed to Applications, no hosted CI was dispatched, and the canonical Git-dependent API 8 source route remains unrun. No Git command or commit was used; planning and code changes remain preserved in the shared workspace.

## Next Plan

Continue Plan 02-03: add the focused PAL qualification path to the recurring native workflow and protect it with a strict local workflow contract.

---
*Phase: 2 — Companion Packaging and Installed Qualification*
*Plan: 02*
*Completed: 2026-11-19*
