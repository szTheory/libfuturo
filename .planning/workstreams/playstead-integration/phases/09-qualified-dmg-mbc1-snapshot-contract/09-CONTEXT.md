# Phase 9: Qualified DMG MBC1 Snapshot Contract - Context

**Gathered:** 2026-11-16
**Status:** Ready for planning
**Source:** PRD Express Path (.planning/workstreams/playstead-integration/REQUIREMENTS.md)

<domain>
## Phase Boundary

Expose and qualify the existing public LibFuturo snapshot API for exactly one optional GabbaBoy route: `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, a generated 32 KiB DMG ROM with MBC1 type `$03`, 8 KiB battery RAM, and no RTC. Hosts must be able to discover support, query the opaque extent, capture and restore state, and receive safe, mutation-free refusals for unsupported content or invalid/incompatible snapshots. Preserve existing save behavior and all other qualified routes.

This phase ends at the Phase 9 snapshot contract and its canonical regressions. The fresh-process R2/R3 journey belongs to Phase 10; relocated installed proof and adopter guidance belong to Phase 11. This is local macOS arm64 qualification only.

</domain>

<decisions>
## Implementation Decisions

### Selected profile and compatibility boundary
- Support only `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` and the generated 32 KiB DMG MBC1 type `$03`, 8 KiB battery RAM, no-RTC topology.
- Snapshot support remains optional and default-off. Other loaded content and unsupported operations report `LF_UNSUPPORTED` without mutation.
- A matching restore requires the exact qualified LibFuturo build, pinned GabbaBoy source/build, profile and configuration, native state format, content identity, and exact bounds.

### Snapshot API behavior
- Use the existing public snapshot API with caller-owned storage and exact opaque extent.
- Sizing and capture do not advance guest execution. Insufficient capacity leaves the complete destination and machine unchanged.
- Reject malformed, truncated, over-limit, wrong-build, wrong-profile, wrong-configuration, and wrong-content snapshots before publishing outputs or mutating native state, adapter continuation, guest media, or generation.
- Preserve current GabbaBoy DMG battery-save behavior, CGB behavior, other qualified routes, and unsupported declarations.

### Scope and adoption boundary
- This phase delivers an SDK capability for one exact GabbaBoy route. It does not perform a Playstead cutover or edit the Playstead repository.
- Do not claim mGBA save/state interoperability or broad Game Boy compatibility.
- Keep the trusted in-process core model; no crash isolation or sandboxing is introduced.
- Do not add a Player frontend, other cartridge/CGB/core/platform routes, a stable cross-build state format, crash/power-loss durability, hosted CI, release, tag, publication, hardware, or non-macOS qualification.

### the agent's Discretion
- Choose the smallest adapter implementation and test-support changes that satisfy the locked contract using established repository patterns.
- Select exact malformed and incompatibility vectors, limits, independent oracles, and executable local macOS arm64 verification commands. Keep negative controls attributable to the required failure class.
- Keep tests and evidence at the public consumer boundary where practical, and avoid test-only APIs or unsupported claims.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Requirements, scope, and workflow
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — approved milestone requirements, exclusions, and phase ownership.
- `.planning/workstreams/playstead-integration/ROADMAP.md` — Phase 9 goal, dependencies, and success criteria.
- `.planning/PROJECT.md` — accepted project architecture and public contract direction.
- `.planning/WORKFLOW.md` — maintainer workflow, safety, verification, and handoff rules.

### Public contract and profile
- `include/libfuturo/libfuturo.h` — public snapshot API and its ownership, sizing, capture, restore, and error contracts.
- `docs/contract.md` — canonical LibFuturo API semantics, including snapshot contract requirements LC-SNAPSHOT-01 through LC-SNAPSHOT-05.
- `docs/gabbaboy-profile.md` — LibFuturo's profile declarations and qualified GabbaBoy boundaries.
- `docs/support/gabbaboy-cgb-v1.md` — current GabbaBoy support record and CGB non-support boundary to preserve.

### Adapter, fixtures, and consumer regressions
- `src/gabbaboy_adapter.c` — current GabbaBoy adapter, including save behavior and snapshot support/refusal paths.
- `tests/installed-consumer/gabbaboy_session.c` — public-consumer GabbaBoy session and existing controls.
- `tests/installed-consumer/gabbaboy_fixture.h` — generated DMG/CGB fixture definitions and expected identity data.
- `tests/fixtures/gabbaboy/README.md` — lawful generated fixture topology and provenance.
- `tests/installed-consumer/CMakeLists.txt` — installed-consumer targets and existing test wiring.
- `CMakeLists.txt` — feature configuration and canonical local test targets.

### Pinned upstream state contract
- `https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/include/gabbaboy/gabbaboy.h` — exact pinned upstream public state API.
- `https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/state-format.md` — exact pinned upstream native state format and compatibility boundary.

</canonical_refs>

<specifics>
## Specific Ideas

- Keep the machine snapshot distinct from the host-managed durable game-save revision. This phase establishes snapshot behavior; the R2/R3 persistence journey is Phase 10.
- Treat native GabbaBoy state as opaque and identity-bound. Do not imply portability to mGBA or across arbitrary builds.
- Use generated fixtures and independent literal expectations; do not introduce commercial ROM/BIOS data.

</specifics>

<deferred>
## Deferred Ideas

- Fresh-process R2/R3 continuation and explicit save commit/reopen verification — Phase 10.
- Relocated installed consumer qualification and public adoption/support guidance — Phase 11.
- Playstead runtime integration, broader Game Boy support, other platforms, a Player frontend, portable snapshots, and abrupt-exit recovery — future requirements or out of scope in the approved requirements.

</deferred>

---

*Phase: 09-qualified-dmg-mbc1-snapshot-contract*
*Context gathered: 2026-11-16 via PRD Express Path*
