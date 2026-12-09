# Phase 2 Research: Companion Packaging and Installed Qualification

**Date:** 2026-11-19  
**Scope:** Phase 2, PAL-01 and PAL-09 through PAL-12. Research used the accepted milestone context, current code, local test/timing records, and official platform/workflow documentation. No Git-dependent script, build, hosted run, app install, or sibling-repository operation was performed.

## Recommendation

Keep the existing API 7 app as-is and add a second macOS product identity for the PAL profile. Reuse the profile-driven host and its existing PAL test seams, but make the PAL bundle boundary, installed package resolution, notice/content inventory, and CI integration profile-aware. Add an explicit host qualification path that consumes a relocated API 8 install and the generated PAL fixture; keep the canonical API 8 source/relocation qualification a separate prerequisite. The current cached prefix supports local PAL work but cannot replace independent source identity evidence.

Prefer `LibFuturo PAL.app` with a distinct identifier such as `org.libfuturo.player.pal`, preserving API 7's existing `LibFuturo` display name, `org.libfuturo.player` identifier, `libfuturo_player.app` path, and `libfuturo_player` executable. Confirm the exact executable and CMake target naming against existing conventions when planning; the requirement is separation and traceability, not a particular marketing string.

### Bundle output naming decision

- CMake documents `OUTPUT_NAME` as the base name for executable output, while `MACOSX_BUNDLE_BUNDLE_NAME` sets only `CFBundleName` ([`OUTPUT_NAME`](https://cmake.org/cmake/help/latest/prop_tgt/OUTPUT_NAME.html), [`MACOSX_BUNDLE_BUNDLE_NAME`](https://cmake.org/cmake/help/latest/prop_tgt/MACOSX_BUNDLE_BUNDLE_NAME.html)). A local macOS CMake build confirmed that setting `OUTPUT_NAME` names both the `.app` directory and embedded executable.
- Keep the logical PAL build target `libfuturo_pal_player`, and set its output name to `LibFuturo PAL`. This produces `LibFuturo PAL.app` with `CFBundleExecutable=LibFuturo PAL` and avoids post-build renames, duplicate binary aliases, or a custom bundle assembly path. Leave the API 7 output name unset so its existing `libfuturo_player.app` and `libfuturo_player` executable remain unchanged.
- Verify the exact bundle directory, plist fields, executable file, final signature, and launch path through the existing bundle-boundary and supervisor tests.

## Current seams and gaps

### Product identity and bundle checks

- Both `src/macos-host/CMakeLists.txt` and the installed-host test configuration currently produce `LibFuturo` with bundle identifier `org.libfuturo.player`. The PAL profile selection changes the linked API/profile but does not yet produce a distinct PAL app identity.
- The product-boundary checker currently hard-codes the API 7 product name, identifier, and executable. Make its contract profile-aware or add a narrowly scoped PAL check while keeping the API 7 assertions unchanged.
- Existing CMake already has a resource-copy seam for palette notices. Reuse `src/macos-host/MUHTARI-PALETTE-NOTICES.md`; verify the PAL bundle includes required notices and contains no game content. The current PAL `--docs` check verifies prose but does not prove bundle identity, notice placement, or content absence.
- Apple documents that `CFBundleIdentifier` uniquely identifies an app for the OS and Launch Services. Its bundle-content guide identifies the expected locations for the Info.plist, executable, and resources. These support checking a distinct identity and final bundle inventory; they do not choose LibFuturo's identifier or establish release readiness.

### Installed package and consumer proof

- `scripts/check-macos-player-pal.sh` verifies the existing API 8 cache/prefix metadata (Muhtari 0.12.0 and the pinned revision), disables fetching, generates a 16,512-byte fixture, and builds the PAL host tests against `build/muhtari-api8-prefix`.
- `tests/installed-macos-host/CMakeLists.txt` already constrains package discovery to `EXPECTED_INSTALL_PREFIX`, rejects ambient redirects, checks the API revision, and records resolved package paths. This is a strong installed-consumer seam.
- The current PAL host script passes the ordinary local prefix. Its status output may show installed package files copied into the host test bundle, but it does not prove the canonical moved-prefix route or exact source identity.
- The API 8 PAL fixture consumer and oracle already test profile metadata, repeated output, input, refusal and load-error behavior with literal expected output. The Phase 2 product-host layer should reuse these oracles and focus on the actual PAL app, full raster, lifecycle, bundle identity, and package lookup rather than duplicate core assertions.
- A moved API 8 install can be used for local product-host verification without Git: stage the existing pinned package to a fresh temporary prefix, remove or make the original prefix unavailable to the host test, and require every imported config/archive/header and runtime library to resolve under the moved prefix. This proves product-host relocation behavior for that cached package; it still does not independently prove how the package source was obtained.
- The canonical `scripts/check-muhtari-api8.sh` remains prohibited in this session because its qualification route invokes Git. It includes the exact-source and relocated-consumer proof that the PAL-local package staging cannot replace.

### Native CI and iteration cost

- `.github/workflows/native.yml` has a single `macos-15` job, 20-minute job timeout, and `contents: read`; it runs canonical project checks and then the API 7 player build/product checks. `.github/workflows/muhtari-api8-linux.yml` is a separate Ubuntu job for canonical API 8 qualification.
- The Linux job cannot provide a macOS arm64 library package to the native host job. If the native workflow needs an API 8 host dependency, build/install the required API 8 package on macOS in that job without rerunning the full core qualification suite. Reusing the Linux binary or assuming cross-platform artifact compatibility would be incorrect.
- Same-repository reusable GitHub workflows can run from the caller's commit, and workflow artifacts transfer files between jobs in the same run. Neither fact makes the Linux API 8 binary usable on macOS; any transfer would need an explicit same-run artifact identity and platform check.
- GitHub `workflow_dispatch` requires the workflow on the default branch and targets a branch or tag. Keep the current exact tested-source, authorized-ref, and selected-workflow check. This research did not establish that a matching ref exists, so no hosted run is authorized by these facts alone.
- Local PAL CTest timings observed in the build records were: session 0.04 s, timing 0.12 s, controls 0.08 s, display 0.08 s, audio 0.21 s, visible PAL app 7.09 s, and native lifecycle 1.72 s. A separate local API 8 run recorded 17 tests in 65.49 s, including 8.22 s for the relocated consumer and roughly 15.5 s each for supervisor and result controls. These are local timings, not hosted CI measurements.
- The evidence supports keeping frequent PAL iteration focused on the small PAL host subset and avoiding a duplicate full API 8 qualification run in the macOS host lane. It does not show a hosted bottleneck or justify caching, sharding, or concurrency changes. Capture workflow timing on a qualifying future run before making further speed claims.
- Put cheap shell syntax, documentation/content-contract, and workflow-structure checks before native UI/audio suites. Keep AVFAudio and app launch tests in the supported macOS context; the in-sandbox AVFAudio component factory failure occurs before assertions, while the same bounded PAL suite passes outside the restricted sandbox.

## Security, product, and design considerations

- Preserve least-privilege workflow permissions; the current native job uses read-only repository contents. No signing or release permission is needed for local qualification.
- Keep bundle identity and dependency identity separate from the app label: test the actual Info.plist identifier, executable, linked API revision, and resolved package paths.
- Do not introduce an additional workflow abstraction or dependency unless a concrete reuse benefit offsets its maintenance cost. A small shell/CMake seam is preferred if it reuses existing canonical package metadata and no test or claim is weakened.
- Preserve the trusted in-process core boundary. Installed-package path restrictions and a moved prefix are qualification techniques, not a sandbox or crash-containment guarantee.
- The existing product help already limits palette, hardware/game, Button 2, Reset, media, save, and snapshot claims. Keep it aligned with the bundle's actual capabilities.

## Suggested plan slices

1. **Distinct PAL product bundle:** profile-specific product name, bundle identifier, executable/target, and notice resources; extend bundle-boundary checks to prove the PAL identity and no bundled content; preserve API 7 identity and checks.
2. **Relocated installed PAL host qualification:** stage the pinned API 8 install under a fresh prefix, prevent original-prefix fallback, build and exercise the PAL product host with generated diagnostics and independent oracles, and keep canonical source identity explicitly separate.
3. **Native CI route and timing contract:** set up only the macOS API 8 host dependency needed by PAL, run cheap checks before focused PAL host tests, retain existing API 7 checks and separate canonical API 8 qualification, and enforce exact-source/ref/workflow dispatch rules. Measure hosted timing only after a valid matching ref exists.

These slices should remain small and dependency-ordered. The plan checker should decide whether bundle packaging and installed qualification can share a plan without obscuring the source/relocation gate.

## Validation Architecture

### Fast feedback before native tests

- Run `bash -n` on changed shell entry points, then the PAL and API 7 documentation contracts. Add a static bundle/workflow contract check that uses existing project tooling and no new dependency.
- Configure the PAL host against one explicit moved API 8 prefix and verify the CMake cache/imported locations before compiling. Keep the original prefix unavailable to the installed consumer during the relocation proof so a fallback cannot make the test pass.
- Build only changed PAL host/app targets. Run focused product-boundary and relocated-host CTests before the full PAL host group; run app/audio tests in the supported macOS context and confirm exact app termination.

### Behavior and negative controls

- Verify bundle `CFBundleIdentifier`, display name, executable, API revision, notice resource, and content-free inventory from the built `.app`, not only from CMake cache strings.
- Exercise PAL host output with the existing generated diagnostic and literal oracle; retain the 320×292/final-row, cadence, 962/963 audio, input-mask, failure, replacement, and close/quit assertions from Phase 1.
- Add negative controls for wrong API revision, wrong PAL bundle identity, a missing required notice, accidental game content, and package lookup outside the moved prefix where each fits the existing test seam.
- Run the API 7 product identity/control/display/audio checks unchanged after shared packaging changes.
- Run the recurring native workflow only on a future exact source/ref/workflow match. This plan can validate local scripts and workflow structure, but it must not report hosted execution without a matching run identity.

### Evidence boundaries

- The local moved-prefix PAL host test can establish that the app consumes an installed API 8 package after relocation. It cannot establish that the cache came from the exact canonical source.
- The canonical API 8 source/relocation route remains unrun under the active no-Git boundary. The API 8 hosted workflow remains separate; hosted timing and source/ref evidence are not currently available.
- Keep product-host, canonical core, API 7 regression, and hosted workflow results separately labeled. Do not use a source-only CTest pass as a substitute for the built-app or installed-package proof.

## Official primary sources

Accessed 2026-11-19; pages did not expose publication dates.

- [Apple: `CFBundleIdentifier`](https://developer.apple.com/documentation/BundleResources/Information-Property-List/CFBundleIdentifier) — bundle identifier uniquely identifies the app to system services; does not prescribe the project's exact identifier.
- [Apple: Placing content in a bundle](https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle) — documents expected locations for bundle metadata, executable, and resources; does not define LibFuturo's notice obligations.
- [Apple: `NSWorkspace.OpenConfiguration.arguments`](https://developer.apple.com/documentation/appkit/nsworkspace/openconfiguration/arguments) — launch arguments can be ignored for sandboxed callers; supports running the existing argument-driven smoke harness in the documented macOS test context, without generalizing to every launch method.
- [GitHub: `workflow_dispatch`](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch) — workflow must exist on the default branch and dispatch targets a branch or tag; does not prove a matching authorized ref exists.
- [GitHub: Reusing workflows](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows) and [workflow artifacts](https://docs.github.com/en/actions/concepts/workflows-and-actions/workflow-artifacts) — same-repository reusable workflow/version and same-run artifact transfer options; do not make Linux-built binaries portable to macOS.
- [GitHub: Secure use](https://docs.github.com/en/actions/reference/security/secure-use) and [workflow permissions](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#permissions) — least-privilege token permissions; no release permissions are needed for this local qualification phase.

---

*Researcher: GSD Phase 2 research, synthesized from the delegated codebase seam and official-platform reviews after the primary researcher failed to produce its artifact within the bounded handoff.*
