---
phase: 01-muhtari-emscripten-package-and-consumer
plan: "02"
subsystem: build
tags: [emscripten, chromium, browser-package, consumer, cdp]

requires:
  - BUILD-01
provides:
  - Relocated public C consumer linked to final JavaScript and WebAssembly outputs.
  - Dependency-free Node CDP browser route for one pinned Chrome for Testing build.
affects: [browser-host-phase-01-verification, browser-host-phase-02]

actuals:
  tokens: 12781
  tasks: 2
  commits: 6
plan_head_before: 63752443c617062c1a10601946bd3495b7b3a938
plan_head_after: a28cccd03bc47e0b066aca668c99e00a6b45d85a

tech-stack:
  added: [Google Chrome for Testing Headless Shell 157.0.8103.50, Node built-in CDP harness]
  patterns:
    - Relocate installed package and copied consumer outside the checkout before configure and link.
    - Serve only moved final JavaScript/WebAssembly over loopback and verify response digests in browser.
    - Record exact browser, SDK, core, profile, fixture and artifact identities in local JSON evidence.

key-files:
  created:
    - tests/web-consumer/CMakeLists.txt
    - tests/web-consumer/consumer.c
    - tests/web-consumer/consumer.html
    - tests/browser/cdp.mjs
  modified:
    - scripts/check-browser-package.sh

key-decisions:
  - "Use the official Chrome for Testing Headless Shell archive at version 157.0.8103.50 with its verified SHA-256; retain Node built-ins and add no project dependency."
  - "Keep browser proof scoped to the moved public consumer, exact profile identity and refusal-before-content checks; do not claim game loading or Phase 2 host behavior."
  - "Run native audio qualification with host AudioToolbox visibility when the restricted sandbox hides components; do not weaken the required tests."

requirements-completed:
  - BUILD-02
  - BUILD-03

coverage:
  - id: D5
    description: A separate public-header-only C consumer configures and links the relocated web package, creates/destroys the exact-profile instance, and refuses a mismatch before content access.
    requirement: BUILD-02
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh (build/browser-package/20261109T223611Z-73774/evidence/consumer-report.json; source=a28cccd03bc47e0b066aca668c99e00a6b45d85a; target=libfuturo::web; relocated package=pass; positive and mismatch cases=pass)
        status: pass
    human_judgment: false
  - id: D6
    description: Final JavaScript/WebAssembly execute in the exact pinned Chrome for Testing build over loopback HTTP, and server/browser digests and both public identity scenarios pass.
    requirement: BUILD-03
    verification:
      - kind: integration
        ref: scripts/check-browser-package.sh (build/browser-package/20261109T223611Z-73774/evidence/browser-report.json and compile-route.log; Chrome for Testing Headless Shell 157.0.8103.50; Linux/amd64; JS/Wasm digest checks=pass; browser scenarios=pass)
        status: pass
    human_judgment: false
  - id: D7
    description: Existing native default/API 7 behavior and installed consumer routes remain green after the browser package work.
    requirement: BUILD-02
    verification:
      - kind: regression
        ref: ./scripts/check.sh (build/check/ctest-output.log; 40/40 CTests; build/check/required-results.tsv; 51/51 required results; build/check/verification-identity.txt; source=a28cccd03bc47e0b066aca668c99e00a6b45d85a)
        status: pass
    human_judgment: false

duration: 60min
completed: 2026-11-09
status: complete
---

# Phase 01 Plan 02: Relocated Browser Consumer and Pinned Chromium Summary

**Outcome:** The relocated LibFuturo web package now builds a public C consumer into JavaScript/WebAssembly and executes its positive and mismatch identity cases in a checksum-pinned Chrome for Testing browser.

## Accomplishments

- Added a standalone C consumer and HTML shell that use only the public LibFuturo header and exported `libfuturo::web` target. The positive case verifies the exact Muhtari profile/build/configuration and unconditionally creates and destroys an instance. The negative case refuses a deliberate identity mismatch before any content access or `lf_load` call.
- Extended `scripts/check-browser-package.sh` with a consumer-only mode and the complete package-to-browser route. The consumer source is copied outside the checkout, configured only from the moved install prefix, and emits final `.js` and `.wasm` artifacts with recorded toolchain and link settings.
- Added a small Node built-in CDP runner. It serves only relocated artifacts over loopback HTTP, checks MIME types and SHA-256 values, uses a fresh browser profile and bounded timeouts, and reports browser/network/console errors and both identity results.
- Pinned the official Chrome for Testing Headless Shell Stable archive to version `157.0.8103.50`, revision `1717349`, SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`. It ran in the same `linux/amd64` Emscripten SDK container and network namespace, using x86_64 emulation on the local ARM64 Docker daemon.
- Preserved browser-only evidence at `build/browser-package/20261109T223611Z-73774/evidence/`. The report binds source commit `a28cccd03bc47e0b066aca668c99e00a6b45d85a`, Muhtari v0.11.1/API 8 revision `d58f125297c4d63a7a8108112a5eafff6f53a76a`, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, SDK digest, generated fixture metadata, package/archive hashes, browser archive, and final JavaScript/WebAssembly hashes. The positive and mismatch results both pass; fixture content was not read or loaded.

## Task Commits

1. `0bf6720` — Link the relocated public browser consumer.
2. `6433c24` — Resolve the exact relocated web package.
3. `a85679a` — Validate package digest lengths portably.
4. `2ee227f` — Run the relocated consumer in a pinned browser.
5. `9535fb5` — Import the CDP browser process launcher.
6. `a28cccd` — Allow loopback requests in the browser route.

## Checks

- `scripts/check-browser-package.sh --consumer-only` passed for source `a85679a55bc8104b71bb61093ab92ccbf29492dc`; its JSON report records the public target, exact core/profile identity and generated JavaScript/WebAssembly. The final full route below re-ran and exercised both scenarios after all harness changes.
- `scripts/check-browser-package.sh` passed for source `a28cccd03bc47e0b066aca668c99e00a6b45d85a`. The final browser report is `browser-pass`; exact served JS/Wasm digests match, both scenarios pass, and the recorded browser execution took 2.1 seconds (setup plus browser route output recorded 42 seconds).
- The first restricted `./scripts/check.sh` run failed because the sandbox hid registered AudioToolbox components; the related process-tree test's deliberate two-second host timeout also expired. A read-only host-access registry probe found 134 components, consistent with the documented environment limitation. The unchanged `./scripts/check.sh` then passed with host component access: 40/40 CTests in 220.98 seconds and 51/51 required results, including installed host and relocated consumer routes. No host code or test requirements were changed.
- No hosted CI job was added or run; Phase 3 owns the canonical Linux CI route. No human-only Phase 1 validation remains. The hosted-current-profile result is explicitly unsupported on this local Darwin/arm64 run.

## Deviations from Plan

1. **[Rule 3 - Blocking issue] Resolve the relocated package config explicitly.** The first consumer configure did not select the exact exported web package. The runner now points CMake at the moved `libfuturo_web` config and validates its identity before linking. **Files:** `scripts/check-browser-package.sh`. **Commit:** `6433c24`.
2. **[Rule 1 - Bug] Make digest-length validation portable in CMake.** The initial regex did not match as intended with the available CMake engine. The check was corrected and the consumer-only route passed. **Files:** `scripts/check-browser-package.sh`. **Commit:** `a85679a`.
3. **[Rule 3 - Blocking issue] Complete CDP launch and loopback handling.** The first browser attempt exposed a missing Node process launcher import; the next exposed a resolver rule that captured numeric loopback. Both were corrected while preserving strict loopback/CSP checks, and the final canonical browser route passed. **Files:** `tests/browser/cdp.mjs`, `scripts/check-browser-package.sh`. **Commits:** `9535fb5`, `a28cccd`.

## Scope Limits

This qualifies one released Muhtari v0.11.1/API 8 profile, one generated fixture identity, one pinned Chrome for Testing build, and Linux/amd64 execution under local emulation. It does not qualify file loading, guest play, physical audio, Phase 2 host behavior, other browsers/operating systems, broad WebAssembly portability, hosted CI, or a release.

## GSD Closeout Warnings

GSD phase closeout completed with two advisory warnings: the phase Nyquist validation artifact remains `draft`, and a separate `SECURITY.md` audit artifact was not created. The plan's required browser/native checks and phase requirements passed; these formal audit records remain absent for the orchestrator to account for.

## Self-Check: PASSED

- The summary and phase verification files exist.
- All six task commits are ancestors of the current plan head.
- The final browser report and native verification outputs referenced above exist in the ignored build evidence directory.
