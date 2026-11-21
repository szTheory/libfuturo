# Phase 7: Exact A78 and DMG Consumer Qualification - Context

**Gathered:** 2026-11-21
**Status:** Ready for planning

<domain>
## Phase Boundary

Requalify the exact selected Muhtari API 7 A78 and GabbaBoy DMG profiles through fresh source and relocated installed public consumers. This phase proves the SDK/package and profile behavior seam only. It does not select a Linux UI toolkit, qualify a native desktop, or claim an integrated player journey.

</domain>

<decisions>
## Implementation Decisions

### Exact source and profile identity
- Use Muhtari v0.10.0 commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, `muhtari-ntsc-v1`, and `muhtari-ntsc-joystick-default`.
- Use GabbaBoy v0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, `gabbaboy-dmg-v1`, and `gabbaboy-dmg-default`.
- Record tested LibFuturo source, public package, core source, generated fixture, consumer binary, toolchain, and result identities together.

### Consumer and relocation boundary
- Follow existing CMake/public-package and installed-consumer patterns, adapting them only where Linux target evidence requires it.
- Prove both a fresh source consumer and an installed consumer after prefix relocation; first prove a Linux per-process denial or isolated-scratch method on the actual runner. The existing macOS `sandbox-exec` adapter is not a Linux implementation. Fail closed before dependency builds if the denied-path proof is unavailable.
- Keep generated diagnostic fixtures, oracle code, and reports out of installed/player assets.

### Behavior and negative controls
- Generate the A78 fixture once in run-owned scratch and record its exact byte count and SHA-256; a fixture label is not byte identity. Compare bounded guest progress, profile-specific input, video, audio, and supported capabilities against independent generated-content oracles for both profiles.
- Check DMG battery-save capability only for its exact supported battery cartridge; do not imply an A78 persistent-save route.
- Reject wrong profile/configuration, malformed/unsupported content, contradictory metadata, and any attempt to rely on fixture labels or filenames as profile identity.

### Evidence boundary
- Keep this source/relocated-consumer report local and separate from future native Ubuntu desktop and hosted reports.
- Bind the report to the exact package, fixtures, binaries, toolchain, and source tuple. Do not infer picker, window, event, physical audio, or hosted behavior.
- The current Docker daemon reports `linux/aarch64`; the pre-existing local `ubuntu:24.04` image is `linux/amd64` and a no-network, no-mount run reported Ubuntu 24.04 plus `uname -m=x86_64`. A separate no-network probe with one read-only allowlisted prefix could read its sentinel and could not read run-owned checkout/build/stage sentinel paths. Label this target route as emulated and bind it to the inspected local image ID. These probes prove the container OS/architecture and explicit-mount boundary only, not source qualification, build-tool availability, or a native Ubuntu desktop.
- The pre-existing Ubuntu image has no CMake, CTest, Ninja, C compiler, or Git. If the isolated path preflight passes, standard build tools may be installed only inside a disposable container from the image's signed Ubuntu apt repositories; record package versions and source. Do not install tools on the macOS host, add project dependencies, pull an image, or change shared-path permissions.

### the agent's Discretion
- Reuse the smallest existing probe, fixture, oracle, CMake, and relocation helpers that establish these criteria.
- Keep the positive and negative checks focused; do not rerun unrelated macOS, browser, or Playstead routes.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `cmake/MuhtariProbe.cmake` and `cmake/GabbaBoyProbe.cmake` pin exact upstream inputs and export package targets.
- `tests/installed-consumer/` contains generated profile fixtures, independent behavior oracles, C consumer programs, and bounded relocation helpers.
- Existing installed-consumer scripts demonstrate staging, moving, and denying access to original source/build prefixes.

### Established Patterns
- Production consumers link only the installed public LibFuturo package; fixture generation and oracle checks remain separate.
- Consumers record source/package/fixture/consumer identities and fail on mismatched profile metadata.
- Use scratch-scoped permission/deny profiles or a strictly isolated test fixture; never chmod the live checkout or build tree to test isolation. Prove every denied path before running the relocated consumer.

### Integration Points
- Root `CMakeLists.txt` and `cmake/` define pinned source builds and install/export the SDK.
- `tests/installed-consumer/CMakeLists.txt` and `scripts/` define the relocated consumer route and canonical checks.
- Exact public profiles and output tuples are documented in `docs/muhtari-profile.md` and `docs/gabbaboy-profile.md`.

</code_context>

<specifics>
## Specific Ideas

Use the exact pins and profile/configuration tuples above. Report why each negative control fails, and keep API 7 A78/DMG evidence distinct from API 8 diagnostics.

</specifics>

<deferred>
## Deferred Ideas

Native Ubuntu window, picker, event-loop, and audio backend feasibility belongs to Phase 8. The integrated Linux player belongs to Phase 9. DMG save lifecycle, user guidance, final desktop acceptance, and exact-source hosted binding belong to Phase 10. No native Chrome rerun or Keychain action is part of this phase.

</deferred>
