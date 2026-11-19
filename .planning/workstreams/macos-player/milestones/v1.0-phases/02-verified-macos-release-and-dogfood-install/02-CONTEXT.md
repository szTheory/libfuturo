# Phase 2: Verified macOS Release and Dogfood Install - Context

**Gathered:** 2026-11-12  
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify a source-bound macOS arm64 LibFuturo app bundle and release archive, verify the extracted product independently of the checkout, and publish/install only the exact artifact after all hosted-source and Apple distribution gates pass. Complete the package construction, local staged checks, and durable evidence machinery that can run without those gates. Keep generated or user game content out of the package, keep the staging prefix isolated from `~/Applications`, and leave the milestone incomplete while a required gate is unavailable.

</domain>

<decisions>
## Implementation Decisions

### Archive and notices
- **D-01:** Use one ZIP containing `LibFuturo.app`; put project, Muhtari, and palette notices inside the signed app at the existing `Contents/Resources/Notices` paths.
- **D-03:** Do not add a DMG, installer package, packaging framework, or dependency for this one-bundle product.

### Source, signing, and release evidence
- **D-02:** Bind local checks to the exact source commit, selected Muhtari profile/pin, app identity/version, required notices, bundle manifest, and final archive digest. Hosted qualification must identify the exact authorized ref and workflow containing that tested source.
- **D-04:** The current exact source/ref/workflow gate remains pending; do not rediscover an unchanged mapping, dispatch unrelated CI, publish, or tag while it is unresolved.
- **D-05:** A valid Developer ID Application identity is present locally. Keep Apple signing and notarization credentials local; do not add Apple secrets or release permissions to GitHub Actions.
- **D-06:** Notarization credentials have not yet been confirmed. Check availability without exposing secret values; then sign with Developer ID/hardened runtime, submit the temporary ZIP, inspect Apple's result, staple/validate the app, and rebuild the final ZIP from the stapled app.
- **D-10:** Keep the existing one-job native CI route unless measured evidence identifies a recurring bottleneck; do not repeat the full canonical suite for planning or documentation-only edits.

### Staging, installation, and verification
- **D-07:** Use an isolated temporary staging prefix for package extraction, launch smoke, notice and content checks; never install a candidate into `~/Applications`.
- **D-08:** Reuse canonical and existing production-app checks; add only artifact checks for identity/version/arm64, required notices and linked artifacts, no test harness/game content, exact evidence/archive digest, and rejection controls. Automated checks own verification; no duplicate maintainer UAT is required.
- **D-09:** Publish only the exact validated release archive and install the matching app into `~/Applications` after every required gate passes; record installed version, digest, and bounded launch result.

### the agent's Discretion
Choose the smallest maintainable scripts and evidence format that fit existing shell/CMake patterns. Separate locally runnable checks from externally gated release steps, and fail closed when source, artifact, signature, notarization, or release identities do not match.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/check-macos-player.sh --build` creates a product-only arm64 app and runs existing consumer configuration; `--tests REGEX` runs focused checks.
- `src/macos-host/CMakeLists.txt` embeds the project, Muhtari, and palette notices in the product bundle. Existing bundle boundary checks reject test-only content, and the canonical suite exercises the shared production host.
- `product_app_supervisor`, `product_launch_smoke`, and `native-app-bundle-preflight.sh` provide launch, identity, signature, linked-image, and bundle inventory checks for the current local bundle.

### Established Patterns
- Dedicated `build/macos-player-*` directories isolate the macOS SDK/profile route from other project builds. The product-only build is separate from the installed-consumer test harness.
- Existing check scripts use explicit markers, generated fixtures, bounded child processes, identity-bound results, and negative controls. Preserve those patterns and avoid a second implementation of host behavior.

### Integration Points
- The phase should extend the macOS player build/check route with archive creation, isolated extraction, final archive validation, and durable artifact evidence.
- Existing `.github/workflows/native.yml` remains the source-level hosted check once exact source/ref/workflow binding is available. Local signing, notarization, stapling, final archive verification, publishing, and Applications installation are a separate gated sequence.

</code_context>

<specifics>
## Specific Ideas

- Prefer the smallest direct-distribution flow: a ZIP with a stapled, notarized app and notices inside the signed bundle.
- The final ZIP is rebuilt after stapling; record and validate the final bytes rather than conflating them with Apple's submission ZIP.
- Keep the package ready for eventual dogfooding without installing development or ad-hoc signed intermediates.

</specifics>

<deferred>
## Deferred Ideas

- DMG or `.pkg` presentation, hosted Apple signing/notarization, additional cores/profiles/platforms, and a public updater remain outside this phase unless a concrete release requirement changes the boundary.
- Hosted CI optimization is deferred until hosted timing identifies a critical-path bottleneck. The local canonical route is about 290 seconds and currently has no measured hosted comparator.

</deferred>
