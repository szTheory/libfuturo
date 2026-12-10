# Phase 19: Product Boundary and Documentation Closure - Context

**Gathered:** 2026-12-10
**Status:** Ready for planning

<domain>
## Phase Boundary

Prove the shipped macOS player exposes only the approved support-report controls and links no broader surface, and finish the user and maintainer documentation for the local-only, bounded, redacted contract. This is a verification-and-documentation closure phase; it adds no new product capability, no new UI, and no new dependency.

</domain>

<decisions>
## Implementation Decisions

### Product boundary
- Extend the existing product-boundary check to prove, on the shipped binary, the three support controls and their approved copy: copy support summary, save report pair, and delete all diagnostics.
- Prove the shipped binary links no upload, network, screen-capture, or crash-handler surface, and that the diagnostics test route and every test-only seam are excluded from the product build.
- Reuse the existing static boundary/linkage checks and the canonical `./scripts/check-macos-player.sh` gate; do not add new infrastructure.

### Documentation
- Complete the user guide and maintainer notes for the local-only, user-triggered, bounded, redacted support-report contract, the 10-bundle retention limit, and every excluded surface.
- Pin those facts with the existing section-scoped docs-contract checks so a later edit cannot silently weaken them.

### Verification
- The final canonical check runs on the exact delivered source; the installed app launches with the support controls available and no diagnostics recording until the user starts one.

### Decided autonomously
- [Scope] Q: "Whether this phase needs new UI" → Selected: "No — verification and documentation only; the UI-SPEC gate is not applicable" — reversible: no surface change.
- [Boundary] Q: "How the binary boundary is proven" → Selected: "Static symbol/linkage and string assertions on the built product plus the existing canonical gate" — reversible: test-only additions.

### Claude's Discretion
- Exact boundary-check wording, documentation phrasing, and which existing check file hosts the new assertions.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/check-macos-player.sh` — canonical build, docs gate, and product-boundary checks.
- `docs/native-macos-host.md` — user and maintainer diagnostics documentation with section-scoped pins.
- `tests/installed-macos-host/` — installed-player journeys and contract verifier.
- The existing product-boundary check from earlier milestones (Phase 19 closes VER-02 by extending it).

### Established Patterns
- Boundary proof is static (symbols, linkage, strings), not a runtime network capture.
- Docs facts are pinned in `check_docs()` so they cannot silently drift.
- Test-only seams are guarded under `LF_MACOS_HOST_TESTING` and excluded from the product build.

### Integration Points
- `scripts/check-macos-player.sh` — add boundary assertions and docs pins.
- `docs/native-macos-host.md` — complete the contract prose.
- `tests/installed-macos-host/` — any additional boundary fixture.

</code_context>

<specifics>
## Specific Ideas

- The boundary claim must be about the shipped binary, not the test build: the test route and seams must be absent from the product.
- Documentation must name every excluded surface explicitly, not only imply it.

</specifics>

<deferred>
## Deferred Ideas

- Any new product capability, UI, upload/network/telemetry surface, or configurable retention — out of scope.
- Public release, tag, or hosted qualification — not created by this milestone.

</deferred>
