# Phase 4: DMG MBC5 Battery Save Consumer Proof - Context

**Gathered:** 2026-11-14  
**Status:** Ready for planning  
**Source:** PRD Express Path (.planning/workstreams/gabbaboy/REQUIREMENTS.md)

<domain>
## Phase Boundary

Qualify one generated 32 KiB DMG MBC5 cartridge (type `$1B`, ROM-size code `$00`, RAM-size code `$02`) with 8 KiB battery RAM through LibFuturo's existing media-copy/import API. Prove the host-owned save and fresh-process restore journey through a source-built consumer and a relocated installed consumer on local macOS arm64. This is a software qualification for the selected fixture, not broad MBC5, game, hardware, platform, or release support.

</domain>

<decisions>
## Implementation Decisions

### Profile and content
- Keep `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, the GabbaBoy v0.3.0 pin, optional/default-off packaging, and the public API/ABI unchanged.
- Increment the DMG profile's existing `behavior_revision` from 2 to 3 to identify the added MBC5 battery behavior; keep `api_revision` at 1 and preserve public struct/enum layouts and MBC1 behavior.
- Accept only the selected generated DMG MBC5 `$1B` fixture with 32 KiB ROM and 8 KiB RAM; refuse unsupported MBC5 types/geometries without replacing the active guest.
- Report the selected profile's bounded battery-media capability, exact topology, and caller ownership.

### Media and save behavior
- Use existing `lf_copy_media` / `lf_import_media`; copy exactly 8,192 bytes into independent caller storage and expose a mapper-specific media identity, extent, and profile-defined guest generation.
- Validate identity and extent before mutation. Refused imports preserve live guest/media and caller outputs, and import remains at the established pre-advance boundary.
- Keep save envelopes, replacement operations, and durable acknowledgments in the consumer. A fresh process validates before import, imports before positive guest advance, observes restored progress, then reaches a second independent literal checkpoint.
- Reject malformed, truncated, wrong-content, wrong-profile/configuration, wrong-media-identity, wrong-extent, and wrong-payload records before import. A controlled pre-rename failure proves orderly replacement recovery only.

### Consumers, evidence, and compatibility
- Prove the same selected journey and refusal controls from source and a relocated installed package. Bind evidence to exact source, generated fixture/license, installed package, consumer artifacts, media identity, and independent oracle; deny the relocated consumer access to checkout/build paths.
- Keep GabbaBoy default-off, ROM-only and MBC1 `$03`, API 7/default-off, and Muhtari API 8 NTSC/PAL regressions intact. Do not change public structs, enums, API revision, dependency surface, or CI job topology.
- Update the GabbaBoy guide and support record with exact fixture provenance/layout, caller ownership, import ordering, local macOS arm64 evidence, and explicit limits.
- Keep the pre-existing dirty CGB implementation and all unrelated shared-worktree changes out of Phase 4 edits, evidence identities, and commits. Never clean/reset the shared worktree or alter live checkout/build permissions for isolation. If a shared source file needs a Phase 4 change, isolate and stage only Phase 4 hunks; prove the selected committed source independently of the dirty CGB diff.
- Run short fixture/load/media preflights before the several-minute canonical local route. Use local macOS arm64 only; no new CI jobs or speculative performance changes.

### the agent's Discretion
- Choose the minimal private implementation and test organization that satisfies the locked behavior while preserving the existing public boundary.
- Choose precise internal test names, temporary-path layout, and evidence field encoding, provided the saved contract remains host-owned and evidence rejects missing, failed, skipped, or mismatched results.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project and workflow constraints
- `AGENTS.md` — project-owned scope, dirty-worktree safety, and local verification rules.
- `.planning/WORKFLOW.md` — workstream routing, agent-run verification, preflight, and evidence-led CI rules.
- `.planning/PRODUCT-ROADMAP.md` — selected rolling priority and independent workstream gates.

### Phase requirements and roadmap
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` — all eleven v1.3 acceptance requirements and exclusions.
- `.planning/workstreams/gabbaboy/ROADMAP.md` — Phase 4 goal, requirements mapping, and observable success criteria.
- `.planning/workstreams/gabbaboy/STATE.md` — accepted milestone decisions and dirty-worktree constraint.

### MBC5 research and prior save journey
- `.planning/workstreams/gabbaboy/research/v1.3-mbc5/SUMMARY.md` — selected topology, source findings, and verification guidance.
- `.planning/workstreams/gabbaboy/research/v1.3-mbc5/ARCHITECTURE.md` — proposed consumer/media boundary and evidence identity.
- `.planning/workstreams/gabbaboy/research/v1.3-mbc5/PITFALLS.md` — known implementation and verification hazards.
- `.planning/workstreams/gabbaboy/milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md` — prior source/installed MBC1 save route and local measurements.
- `docs/bootstrap/architecture.md` — ownership, lifetimes, and media semantics.
- `docs/bootstrap/verification.md` — consumer-boundary, independent-oracle, and negative-control expectations.

</canonical_refs>

<specifics>
## Specific Ideas

- The most valuable near-term result is one MBC5 `$1B` / 8 KiB save flow through the existing public media API; no Muhtari capability is needed.
- Use independent full-span expected literals rather than treating a save written by the consumer as its own oracle.
- The MBC5 emulator corpus does not establish RAM behavior; LibFuturo's generated-fixture route is the qualification.
- Preserve the prior MBC1 save route and check API 8 sequentially after the canonical local route, as already recorded in Phase 4 requirements.

</specifics>

<deferred>
## Deferred Ideas

Other MBC5 types/geometries and bank layouts, `$1E` rumble, MBC2/MBC3, RTC catch-up, CGB battery media, snapshots, other platforms, hosted qualification, crash or power-loss durability, public save formats, retail-game or hardware claims, API/ABI changes, new dependencies/jobs, and release/tag/publication work are excluded.

</deferred>

---

*Phase: 04-dmg-mbc5-battery-save-consumer-proof*  
*Context gathered: 2026-11-14 via PRD Express Path*
