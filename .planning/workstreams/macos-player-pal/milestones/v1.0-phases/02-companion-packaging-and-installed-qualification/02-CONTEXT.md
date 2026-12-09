# Phase 2: Companion Packaging and Installed Qualification — Context

**Gathered:** 2026-11-19  
**Status:** Ready for planning  
**Source:** Existing maintainer-approved milestone context, Phase 2 roadmap criteria, and requirement traceability. No new product decision was introduced.

<domain>
## Phase Boundary

Build a separate PAL macOS companion against Muhtari API 8, qualify the product host at the installed-package boundary with generated diagnostics and independent oracles, preserve the existing API 7 player as a regression control, and add a native CI route that covers PAL-specific host behavior without duplicating canonical core qualification.

This phase owns local product packaging, installed-consumer tests, notices and claims, API 7 regression evidence, and the native CI workflow change. It does not authorize a public release, app installation, upstream/sibling-repository operation, or hosted CI dispatch without an exact tested-source/ref/workflow match.

</domain>

<decisions>
## Implementation Decisions

### Companion product boundary
- The PAL app has a distinct product name and bundle identity and uses API 8 with `muhtari-pal-v1`.
- Keep API 7 and API 8 libraries in separate app processes. Preserve the API 7 app identity, default profile, controls, Reset behavior, and its existing check route.
- Reuse the production host and existing test seams where that keeps profile behavior consistent; keep the app PAL-only with no region selector.

### Product evidence and claims
- Use generated diagnostic content only; do not bundle game content.
- Qualify behavior through the installed product host with independent output literals/oracles for display, cadence, audio, input, and lifecycle.
- Include required license and palette notices. State that colors are approximate and uncalibrated; make no hardware timing, retail-title compatibility, or broader PAL-support claim.
- Name Button 2, Reset, media import, persistent game saves, and machine snapshots as unsupported.

### CI and source identity
- Add only PAL-specific native host checks to the recurring native workflow and reuse canonical API 8 setup where technically sound; do not duplicate or weaken API 7 or API 8 core checks.
- Keep the user's active no-Git boundary: no Git commands, commits, branches, tags, releases, or publication.
- Do not dispatch hosted CI unless the exact tested source is mapped to an authorized remote ref that contains the selected workflow. Do not infer that mapping from a known repository or workflow name.
- Local host tests may use the existing pinned API 8 cache/prefix. Its metadata and local success do not independently qualify canonical API 8 source identity or relocation.
- Preserve the source/relocation and hosted-run gates as pending when the necessary evidence cannot be produced without Git or a qualifying ref.

### Dependencies and iteration time
- Add no dependency unless a concrete implementation need and long-term maintenance benefit justify it.
- Inspect current job boundaries and available timings before changing workflow structure. Reduce duplicated setup or checks only when evidence shows avoidable work; retain artifact identity, consumer-boundary coverage, negative controls, and failure reporting.

### the agent's Discretion
- Choose the smallest project-consistent CMake, bundle, notice-copy, and CTest changes that prove the accepted requirements.
- Select deterministic local checks for bundle identity, linked API revision, required notices, and absence of game content.
- Determine whether the current native workflow can safely reuse API 8 setup without transferring unverifiable artifacts; document a measured alternative if reuse is not sound.
- Group work into independent plans with explicit dependencies and put quick contract/syntax checks before long native tests.

</decisions>

<canonical_refs>
## Canonical References

### Accepted scope and workflow
- `.planning/workstreams/macos-player-pal/MILESTONE-CONTEXT.md` — maintainer-approved product direction and scope fences.
- `.planning/workstreams/macos-player-pal/ROADMAP.md` — Phase 2 goal and success criteria.
- `.planning/workstreams/macos-player-pal/REQUIREMENTS.md` — PAL-01 and PAL-09 through PAL-12.
- `.planning/WORKFLOW.md` — no-Git/source-to-run gates, CI efficiency guidance, and bounded verification practices.

### Current product and consumer checks
- `scripts/check-macos-player-pal.sh` — local PAL build/test/docs checks using the existing pinned API 8 prefix.
- `scripts/check-macos-player.sh` — existing API 7 build, bundle, documentation, and regression route.
- `scripts/check-muhtari-api8.sh` — canonical API 8 source and relocated-consumer qualification; inspect but do not run while its Git-dependent route is prohibited.
- `src/macos-host/CMakeLists.txt` — native host bundle and installed-package wiring.
- `tests/installed-macos-host/CMakeLists.txt` — installed product-host test and app bundle wiring.
- `tests/installed-consumer/muhtari_pal.c` and `tests/installed-consumer/muhtari_pal_oracle.h` — generated PAL diagnostic and independent output oracle.
- `docs/native-macos-host.md` — user-facing API 7 and PAL product limitations.
- `src/macos-host/MUHTARI-PALETTE-NOTICES.md` and `LICENSE` — required notice sources.

### Native CI
- `.github/workflows/native.yml` — recurring native build and test route.
- `.github/workflows/muhtari-api8-linux.yml` — existing API 8 core qualification workflow; use it to understand boundaries and avoid duplicating the canonical core route.

</canonical_refs>

<specifics>
## Specific Ideas

- Phase 1 already proves PAL runtime, full AppKit raster presentation, 962-sample audio bounds, supported input, app lifecycle, and API 7 regression locally. Phase 2 should build on those seams and focus on bundle identity, installed consumer qualification, notices/content boundaries, and CI integration.
- The existing PAL host script explicitly reports that its canonical API 8 source route was not run. Preserve that distinction in all reports and product claims.
- Run native UI/audio tests in the background and confirm their exact app instances terminate.

</specifics>

<deferred>
## Deferred Ideas

- Exact canonical API 8 source/relocation qualification while it requires prohibited Git operations.
- Hosted CI execution while exact tested-source/ref/workflow mapping is unavailable.
- Public release, signing, notarization, and installation into Applications.
- PAL hardware calibration, retail-game claims, dual API 7/API 8 linking, and unsupported media/save/snapshot features.

</deferred>

---

*Phase: 02-companion-packaging-and-installed-qualification*  
*Context gathered: 2026-11-19 from accepted milestone and phase scope*
