# Phase 11: Exact Nesturbator Package Consumer - Context

**Gathered:** 2026-12-06  
**Status:** Ready for planning

<domain>
## Phase Boundary

Prove that the exact Nesturbator v0.1.15 macOS arm64 library archive can be consumed through the public LibFuturo API from a relocated installation, using generated/licensed NROM content and evidence bound to the package identity. This phase stops at the installed consumer boundary. The AppKit player route belongs to Phase 12.

</domain>

<decisions>
## Implementation Decisions

### Artifact identity and trust
- **D-01:** Use only `nesturbator-0.1.15-library-macos-arm64.zip` from the immutable v0.1.15 release, source commit `9bc313fcf4e128fb1655ec2d68759f0f33a82734`, expected SHA-256 `886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c`. Recompute the downloaded archive hash and fail before extraction/use on mismatch, wrong architecture, or package-version/profile mismatch.
- **D-02:** The GitHub release metadata digest is the exact experimental package pin, but it is not a provider receipt binding source to package. Verify the archive's GitHub attestation if an applicable attestation is available; record the actual verification result. If no attestation can be verified, continue the approved local experiment using the exact digest and make no provenance/qualification claim from an unverified attestation. Formal support still requires a later receipt-bearing immutable release plus LibFuturo qualification.
- **D-03:** Do not use floating `latest`, another version, the sibling source checkout, an implicit source fallback, a vendored binary, or an upstream PR head as the production package input. Nesturbator remains a trusted in-process library under the existing trust model.

### Consumer and fixture
- **D-04:** Exercise the package through the public `lf_*` API from a fresh consumer and a moved installation. Evidence must show both LibFuturo and Nesturbator imported artifacts resolve inside the relocated prefix and reject wrong package identity and stale/original-prefix access.
- **D-05:** Use only generated/licensed NROM test content. Generate it in the build/test area; do not check ROM bytes into the repository, app bundle, logs, or evidence. No commercial ROM or DABG release scenario is required for this experimental consumer proof.
- **D-06:** Inspect and record the profile/API/output fields from the exact v0.1.15 package before host adoption. The existing Nesturbator profile guide describes v0.1.12 and is a map to existing contracts, not evidence that every v0.1.15 field is unchanged.

### the agent's Discretion
- Choose the smallest understandable CMake/package acquisition and consumer-harness changes that meet the exact digest, arm64, profile, relocation, and negative-control requirements. Keep dependencies flat and do not weaken the existing installed-package boundary.
- Decide which existing source-based test targets remain useful as a separate regression route; they cannot substitute for evidence from the exact released archive.
- Choose evidence file formats and the ordering of cheap identity checks, consumer build, and generated guest execution, provided obvious identity failures stop before longer work.
</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase scope and upstream decision
- `.planning/workstreams/macos-player/ROADMAP.md` — Phase 11 goal, dependencies, requirements, and success criteria.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — PKG-01 and PKG-02 acceptance contract and formal-support boundary.
- `.planning/workstreams/macos-player/research/v1.4-nesturbator-experimental-package/DECISIONS.md` — Read-only upstream receipt review, exact release identity, local integration map, evidence limitations, and trust boundary.
- `https://github.com/szTheory/nesturbator/releases/tag/v0.1.15` — Immutable release and package asset metadata.
- `https://github.com/szTheory/nesturbator/pull/79` — Current receipt-workflow status; draft checks do not constitute a published receipt.

### Public package and consumer boundary
- `docs/contract.md` — Public API semantics used by the consumer.
- `cmake/NesturbatorProbe.cmake` — Current source-based Nesturbator route; do not treat it as the released archive proof.
- `cmake/libfuturoConfig.cmake.in` — Installed package discovery and colocated imported-core validation.
- `tests/installed-consumer/CMakeLists.txt` — Existing relocated consumer targets and negative controls.
- `tests/installed-consumer/relocate-consumer.sh` — Existing Darwin/arm64 relocation route and source-derived identity assumptions that this package route must replace or explicitly adapt.
- `tests/installed-consumer/nesturbator_session.c` — Existing public Nesturbator consumer pattern.
- `src/nesturbator_adapter.c` — Current adapter/profile contract; re-check all values against v0.1.15 before relying on them.
- `docs/nesturbator-profile.md` — Existing profile reference is pinned to v0.1.12; do not silently reuse its version-specific claims as v0.1.15 evidence.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The `nesturbator::nesturbator` imported target and colocated package validation in `cmake/libfuturoConfig.cmake.in` already enforce package-prefix ownership for installed consumers.
- `tests/installed-consumer/nesturbator_session.c` and its relocation driver exercise the public API and already include generated fixture/oracle patterns.
- The existing Nesturbator adapter and profile guide expose the values the new package must confirm before a host uses them.

### Established Patterns
- Current production acquisition is a full pinned source checkout, verified for origin, commit, and clean worktree before `add_subdirectory`; the released-archive route must deliberately replace source-derived identity assumptions.
- Installed consumers are staged, relocated, then checked for checkout/build/staging access and conflicting core identity. Keep source, installed, and player evidence separate.
- The package is linked into the host process. Errors and refusal controls are useful but do not provide process isolation.

### Integration Points
- Root CMake package discovery and profile pin metadata connect the exact released archive to `src/nesturbator_adapter.c`.
- `tests/installed-consumer/CMakeLists.txt` and `relocate-consumer.sh` define the existing consumer seam; their Nesturbator source-commit/cache parsing currently assumes FetchContent.
- Evidence should flow into the selected macOS-player workstream and Phase 11 verification, not the blocked formal-support status of the separate NES workstream.
</code_context>

<specifics>
## Specific Ideas

Keep the exact version, source commit, asset name, and expected digest visible in the test result. The archive was not downloaded or locally rehashed during milestone selection; this phase owns that check. The earlier release has no verified receipt binding and should be described as experimental even if the consumer passes.
</specifics>

<deferred>
## Deferred Ideas

- Phase 12 macOS routing, RGB24 presentation, audio, keyboard input, pacing, app-bundle notices, and player UX.
- Formal NES support after a published immutable receipt-bearing release and independent LibFuturo qualification.
- NES save persistence, snapshots, broader board/title coverage, other platforms, public release, and other local core candidates.
- v0.1.15 artifact attestation is recorded if available; any unavailable/unverifiable attestation is a formal-support evidence gap, not a reason to float or substitute another archive in this experiment.
</deferred>

---

*Phase: 11-exact-nesturbator-package-consumer*  
*Context gathered: 2026-12-06*
