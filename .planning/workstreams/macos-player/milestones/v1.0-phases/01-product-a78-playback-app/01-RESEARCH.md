# Phase 1: Product A78 Playback App - Research

**Researched:** 2026-11-12  
**Domain:** Native macOS AppKit application, CMake bundle packaging, installed-consumer testing  
**Confidence:** HIGH for the existing architecture and Apple bundle/distribution requirements; MEDIUM for the recommended source split, which should be confirmed while shaping the plan.

## User Constraints

### Locked Decisions

- “Promote the host implementation into a product-owned source/target so tests exercise the same production host code. Remove test-only result flags, fault injection and test progress logging from the shipped app. Do not ship the relocated-consumer harness as the product.” [VERIFIED: `.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md`]
- “The product app uses the native picker as its only content-entry path; it does not expose `--content` or another content-path command-line option.” [DECIDED: `.planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-CONTEXT.md`, D-02]
- “Bundle only the app and required project/upstream notices. The user supplies their own A78 files. Keep bounded content reads, recoverable error/retry and orderly close; never log or copy private game content.” [VERIFIED: `.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md`]
- “Do not duplicate the host or introduce a new framework, public API/ABI, mandatory runtime dependency, additional core or profile.” [VERIFIED: `.planning/workstreams/macos-player/ROADMAP.md`]
- “A local development bundle is allowed here; it is not a public release and must not be installed in `~/Applications`.” [VERIFIED: `.planning/workstreams/macos-player/ROADMAP.md`]

### the agent's Discretion

- Choose the production source/target layout and the test seam that preserves one implementation without retaining test launch controls in the product.
- Choose a test-only way to drive the shared picker/session path without adding an argument, environment variable or evidence-writing control to the product executable.

### Deferred Ideas (OUT OF SCOPE)

- “Persistent game saves, HSC/SaveKey, snapshots, additional profiles/cores, browser, hardware, other OS/architectures, broad retail-game compatibility and full-player/library features are out of scope.” [VERIFIED: `.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md`]
- “The archive form [is] from the narrow distribution need; a DMG or installer framework is not an accepted prerequisite.” [VERIFIED: `.planning/workstreams/macos-player/ROADMAP.md`]

## Project Constraints (from AGENTS.md)

- “Keep core semantics independent of device APIs, UI frameworks, account services and application configuration files.” Keep AppKit in the native host adapter, outside the SDK. [VERIFIED: `AGENTS.md`, Product and architecture]
- “Keep one canonical machine implementation per core with thin adapters where useful.” This phase reuses the selected Muhtari integration; it must not fork or patch core semantics into the UI. [VERIFIED: `AGENTS.md`, Product and architecture]
- “Specify ownership, guest time, lifetimes, errors, limits and side effects.” Preserve the documented serialized session owner, bounded caller-file handling and orderly stop path. [VERIFIED: `AGENTS.md`, Product and architecture]
- “Automate repeatable checks and use the same canonical commands locally and in CI.” Phase 1 should keep `./scripts/check.sh` as the canonical route and add app-target checks to that route. [VERIFIED: `AGENTS.md`, Quality and workflow]
- “Keep PII, credentials, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures.” Use generated diagnostic media only in tests; do not log user paths or bundle content. [VERIFIED: `AGENTS.md`, Quality and workflow]

## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| APP-02 | Shipped executable excludes test controls and content-path CLI. | Split product entry point from test driver; source-level, argument and bundle-level negative controls. |
| HOST-01 | Open caller-selected A78 through picker and selected profile; cancel remains idle; avoid copying/logging private content. | Keep content reader/session boundary shared and test it through the product-facing flow. |
| HOST-02 | Invalid inputs get bounded accessible feedback, exact cleanup and retry. | Preserve bounded reader and explicit retry state; keep failure-path tests around shared implementation. |
| INPUT-01 | Two documented keyboard layouts, focus-loss release, guest-boundary sampling. | Preserve AppKit input view and session boundary; test production input view plus session sampling. |
| VIDEO-01 | 320x242 aspect-preserving nearest-neighbor output with letterboxing and qualified palette language. | Reuse `LFDisplayAdapter` and production view; capture the actual attached view in a product-bundle smoke. |
| AUDIO-01 | Profile-valid PCM, accessible mute and orderly stop. | Reuse AVFAudio output/session; keep audio callback independent of guest calls and test orderly close. |
| LIFECYCLE-01 | Replacement, close, quit and failed load drain/release exactly once; no hung-core containment claim. | Preserve serialized session owner and explicit stop path; exercise lifecycle failures on the real app route. |
| DOC-01 | Accurate user guide, target and unsupported capabilities; no title claims. | Update native host guide and product-facing instructions from accepted scope and evidence. |

## Summary

The lowest-risk path is to extract the current host’s production UI/session components into a product-owned macOS host target and make both the app and focused tests link that same target. Keep the app entry point small and user-facing. Keep fault-injection, result-file, progress-file and forced-shutdown controls in a test-only driver or test supervisor; do not compile them into the product executable. The current host `main.m` combines AppKit product behavior and many test-only modes, so the seam should be introduced at the application-controller / test-driver boundary rather than by copying that file or creating a second host implementation. [VERIFIED: `tests/installed-macos-host/main.m:3010-3053`; `tests/installed-macos-host/LFHostSession.m:187-215`; `tests/installed-macos-host/CMakeLists.txt:123-165`]

Use a normal macOS `.app` bundle target (`MACOSX_BUNDLE`) with product-owned identifier, display name, short version and bundle version. Apple documents macOS bundle metadata at `Contents/Info.plist`, the executable under `Contents/MacOS/`, and resources under `Contents/Resources/`; CMake already creates the current app bundle, so no Xcode project or packaging framework is needed for local development. [CITED: https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle] [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:123-135`]

**Primary recommendation (refreshed after D-02):** Add a product-owned AppKit host source/target and a product app entry point; link existing host behavior into it and into tests. The product uses only the native picker for content selection; move the existing `--content` path, test CLI parsing, evidence output and fault controls to test-only code. Keep system frameworks and the existing LibFuturo/Muhtari targets as dependencies; add no runtime package.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| File picking, window, accessibility and key events | Browser / Client (native desktop UI) | — | AppKit owns window/UI/input event dispatch; it passes logical input and caller-selected paths to host components. |
| Bounded content read and session lifecycle | API / Backend (in-process host layer) | Database / Storage — | The host boundary validates bytes, owns the LibFuturo instance and controls open/advance/stop; no persistent store is in scope. |
| Raster conversion and presentation | Browser / Client (native desktop UI) | API / Backend (profile output) | The selected core/profile emits indexed pixels; host adapter converts and the AppKit view presents them. |
| PCM scheduling and device output | Browser / Client (native desktop UI) | API / Backend (PCM production) | The core/session produces bounded PCM; the AVFAudio output owns buffering, mute and device-path teardown. |
| App bundle and product metadata | CDN / Static (packaging analogue) | — | The macOS bundle is the installable static product artifact; CMake supplies its directory layout and properties. |

### System Architecture Diagram

```text
User launches the app and selects an A78 file in the native picker
  → Product AppKit window and picker
  → Shared bounded reader and Muhtari NTSC session
  → indexed raster → display adapter → production view
  → PCM samples → AVFAudio output
  → user sees frames / hears output path; errors return to idle for retry
```

The product app owns UI and presentation; the shared host owns validation, serialized guest work and resource lifecycle; the selected core stays linked in-process. A hung core call is not contained by this boundary. [VERIFIED: `docs/native-macos-host.md` Audio and Evidence and limits]

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| AppKit | macOS system framework | Window, file picker, keyboard and accessible controls | Already used by the host; no third-party UI dependency. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:118-145`; exact framework name: `find_library(APPKIT_FRAMEWORK AppKit REQUIRED)`] |
| Foundation | macOS system framework | Paths, data, errors and Objective-C runtime support | Existing host/session APIs use Foundation types. [VERIFIED: `tests/installed-macos-host/LFHost.h:1-15`] |
| AVFAudio | macOS system framework | PCM playback, mute mix and output shutdown | Existing audio path uses AVFAudio and preallocated buffers. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:118-145`; exact framework name: `find_library(AVFAUDIO_FRAMEWORK AVFAudio REQUIRED)`] |
| LibFuturo installed package + Muhtari profile | Existing pinned project/core artifacts | Selected A78 session | Reuse the installed-consumer route and selected profile; do not add cores or alter SDK API. [VERIFIED: `docs/native-macos-host.md` lines 1-4; exact profile name: “`muhtari-ntsc-v1` profile”] |
| CMake `MACOSX_BUNDLE` | Existing build system | Construct app bundle | Existing target already uses the native bundle target property. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:123-130`; exact declaration: `add_executable(installed_macos_host MACOSX_BUNDLE` and `MACOSX_BUNDLE_GUI_IDENTIFIER org.libfuturo.installed-host`] |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| QuartzCore / CoreGraphics | macOS system frameworks | Backing-layer presentation and pixel capture | Keep for the existing layer-backed display implementation and production-view evidence. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:118-145`] |
| UniformTypeIdentifiers | macOS system framework | Picker file type filtering | Keep the existing A78 picker convenience; filtering is not validation. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:118-145`; `docs/native-macos-host.md` lines 22-23] |
| CTest | CMake bundled test facility | Run focused host and native app checks | Keep existing canonical checks and add product-boundary tests where necessary. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:1-3,262-370`] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Shared production host target plus separate test driver | Duplicate the app source under a product directory | Rejected: two copies drift and tests can pass against code not shipped. |
| CMake macOS bundle target | New Xcode project or packaging tool | Rejected for this phase: current CMake already produces `.app`; another build system adds maintenance without adding required behavior. |
| AppKit / AVFAudio system frameworks | Cross-platform GUI/audio framework | Rejected: selected target is macOS arm64 only and existing behavior already uses native frameworks. |

**Installation:** No external package installation. Link existing project targets and Apple system frameworks only.

## Package Legitimacy Audit

No new external packages are recommended or required; therefore the package-legitimacy gate does not apply. Apple frameworks are SDK-provided system dependencies, not registry packages.

## Architecture Patterns

### Recommended Project Structure

```text
src/macos-host/                 # product-owned host UI/session implementation
  app-main.m                    # clean user-facing process entry
  LFHostSession.*               # existing shared session and lifecycle boundary
  LFContentReader.*             # bounded caller-file reader
  LFInputState.*                # physical/logical input mapping
  LFDisplayAdapter.*            # indexed-to-RGBA view data
  LFAudioOutput.*               # AVFAudio scheduling and mute
tests/installed-macos-host/     # test drivers, synthetic inputs, controls, supervisors
```

This is a placement recommendation, not a required exact naming contract. Preserve licensing/provenance notices with the source they cover and copy required notices into later distribution packaging. [VERIFIED: `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md`]

### Pattern 1: Shared implementation, isolated test controls

**What:** Build a product-owned host implementation target from the UI/session/content/input/display/audio sources. Link the product app and focused native tests to it. Keep test mode parsing and result reporting in test-only source/driver code. Prefer injectable clocks, allocators and observers already present in the test seams; do not add production command switches to reach those seams. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:187-215`; `tests/installed-macos-host/LFHostSessionTesting.h:1-18`]

**When to use:** When the same host behavior needs unit/integration testing but test launch switches must not ship.

**Example:**

```cmake
add_library(libfuturo_macos_host STATIC
  LFHostSession.m LFContentReader.m LFInputState.m LFDisplayAdapter.m
  LFAudioBufferPool.c LFAudioOutput.m)
add_executable(libfuturo_player MACOSX_BUNDLE app-main.m)
target_link_libraries(libfuturo_player PRIVATE libfuturo_macos_host)
add_executable(host_session_tests LFHostTests.m)
target_link_libraries(host_session_tests PRIVATE libfuturo_macos_host)
```

Illustrative only; retain exact existing framework and LibFuturo links and make test-only categories/definitions private to test targets. [CITED: https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle]

### Pattern 2: Product-bundle behavioral smoke with external observation

**What:** Launch the built product bundle and, when testing content selection end-to-end, drive its native picker with a generated diagnostic through a test-only panel provider or external UI action. Let a separate test supervisor own timeouts, process observation and cleanup. Observe presentation/audio/lifecycle through existing host checks or externally captured app state; do not have the product write test evidence to arbitrary paths.

**When to use:** Acceptance checks that must prove the actual app bundle, not only the shared library, behaves correctly.

**Code examples:** CMake’s `MACOSX_BUNDLE` creates the bundle and its configured metadata; Apple’s bundle layout places the executable and resources at the standard locations. [CITED: https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle]

### Anti-Patterns to Avoid

- **Keep all test behavior in product `main`:** the current entry parser carries fault paths, evidence/progress destinations and shutdown modes. Move those controls out of the product executable. [VERIFIED: `tests/installed-macos-host/main.m:3010-3049`]
- **Test a second copy:** duplicate source allows behavior to diverge from shipped app.
- **Make format filtering the validator:** `.a78` picker filtering is convenience; retain bounded reader checks after picker selection. The former content CLI remains test-harness-only. [VERIFIED: `docs/native-macos-host.md` lines 22-23; DECIDED: Phase 1 D-02]
- **Treat ad-hoc signing as distribution readiness:** Apple’s notarization guidance requires valid Developer ID signing and hardened runtime; actual release identity belongs to Phase 2. [CITED: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution]
- **Promote without required notices or include user media:** preserve palette/core/project notice materials and exclude A78 content from bundles/archives. [VERIFIED: `.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md`]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| macOS app bundle directory conventions | Custom bundle assembler | CMake `MACOSX_BUNDLE` and standard Apple bundle layout | Avoid mismatched `Info.plist`, executable and resource placement. |
| UI, file picker and accessibility | New cross-platform UI layer | AppKit already in use | Keeps the single-target surface small and maintains existing behavior. |
| Audio device scheduling | Custom device backend | Existing AVFAudio output path | The host has existing bounded buffer ownership and teardown logic. |
| A78 parser/format validation | UI-specific duplicate checks | Existing bounded reader and core load contract | Keeps validation at the host boundary after native picker selection. |

**Key insight:** The behavior is already substantial and tested; this phase’s engineering risk is the boundary between product code and test orchestration. Restructuring that boundary once is safer than cloning the current app or adding a general frontend framework.

## Common Pitfalls

### Test entry-point controls leak into the product

**What goes wrong:** Shipped binary accepts fault injection, writes evidence/progress files or supports forced-close modes.

**Why it happens:** The current `main.m` is both app entry and smoke-test controller.

**How to avoid:** Separate user-facing app entry from test-only driver. Add a static/source scan plus executable argument negative controls and inspect the product bundle contents.

**Warning signs:** Test result-path strings, test flags or `lf_test_*` symbols appear in product app sources/binary; product launch logs markers.

### Tests stop exercising the shipped host path

**What goes wrong:** Focused tests remain green while product app code is stale or wired differently.

**Why it happens:** Extraction copies files or test targets link old sources.

**How to avoid:** One production host target is the source of truth for both app and tests; retain an app-bundle smoke for wiring/presentation/audio/lifecycle.

**Warning signs:** Same-named session/view source remains in tests while app target uses another copy, or product target is excluded from canonical verification.

### Bundle succeeds locally but is not distributable

**What goes wrong:** A locally ad-hoc signed `.app` is described as suitable for external users.

**Why it happens:** Bundle construction is confused with Gatekeeper qualification.

**How to avoid:** Phase 1 proves local development bundle behavior only. Phase 2 separately checks Developer ID signing, hardened runtime, notarization, exact artifact identity and final bytes. [CITED: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution]

### User media or sensitive paths enter diagnostics

**What goes wrong:** Private content/path leaks through test progress, logs or generated packaging.

**Why it happens:** Test instrumentation is reused casually in product launch paths.

**How to avoid:** Keep evidence writing in external supervisors; log only sanitized state and never serialize input bytes/path. Use generated diagnostic content only in tests.

### Audio tests accidentally qualify a different layer

**What goes wrong:** Offline PCM checks are treated as proof of live device path, or device output is claimed audible.

**Why it happens:** Audio production, scheduling, OS output and physical audibility are conflated.

**How to avoid:** Keep audio generation and AVFAudio device-path checks separate; report exactly what the native output route observes. No human listening task is required for automated acceptance.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Test-owned `installed_macos_host.app` as only bundle | Product-owned bundle target sharing implementation with tests | This phase | App identity and launch are product concerns; test harness is not the product. |
| Ad-hoc bundle signing accepted as sufficient smoke packaging | Ad-hoc signing is local-only; external distribution requires the separately gated Developer ID/hardened-runtime/notarization route | Apple current distribution docs | Do not equate local bundle tests with public release readiness. [CITED: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution] |

**Deprecated/outdated:** No obsolete package/API is required by this phase. The existing test harness remains useful as a test driver, but not as the shipped app.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | A static Objective-C host library is an appropriate CMake extraction boundary for the current host components. | Architecture Patterns | If app entry/UI coupling prevents it, plan may need a thin shared object library or source grouping instead; no third-party framework should be needed. |
| A2 | Product smoke evidence can be collected externally or through existing test seams without adding product-only evidence flags. | Architecture Patterns | Could require a more explicit testability seam or app automation mechanism; avoid shipping controls. |
| A3 | Local developer tooling can construct and launch the macOS arm64 app bundle. | Environment Availability | If Xcode/SDK/CMake support differs, local build path must be adjusted before execution. |

## Resolved Questions and Remaining Experiment

- **Content entry:** Resolved by maintainer-selected context D-02: picker-only. Do not reintroduce the product `--content` option as a convenience or test shortcut. The selected URL enters the same bounded `LFContentReader` / `LFHostSession` flow.
- **Test observation:** Keep deterministic failure, session, view, audio and lifecycle evidence in test executables that compile the product-owned implementation with test-only seams. A separate bounded smoke launches the product bundle and checks its identity, visible window/picker, and clean shutdown. If the actual open-panel path must be driven end-to-end, use an external UI action or a test-only panel provider; never add test arguments or result/progress files to the product. The cheapest decisive experiment is to build the extracted controller with a test-only panel provider and confirm the shipped target has no provider-injection symbol or test-control strings.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS SDK / AppKit / AVFAudio | Native app build and host behavior | Not probed (research-only task; implementation environment assumed by selected macOS target) | — | None for native product acceptance; defer until phase execution. |
| CMake / CTest | App bundle and canonical test integration | Existing project build infrastructure | Project declares minimum CMake 3.25; runtime version not checked. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:1-3`; exact declaration: `cmake_minimum_required(VERSION 3.25)`] | Use existing canonical configured build if available. |

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest with standalone Objective-C/C control executables |
| Config file | `tests/installed-macos-host/CMakeLists.txt` |
| Quick run command | `./scripts/check-macos-player.sh --tests '<focused CTest regex>'` |
| Full suite command | `./scripts/check.sh` (same canonical command) |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| APP-02 | No test controls in shipped binary | bundle/source negative control | `./scripts/check-macos-player.sh --tests '^(product_bundle_boundary|product_bundle_boundary_controls|product_launch_smoke)$'` | Product-specific assertions planned |
| HOST-01/HOST-02 | Picker, bounded read, cancel/error/retry | unit + app smoke | `./scripts/check-macos-player.sh --tests '^(host_content|native_open_retry|product_picker_contract|product_picker_controls)$'` | Existing content/retry tests; product controls planned |
| INPUT-01 | Mapping, focus release, boundary sampling | unit/integration | `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|host_timing)$'` | Existing input/session tests |
| VIDEO-01 | Real view pixels and geometry | unit + app smoke | `./scripts/check-macos-player.sh --tests '^(host_display|native_window_smoke|product_launch_smoke)$'` | Existing view capture; bundle smoke planned |
| AUDIO-01 | PCM, mute and orderly output teardown | unit + app smoke | `./scripts/check-macos-player.sh --tests '^(host_audio|host_timing|product_picker_controls)$'` | Existing native output checks |
| LIFECYCLE-01 | Replace/close/quit/error cleanup | integration/app smoke | `./scripts/check-macos-player.sh --tests '^(host_timing|native_lifecycle|product_picker_controls)$'` | Existing lifecycle checks; picker controls planned |
| DOC-01 | User instructions and claims | documentation contract | `./scripts/check-macos-player.sh --docs` | Guide exists; product-specific contract planned |

### Sampling Rate

- **Per task:** smallest relevant CTest subset through `scripts/check-macos-player.sh`.
- **Per plan wave:** focused subset and process/window cleanup; no full canonical rerun for each dependent extraction.
- **Phase gate:** one full `./scripts/check.sh` after source and harness changes settle, plus product-owned bundle and documentation checks; release qualification remains Phase 2.

### Wave 0 Gaps

- [ ] Product app target and isolated product `main` do not exist yet.
- [ ] Product-bundle negative control proving absence of test flags/evidence code is required.
- [ ] Existing native smoke needs to launch/observe the product bundle while preserving test-only deterministic controls outside that bundle.

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | Local single-user app; no accounts or authentication in scope. |
| V3 Session Management | No | No network identity/session; host gameplay lifecycle is covered under LIFECYCLE-01. |
| V4 Access Control | Yes | Accept only user-selected picker URLs and pass them through the bounded reader; no content-path CLI or hidden library. |
| V5 Input Validation | Yes | Existing file type/extent/read checks and core profile validation; treat extension filter as UX only. |
| V6 Cryptography | No | No app-managed secrets, storage encryption or custom cryptography in scope. |

### Known Threat Patterns for Objective-C/AppKit + in-process C core

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Malformed or changing caller file | Tampering / DoS | Bounded descriptor-based read, exact extent checks, clear failed candidate once, recover to idle. |
| Private path or game bytes in logs/evidence | Information Disclosure | Keep test result/progress writing external; user-facing errors avoid content/path echo. |
| Test control surface in product app | Elevation of Privilege / Tampering | Compile test modes only in test targets; inspect product source/binary/bundle for controls. |
| Faulty trusted native core | DoS / Tampering | State explicitly that in-process core is trusted and not isolated; no false crash-containment or bounded-hang promise. |

## Sources

### Primary (HIGH confidence)

- `docs/native-macos-host.md` - current host interaction, bounded file path, controls, display, timing, audio and limits.
- `tests/installed-macos-host/CMakeLists.txt`, `main.m`, `LFHostSession.m`, `LFHostSessionTesting.h` - current target graph and product/test coupling.
- `.planning/workstreams/macos-player/milestones/{v1.0-MILESTONE-CONTEXT.md,v1.0-REQUIREMENTS.md,v1.0-ROADMAP.md}` - accepted decisions and requirements.

### Secondary (MEDIUM confidence)

- [Apple: Placing content in a bundle](https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle) - macOS bundle resource and executable paths.
- [Apple: Information Property List](https://developer.apple.com/documentation/bundleresources/information-property-list) - bundle metadata role and Info.plist location.
- [Apple: Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) - Developer ID, valid executable signatures and Hardened Runtime requirements for notarization.
- [Apple: Distributing software on macOS](https://developer.apple.com/macos/distribution) - outside-App-Store distribution and Gatekeeper overview.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - direct inspection of current CMake target/source and current host guide.
- Architecture: MEDIUM - existing app entry is highly coupled; extraction boundary is a reasoned implementation recommendation, not yet prototyped.
- Pitfalls: HIGH - tied to observed test switches, evidence output, signing and host constraints.

**Research date:** 2026-11-12  
**Valid until:** 2027-02-12 (Apple bundle conventions are stable; distribution requirements should be rechecked at Phase 2 release time.)
