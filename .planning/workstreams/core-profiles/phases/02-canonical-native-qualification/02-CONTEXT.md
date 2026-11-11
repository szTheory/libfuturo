# Phase 2: Canonical Native Qualification - Context

**Gathered:** 2026-11-11  
**Status:** Ready for planning

<domain>
## Phase Boundary

Finish the locally actionable API 8 evidence-contract and public-profile-guide work for the selected Muhtari PAL profile. The PAL source and relocated-installed consumer are already part of the existing canonical API 8 route and passed on macOS arm64. Keep native Linux/x86_64 and hosted CI-01 qualification pending until the exact tested source is mapped to an authorized remote ref containing the selected workflow. This phase must not convert local or emulated Linux results into native Linux qualification.

</domain>

<decisions>
## Implementation Decisions

### Canonical route and evidence
- Keep `./scripts/check-muhtari-api8.sh` as the one unfiltered API 8 qualification route. Its PAL source and relocated-installed consumers, result rows, identities, and required-result validator are already integrated; do not add a separate route, CI job, dependency, or scenario retry.
- Preserve the validator's in-run source/installed identity checks. Do not add a workflow artifact-upload action unless a later acceptance requirement needs independently downloadable post-run artifacts; no such requirement or measured benefit is established here.
- Add only PAL-specific fail-closed mutation cases that the current control matrix does not exercise directly: missing source/installed PAL test registration and a skipped PAL JUnit case. Reuse `tests/muhtari_api8_result_controls.cmake` and the existing CTest registration.

### Public profile guide
- Extend the authoritative `docs/muhtari-profile.md` with a distinct API 8 `muhtari-pal-v1` section; update the title and the README's profile summary. Do not create a separate PAL guide that duplicates shared Muhtari profile facts.
- Identify released Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8 / ABI 1 / behavior 6 / state format 1, profile `muhtari-pal-v1`, and configuration `muhtari-pal-joystick-default`. Preserve the API 7 and API 8 NTSC sections and the default-off package statement.
- State 320x292 INDEX8 output, 3,546,894/71,051 frames per second, 48,000/1 Hz mono S16 audio, 962-sample capacity, and the observed 960-sample first interval followed by 962/961/962/961/962 samples. Keep the exact generated fixture and source/installed consumer evidence linked.
- Say PAL is verified only on local macOS arm64 through source-build and relocated installed consumers. Explicitly mark native Linux/x86_64 and hosted API 8 evidence pending. PAL snapshots and media copy/import are unsupported. Do not claim pixel aspect ratio, physical PAL hardware accuracy, retail-game compatibility, broad PAL support, or other platforms.
- Extend the existing `cmake/ValidateMuhtariDocs.cmake` and `tests/muhtari-api8-docs-contract.cmake` so the guide cannot regress to the old NTSC-only claim or overstate target support. Keep the documentation check dependency-free.

### External gate and delivery
- The latest exact tested API 8 source commit is `9b15ecca701db382582c4b420a2b0891c9906620`. This checkout has no Git remote configured; read-only GitHub lookup found `szTheory/libfuturo`, but that exact commit is not present there. Record this gate once and do not repeat unchanged discovery.
- Do not dispatch hosted Linux CI until an authorized remote ref containing `.github/workflows/muhtari-api8-linux.yml` is bound to the exact final tested source. When that mapping changes, use the existing `ubuntu-24.04` job and the unfiltered canonical command; validate the run and reports against the exact commit/ref/workflow.
- Keep CI-01 and the v1.0 milestone incomplete while native Linux/hosted evidence is missing. Local guide, validator-control, and macOS work can proceed now; if the external gate remains unavailable, continue with another independent project outcome rather than waiting on it.
- The current workflow has one Linux job and a 20-minute timeout. Local source CTest took 96.10 seconds and the relocated installed CTest took 4.78 seconds; hosted queue/setup/runtime measurements are unavailable. Do not add cache, sharding, retry, Docker/`act`, artifact upload, or timeout changes without evidence that they improve the critical path or meet a demonstrated evidence need.

### Verification
- Run the focused documentation contract and the new validator mutation controls. After final source changes, run `./scripts/check-muhtari-api8.sh` without `--focus` once on macOS arm64 so the route binds the final tested source identity.
- Reuse the already passing API 7/default-off evidence unless behavior or scope changes; the fingerprint helper did not change API 7 behavior. No user UAT is required for this API and documentation phase.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `docs/muhtari-profile.md` is the authoritative Muhtari profile guide; `README.md` links it.
- `cmake/ValidateMuhtariDocs.cmake` and `tests/muhtari-api8-docs-contract.cmake` already enforce documentation claims.
- `scripts/check-muhtari-api8.sh`, `cmake/ValidateMuhtariApi8Results.cmake`, and `tests/muhtari_api8_result_controls.cmake` already own the source/installed route, identity validator, and negative controls.

### Established Patterns
- Profile guides use explicit identity/configuration tables, describe ownership and unsupported behavior, and scope every qualification claim to exact source, consumer, platform, and fixture evidence.
- The canonical API 8 route validates both source and moved-prefix installed consumers in one run. The workflow has one read-only `api8-linux` job using a pinned checkout action.
- Documentation contracts assert specific required and forbidden claims without adding a runtime or production dependency.

### Integration Points
- PAL guide claims must match `tests/installed-consumer/muhtari_pal.c`, `muhtari_pal_oracle.h`, Phase 1 verification, and the API 8 route reports.
- PAL test-registration and skipped-JUnit mutations belong in the existing API 8 result-control matrix and existing required CTest inventory.
- Hosted source/ref evidence is external to this checkout; no remote mapping or hosted run is established by the current local result.

</code_context>

<specifics>
## Specific Ideas

Use an API 8 PAL section distinct from the NTSC snapshot section so readers cannot mistake NTSC snapshot support for PAL support. Keep the platform statement plain: “PAL is verified on macOS arm64 through source-build and relocated installed consumers. Native Linux/x86_64 and hosted API 8 qualification remain pending the exact-source/ref/workflow gate.”

</specifics>

<deferred>
## Deferred Ideas

Native Linux and hosted qualification until the exact source/ref/workflow gate is established; browser PAL playback; PAL snapshots or save recovery; physical hardware calibration; retail-game compatibility; broader PAL, core, or platform support; a downloadable hosted evidence bundle unless later required.

</deferred>
