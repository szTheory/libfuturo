# Phase 10: API 7 Web Package and Relocated Consumer - Context

**Gathered:** 2026-11-20  
**Status:** Ready for planning

<domain>
## Phase Boundary

Prove that the exact Muhtari v0.10.0/API 7 `muhtari-ntsc-v1` package builds with the pinned Emscripten environment, installs as a distinct LibFuturo Web package, relocates, and links and runs through the public API in a downstream C consumer. Preserve the existing API 8 package and browser route. This phase does not build or qualify the user-facing player; Phase 11 remains gated on this package and consumer proof.

</domain>

<decisions>
## Implementation Decisions

### API 7 package identity
- Use the exact Muhtari v0.10.0 source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, API 7 profile `muhtari-ntsc-v1`, and configuration `muhtari-ntsc-joystick-default`.
- Keep the API 7 package identity separate from the existing API 8 NTSC/PAL profile set, build identity, and outputs.
- Advertise only the capabilities supported by this exact API 7 profile; do not imply PAL, battery-media, or snapshot support.

### Build, install, and consumer boundary
- Reuse the existing digest-pinned Emscripten 7.0.0 Linux/amd64 SDK and Muhtari CMake integration. Add no new dependency unless a concrete build incompatibility requires one.
- Build and install into a clean prefix, move the package, and build a downstream consumer with repository checkout, build, and original staging paths denied.
- Use the public LibFuturo Web API and a generated lawful A78 fixture. Verify exact package/profile/configuration identity, supported input bits, successful fixture execution, and refusal of incorrect API/profile identity.
- Begin with syntax/contract checks and a focused compile. Diagnose the first failing stage before broad execution; stop at the accepted feasibility gate if API 7 becomes materially disproportionate. Do not substitute the weaker API 8 one-button promise without a new scope decision.

### Regression and evidence
- Extend the canonical Linux browser workflow to build each required package once and preserve the complete API 8 regression route and its independent results.
- Keep local evidence distinct from hosted evidence. Hosted status remains pending unless the exact tested source commit, authorized ref, workflow, and artifacts are bound.
- Preserve the existing dirty worktree. Use the browser worktree snapshot route for local package and browser checks so the canonical clean-source route does not alter or misidentify the shared checkout.
- Preserve the v2.2 Firefox one-attempt stop; this phase performs no Firefox retry or qualification.

### the agent's Discretion
- Choose the smallest API-specific package and consumer structure that reuses existing CMake and evidence helpers without mixing API 7 and API 8 identities.
- Select generated fixture/oracle details and negative controls consistent with existing public-consumer patterns.
- Keep reporting and CI edits limited to exact source/artifact attribution and non-duplicated setup/build work required by this phase.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `CMakeLists.txt` already defines the opt-in Emscripten `libfuturo::web` package, exact build identity, install/export configuration, and graph checks.
- `cmake/MuhtariProbe.cmake`, installed-consumer helpers under `tests/installed-consumer/`, and generated Muhtari fixtures provide existing package and consumer patterns.
- `scripts/check-browser-package.sh` and `.github/workflows/browser.yml` own the pinned Linux/amd64 package and browser route; `scripts/check-browser-host-worktree.sh` snapshots dirty tracked files into an isolated clean source copy.

### Established Patterns
- Package claims bind the exact core source, API, profile/configuration, toolchain, LibFuturo build identity, and archive digests.
- Relocated-consumer checks deny access to checkout/build/staging paths and exercise installed public artifacts.
- Required evidence rejects missing, skipped, failed, stale, or mismatched results; focused checks do not replace canonical route acceptance.

### Integration Points
- The Web-only CMake branch currently rejects API revisions other than 8 and publishes the API 8 NTSC/PAL identity set; Phase 10 must introduce API 7 without changing that API 8 behavior.
- The browser workflow currently invokes one canonical API 8 route. Phase 10 must add API 7 package/consumer feasibility without rebuilding shared setup or weakening the API 8 route.
- Phase 11 consumes the exact installed API 7 package and remains blocked until this phase's full package and public-consumer gate passes.

</code_context>

<specifics>
## Specific Ideas

Keep this as a narrow proof of the API 7 package and relocated consumer. Use the accepted API 7 route for the ordinary two-button A78 player; treat the API 8 one-button demo only as a separately approved fallback if the feasibility gate warrants a product decision.

</specifics>

<deferred>
## Deferred Ideas

API 8 player fallback, API 7/API 8 profile unification, PAL in the selected player, saves or snapshots, Firefox, broader browser/platform/title support, public hosting, release, tag, or publication.

</deferred>
