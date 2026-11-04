# Stack Research

**Domain:** Released native emulator-core package consumed by an installed SDK and host
**Researched:** 2026-11-03
**Confidence:** MEDIUM

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| Existing libfuturo C SDK | C17, as configured by this checkout | Public core/host contract and adapter | Keeps the proof at the accepted `lf_*` consumer boundary. No API expansion is justified before the released profile is inspected. |
| Existing CMake and CTest route | Current project configuration | Package acquisition, relocated installation and required result aggregation | Reuses the canonical build and installed-consumer machinery already present in the project. |
| Nesturbator released library artifact | Exact release remains gated | The NES machine implementation | Use the immutable package and receipt selected by the hard entry gate. Do not substitute the current source checkout or an unreleased candidate. |
| Existing macOS host stack | Objective-C, AppKit, QuartzCore and AVFAudio | One native host for the selected target | Reuses the v1.2 host boundary. Retain only generic lifecycle and content handling; Muhtari format, cadence and audio assumptions do not transfer. |

### Supporting Libraries

No new third-party library is indicated. Use the receipt's package and profile metadata, the existing public libfuturo API, and an independent scenario oracle. The package archive format, exported CMake targets and exact profile schema are not established by this research and must be read from the accepted receipt before implementation.

### Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| Consume an exact released package | FetchContent from a pinned source commit | Source fetching remains useful for earlier in-tree development, but it cannot prove the released-package route selected for v1.3. |
| Keep the existing C/Objective-C host boundary | Introduce a new UI or runtime framework | Only if the selected target cannot meet the accepted host boundary with the current platform stack. No such need is evidenced. |
| Use the receipt's licensed scenario and terms | Reuse existing generated NROM diagnostics | Generated diagnostics are useful for harness controls, but they do not prove licensed gameplay or establish the selected release's use rights. |

## What Not to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| The sibling working tree or an unreleased candidate as the qualified dependency | It does not prove the released artifact, profile or build identity. | The exact release receipt and package digest. |
| A broad plugin loader or crash-isolation layer | It changes the accepted in-process trust model and is unrelated to one released profile. | The existing linked trusted-core deployment. |
| Muhtari's NTSC timing or INDEX8 output values | Those values belong to `muhtari-ntsc-v1` and the current v1.2 host. | The values declared by the accepted Nesturbator profile. |

## Version Compatibility

The official GitHub release API reported v0.1.12 as the latest Nesturbator release during this research. It is marked immutable and lists platform-specific library and runner archives with SHA-256 digests; its `target_commitish` is the existing libfuturo source pin `2338608ab184f040620a30d17756f5e06a42d4e3`. This is a useful identity baseline, not proof that the archive contains the newer candidate's profile/scenario receipt or the build provenance required by the v1.3 gate. The archive contents were not downloaded or executed.

The current libfuturo Nesturbator adapter declares `nesturbator-ntsc-v1`, reports source revision as its build ID, and sets frame-rate numerator and denominator to zero. These facts describe the checked-in adapter, not a promise that the released candidate keeps those fields. The next integration must derive every profile assumption from its accepted receipt.

## Sources

- [Official latest-release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest) — release tag, immutability, asset names/digests and target_commitish; accessed 2026-11-03. No workflow run status was queried.
- `cmake/NesturbatorProbe.cmake` — current exact-source acquisition and source identity checks.
- `src/nesturbator_adapter.c` and `docs/nesturbator-profile.md` — current profile fields, output formats and timing limits.
- `tests/installed-consumer/CMakeLists.txt` and `tests/installed-consumer/relocate-consumer.sh` — existing package-location and relocation patterns.
- `tests/installed-macos-host/LFHostSession.m` — current Muhtari-specific host assumptions that must not transfer.

---
*Stack research for: v1.3 NES Through LibFuturo*
*Researched: 2026-11-03*
