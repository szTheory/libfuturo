# Technology Stack

**Project:** libfuturo v1.8 Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof
**Researched:** 2026-11-08
**Overall confidence:** MEDIUM

## Recommendation

Build the v1.8 proof against Muhtari source release `v0.11.1`, exact commit `d58f125297c4d63a7a8108112a5eafff6f53a76a`, using the existing CMake `FetchContent` pattern and the local C17 toolchain. Keep the current API 7 route (`v0.10.0`, `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`) as a separately selectable profile/build identity. Give the new API 8 profile a distinct public profile ID and install it to a separate prefix for source and relocated-consumer qualification.

API 8 supplies the missing native state operations and documents their battery behavior. The change needs no new language, library dependency, or CMake baseline: Muhtari v0.11.1 requires CMake 3.25 and C17, matching this checkout. The new profile should require API 8, ABI 1, behavior revision 6, and state format 1, and should keep the host-owned snapshot envelope and save-file transaction around Muhtari's native bytes. This is a recommendation from the official API/build documentation and local target layout; the new route has not yet been implemented or compiled.

## Recommended Stack

### Core Framework

| Technology | Version | Purpose | Why |
|------------|---------|---------|-----|
| CMake + C17 | CMake 3.25+, C17 | Configure LibFuturo and build the embedded core and consumers | The project already requires CMake 3.25/C17. Muhtari v0.11.1 sets the same minimum and standard and enables only C. No C++ compiler is needed for the core. |
| Muhtari source | `v0.11.1`, `d58f125297c4d63a7a8108112a5eafff6f53a76a` | Real API 8 core for the battery-backed snapshot proof | This immutable release reports API 8, ABI 1, behavior revision 6, and state format 1. API 8 adds size/save/load state calls. |
| LibFuturo C API | Current checkout | Public snapshot, media, and profile boundary | Reuse the existing `lf_*` snapshot/media operations; available evidence does not indicate a need for a new public ABI. Keep file custody and durable acknowledgment in the host. |

### Database

Not applicable. The core keeps machine state in memory, accepts caller-owned save-state buffers, and performs no file access while sizing, saving, or loading state.

### Infrastructure

| Technology | Version | Purpose | Why |
|------------|---------|---------|-----|
| CMake `FetchContent` source build | Exact Muhtari commit above | Acquire, build, and link the native static library | It matches the existing LibFuturo dependency seam, which verifies the public origin, exact revision, and clean fetched tree before adding the source. |
| Isolated build and install prefix | One fresh API 8 build/prefix | Preserve the API 7 package and qualify the moved API 8 install | Both upstream versions use the same CMake target, header, archive, and package paths. Separate build trees and prefixes avoid overwriting the existing API 7 installation. |

### Supporting Libraries

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Muhtari native static library | `muhtari::muhtari` from the pinned source | Emulator implementation linked into LibFuturo | Build into the host process for the exact API 8 profile. Upstream documents no dependency beyond basic C memory operations. |
| SHA-256 / CRC-32 | Existing project and Muhtari implementation | Build identity and native state corruption detection | Reuse existing host envelope hashing. Muhtari's CRC-32 is for accidental corruption, not authentication; do not treat it as host identity or tamper protection. |

## API 8 and API 7 Compatibility

The official API 7 to API 8 header change is additive: API 8 appends four state error values, appends `state_format` to `muhtari_versions`, and adds `muhtari_state_size`, `muhtari_save_state`, and `muhtari_load_state`. API 8 retains ABI 1 and behavior revision 6, and its embedding guide says API 7 structure prefixes and prior status values remain compatible. The new `muhtari_versions` prefix remains 28 bytes for API 7 callers; API 8 callers set the new 32-byte size. However, upstream explicitly says pre-1.0 minor releases may change the API and its CMake package accepts only the same major/minor. The current API 7 pin is v0.10.0 while API 8 is v0.11.1, so they are distinct package lines despite retained ABI prefixes. Keep the old API 7 profile operational, but do not silently change its declared API or build identity. [API 8 header](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h), [embedding guide](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/docs/embedding.md)

The current integration has one pin in `cmake/MuhtariProbe.cmake`, one `muhtari::muhtari` target, one `muhtari.h` installation path, and one colocated `libmuhtari` archive/package path. `src/muhtari_adapter.c` checks the compiled header's API version, while the current profile and consumer markers describe API 7. Replacing only the commit would therefore requalify or invalidate the API 7 profile evidence, and installing both versions into the same prefix would overwrite package files. Keep the existing pin/profile contract and add an explicit API 8 build/profile route; use a separate prefix for its relocated consumer. Building both source versions as targets in one CMake tree would require target/include/package namespacing, which adds complexity without helping the one-profile v1.8 acceptance route. [Local Muhtari profile](../../../../../docs/muhtari-profile.md), [local probe](../../../../../cmake/MuhtariProbe.cmake), [local build](../../../../../CMakeLists.txt)

API 8 state bytes include mutable machine, device, board, input, and battery state. Native state restore leaves host persistence metadata outside the snapshot; the live battery generation advances once only if committed bytes change. The native loader validates the full envelope, effective media/configuration identity, and payload before applying state. Its caller-owned buffer and no-filesystem behavior fit the existing host boundary: keep exact LibFuturo/core build, profile, configuration, content digest, and native state format in the host envelope, and keep save files and acknowledgments host-owned. [Muhtari state API documentation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/docs/embedding.md#portable-state-snapshots), [v1.7 requirements](../v1.7-REQUIREMENTS.md)

## Release Asset and Build Provenance

The official `v0.11.1` release is marked immutable and non-prerelease, published 2026-11-02 at the requested exact source commit. Its macOS arm64 library asset is `muhtari-library-macos-arm64.zip`, 99,929 bytes, SHA-256 `5f95ab5cdfc06dafee71cabd7f2b5d55c524e39d8c42b6910ac8c78030eaa542`. The attached `SHA256SUMS` digest is `c26aa9164a3fb13cb4040abf5bd6b2624328ca353a2a7f97dc74aab95413cf95`. Upstream's CI matrix builds the macOS arm64 archive from the release source commit, records commit/build identity, and uploads it; the release workflow verifies the archives and attests the checksum manifest. [Release page](https://github.com/szTheory/muhtari/releases/tag/v0.11.1), [release metadata](https://api.github.com/repos/szTheory/muhtari/releases/tags/v0.11.1), [CI workflow](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/.github/workflows/ci.yml), [release workflow](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/.github/workflows/release.yml), [SHA256SUMS](https://github.com/szTheory/muhtari/releases/download/v0.11.1/SHA256SUMS)

Use the immutable source pin for the requested source and relocated LibFuturo consumer route. The vendor ZIP is a viable alternative when testing Muhtari's prebuilt package distribution itself; its checksum and package layout are available, but consuming it would qualify a different dependency acquisition path than the project's current source-build seam.

## Alternatives Considered

| Category | Recommended | Alternative | Why Not |
|----------|-------------|-------------|---------|
| API 8 integration | Add a distinct API 8 profile/build and install prefix; retain the API 7 pin | Replace the existing API 7 pin and keep profile `muhtari-ntsc-v1` | It changes the exact core/API behind an already documented profile and changes the source revision in consumer evidence. It silently conflates API 7 and API 8 qualification. |
| Dependency acquisition | Fetch and build exact source commit | Consume `muhtari-library-macos-arm64.zip` | The ZIP is checksum-identified and officially built, but source acquisition best matches the existing LibFuturo build and source-consumer requirements. Use the ZIP only for package-distribution-specific qualification. |
| Snapshot provider | Muhtari API 8 native state calls | Keep API 7 and invent a LibFuturo-only state serializer | API 7 exposes no state save/load operations. A private serializer would duplicate core internals and not be a supported public integration. |
| Build arrangement | Separate build tree/prefix for this one API 8 route | Compile API 7 and API 8 into one install/prefix | Both upstream packages use the same target, header, and archive paths. Coexistence in one prefix requires explicit namespacing work. |

## Installation and Build Notes

The existing project already has the required CMake and C language baseline. For the API 8 qualification, preserve the current API 7 selector/pin and configure the new API 8 route in a fresh build directory with its own install prefix. Verify the fetched source origin and exact revision as the current probe does. Do not claim that changing the existing `cmake/MuhtariProbe.cmake` pin alone preserves API 7 qualification.

The upstream v0.11.1 release asset provides an exact macOS arm64 fallback package; validate it against the published `SHA256SUMS` and its release digest before use. API 8's public state format is version 1; record that value with ABI 1 and behavior revision 6 in the v1.8 qualification identity. No additional runtime or system library dependency was identified.

## Sources

- [Muhtari v0.11.1 release and assets](https://github.com/szTheory/muhtari/releases/tag/v0.11.1)
- [Muhtari API 8 public header at the pinned commit](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h)
- [Muhtari embedding and portable-state documentation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/docs/embedding.md)
- [Muhtari v0.11.1 CMake build](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/CMakeLists.txt)
- [Muhtari release CI matrix](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/.github/workflows/ci.yml)
- [Muhtari release publication workflow](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/.github/workflows/release.yml)
- [API 7 header at the current LibFuturo pin](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h)
- Local LibFuturo evidence: [Muhtari profile](../../../../../docs/muhtari-profile.md), [Muhtari CMake probe](../../../../../cmake/MuhtariProbe.cmake), [top-level CMake](../../../../../CMakeLists.txt), [v1.7 requirements](../v1.7-REQUIREMENTS.md), [v1.7 research](../v1.7-RESEARCH.md)

## Confidence

**MEDIUM.** Official release metadata, the pinned API 8 header, embedding documentation, CMake files, and release workflows were cross-checked against the local API 7 pin and LibFuturo integration. GSD's verified `websearch` confidence tier is MEDIUM. The API 8 recommendation is a build-compatibility assessment; compilation and consumer qualification remain for the milestone implementation.
