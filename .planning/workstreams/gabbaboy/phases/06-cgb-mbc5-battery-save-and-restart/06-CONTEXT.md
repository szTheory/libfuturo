# Phase 6: CGB MBC5 Battery Save and Restart - Context

**Gathered:** 2026-11-15  
**Status:** Ready for planning

<domain>
## Phase Boundary

Extend the optional GabbaBoy CGB profile to one generated native-CGB MBC5 `$1B` cartridge with a 32 KiB ROM and exactly 8 KiB battery RAM. Through the public media-copy/import boundary, let the host save guest-written progress and restore it in a fresh process before guest advancement. Prove exact admission, identity, full-span behavior, refusal preservation, save replacement recovery, source and relocated-installed consumer behavior, compatibility, and bounded documentation on local macOS arm64.

The phase does not add generic CGB battery support, other cartridge geometries or peripherals, compatibility-mode battery saves, snapshots, a LibFuturo filesystem/save API, crash or power-loss durability, other platforms, hosted qualification, release, or publication. v1.4 remains archived with its original ROM-only playback evidence.
</domain>

<decisions>
## Implementation Decisions

### Content, profile, and media identity
- **D-01:** Admit only a generated native-CGB cartridge with type `$1B`, ROM-size code `$00` (32 KiB), RAM-size code `$02` (8 KiB), the battery flag, no RTC/rumble, and native CGB execution. Reject compatibility-mode battery media and unsupported neighbors before replacing an active guest.
- **D-02:** Give CGB MBC5 media an identity distinct from DMG MBC5. Report behavior revision 2 for the newly supported CGB battery-media behavior; preserve API revision, public struct layouts, enum values, profile ID, and configuration ID.
- **D-03:** Reuse `lf_copy_media` and `lf_import_media`, the exact 8,192-byte extent, and the established generation/import-order contract. Keep media buffers and all save-envelope/file/replacement ownership with the host consumer.

### Persistence and refusal behavior
- **D-04:** Save the full guest-written span using the existing consumer-owned record pattern. Validate record content, profile/configuration, content identity, media identity, exact extent, and digest before import. Restore in a new process before the first positive advance and prove a second independent literal checkpoint.
- **D-05:** Invalid media or records must preserve the active guest and prior complete host save wherever the existing contracts promise preservation. Include one controlled pre-rename replacement failure; make no crash, power-loss, or cross-process-locking claim.

### Qualification and compatibility
- **D-06:** Qualify the same generated fixture and independent full-span oracle through source and relocated installed consumers on local macOS arm64, binding the reports to the exact LibFuturo source, pinned GabbaBoy source, fixture, installed artifacts, and consumers. Installed execution must deny checkout/build access without changing live permissions.
- **D-07:** Preserve optional/default-off packaging, existing DMG ROM-only/MBC1/MBC5 saves, CGB ROM-only and compatibility playback, API 7/default-off, Muhtari API 8 regressions, and existing CI topology absent measured evidence of benefit.
- **D-08:** Before long native work, verify generated header/checksum, native mode, topology and battery extent; compile the changed consumer object and staged headers; run focused media/refusal checks. Record the first failing stage, fix its cause, then resume only that scoped route once. The v1.4 requalification authorization is spent and supplies no v1.5 evidence.

### The agent's Discretion
- Organize fixture builders, oracle helpers, controlled failure injection, report rows, and CTest wiring around existing patterns while retaining every acceptance boundary.
- Choose deterministic generated guest instructions and independent byte literals that demonstrate erased RAM and guest-written progress. Use the cheapest exact-source preflight that catches fixture, interface, or report errors before the canonical route.
- Keep the final support description and result schema concise and bind each claim to actual current-source and installed evidence.
</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope, requirements, and process
- `.planning/WORKFLOW.md` — rolling progress, short preflights, shared-tree safety, test ownership, and CI efficiency.
- `.planning/workstreams/gabbaboy/ROADMAP.md` — Phase 6 goal, five observable success criteria, execution boundaries, and scope limits.
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` — exact v1.5 contract and one-phase traceability.
- `.planning/workstreams/gabbaboy/research/v1.5-cgb-mbc5-battery/SUMMARY.md` — synthesized capability, workflow, architecture, pitfalls, and evidence gaps.
- `.planning/workstreams/gabbaboy/research/v1.5-cgb-mbc5-battery/ARCHITECTURE.md` — adapter, identity, media, fixture, consumer, and report seams.
- `.planning/workstreams/gabbaboy/research/v1.5-cgb-mbc5-battery/PITFALLS.md` — exact boundaries, oracle independence, restore ordering, and cheap-preflight controls.
- `.planning/workstreams/gabbaboy/milestones/v1.4-MILESTONE-AUDIT.md` — archived completion and explicit limit: v1.4 qualified CGB playback only.
- `.planning/workstreams/gabbaboy/milestones/v1.4-REQUIREMENTS.md` — preserved CGB ROM-only scope and prior exclusions.

### Existing save behavior and public boundary
- `.planning/workstreams/gabbaboy/milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md` — host-owned save envelope, fresh-process restore, refusal, and controlled replacement pattern for DMG MBC1.
- `.planning/workstreams/gabbaboy/milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md` — DMG MBC5 media and persistence pattern; does not establish CGB support.
- `include/libfuturo/libfuturo.h` — public profile and caller-buffered media ownership/import contract.
- `src/gabbaboy_adapter.c` — content admission, loaded media identity/generation, and public copy/import implementation.
- `build/gabbaboy/_deps/gabbaboy-src/docs/cartridge-and-saves.md` — pinned GabbaBoy v0.3.0 cartridge and battery API contract; capability evidence only.

### Consumer, fixtures, and evidence route
- `tests/installed-consumer/gabbaboy_session.c` — public consumer journeys and refusal controls; current dirty CGB playback edits are not v1.5 qualification evidence.
- `tests/installed-consumer/gabbaboy_fixture.h` — generated project fixture builders; current dirty changes are unqualified.
- `tests/installed-consumer/gabbaboy_oracle.h` — independent output oracle patterns.
- `tests/installed-consumer/relocate-gabbaboy.sh` — installed-consumer staging and per-process checkout/build denial.
- `cmake/ValidateGabbaBoyResults.cmake` — source/installed result and identity checks.
- `scripts/check.sh` — canonical local qualification route and required evidence aggregation.
- `tests/fixtures/gabbaboy/README.md` — generated fixture provenance and support boundaries; current dirty changes are unqualified.
- `docs/support/gabbaboy-cgb-v1.md` — current CGB support claim; current dirty link-only changes are not new qualification evidence.

No external specification is needed; implementation uses the accepted requirements and pinned core contract above.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The committed adapter already admits DMG MBC5 `$1B` battery media and uses caller-owned battery copy/import operations; its current CGB admission remains ROM-only.
- Existing MBC1/MBC5 save consumers provide the host-owned envelope, independent oracle, fresh-process restore, refusal, and controlled pre-rename patterns.
- The relocation route stages consumer headers and uses a per-process deny profile; preserve it and never change checkout/build permissions.

### Established Patterns
- Profile and dependency remain optional/default-off, with public consumers using `lf_*` only.
- Probe candidate content before replacing the active guest; preflight identities and exact extents before mutating media.
- Reports bind tested source, core, fixture, installed package, and consumer outputs; required checks reject stale or missing evidence.

### Integration Points
- CGB MBC5 acceptance and identity selection connect in `src/gabbaboy_adapter.c`; source and installed consumers should exercise the same public media/save workflow.
- The fixture builder, independent full-span oracle, report validators, `CMakeLists.txt`, and `scripts/check.sh` supply test evidence.
- Existing dirty changes across consumer, fixture, build, and documentation files belong to the shared tree and are unqualified inputs; preserve and inspect them before editing.
</code_context>

<specifics>
## Specific Ideas

Use the exact generated `$1B` / `$00` / `$02` header topology. Check all 8,192 bytes against an independent oracle; core export alone is not its own oracle. Keep the host save record independent from guest generation and restore before the new process advances the guest.
</specifics>

<deferred>
## Deferred Ideas

Other cartridge types/geometries, larger MBC5 banks, RTC/rumble, compatibility-mode battery media, snapshots, crash/power-loss guarantees, other targets, broad game compatibility, and publication remain outside this phase.
</deferred>

---

*Phase: 6-cgb-mbc5-battery-save-and-restart*
*Context gathered: 2026-11-15*
