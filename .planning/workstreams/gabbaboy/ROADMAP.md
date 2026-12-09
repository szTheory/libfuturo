# Roadmap: GabbaBoy Core Profiles

## Milestones

- ✅ **v1.6 — GabbaBoy CGB MBC1 Battery-Backed Save Persistence** — completed 2026-11-19; audit passed 11/11 requirements, 1/1 phase, 9/9 integration connections, and 5/5 end-to-end flows. See the [archived roadmap](milestones/v1.6-ROADMAP.md), [requirements](milestones/v1.6-REQUIREMENTS.md), [audit](milestones/v1.6-MILESTONE-AUDIT.md), and [Phase 7 evidence](phases/07-cgb-mbc1-battery-save-and-restart/).
- ✅ **v1.5 — GabbaBoy CGB MBC5 Battery-Backed Save Persistence** — completed 2026-11-15; audit passed for the bounded local macOS arm64 scope. See the [archived roadmap](milestones/v1.5-ROADMAP.md), [requirements](milestones/v1.5-REQUIREMENTS.md), [audit](milestones/v1.5-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.5-phases/).
- ✅ **v1.4 — GabbaBoy CGB Profile Current-Baseline Requalification** — completed 2026-11-15; see [roadmap](milestones/v1.4-ROADMAP.md), [requirements](milestones/v1.4-REQUIREMENTS.md), [audit](milestones/v1.4-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.4-phases/).
- ✅ **v1.3 — DMG MBC5 Battery-Backed Save Persistence** — completed 2026-11-14; see [roadmap](milestones/v1.3-ROADMAP.md) and [audit](milestones/v1.3-MILESTONE-AUDIT.md).
- ✅ **v1.2 — DMG Battery-Backed Save Persistence** — archived with bounded planning/traceability debt; see [roadmap](milestones/v1.2-ROADMAP.md) and [audit](milestones/v1.2-MILESTONE-AUDIT.md).
- ✅ **v1.1 — CGB-CPU-E Profile Qualification** — see [roadmap](milestones/v1.1-ROADMAP.md) and [audit](milestones/v1.1-MILESTONE-AUDIT.md).
- ✅ **v1.0 — Game Boy DMG Profile Qualification** — see [roadmap](milestones/v1.0-ROADMAP.md) and [audit](milestones/v1.0-MILESTONE-AUDIT.md).

## Current Focus

GabbaBoy v1.6 is complete and archived. Select future GabbaBoy profile work from the [rolling product roadmap](../../PRODUCT-ROADMAP.md); the completed v1.6 scope and evidence remain available in the archive.

## Phases

- [x] **Phase 7: CGB MBC1 Battery Save and Restart** - Preserve and restore the selected cartridge's progress across consumer processes and verify refusal and recovery at the public boundary.

## Phase Details

### Phase 7: CGB MBC1 Battery Save and Restart

**Goal**: LibFuturo hosts can save and restore the selected generated native-CGB MBC1 cartridge's progress across processes while preserving the live guest and prior complete save on invalid input or controlled replacement failure.
**Depends on**: Phase 6 (archived), which established the CGB battery consumer and evidence route. The archived DMG MBC1 phase supplies the earlier mapper-specific save pattern.
**Requirements**: PROFILE-11, CONTENT-05, MEDIA-07, MEDIA-08, SAVE-10, SAVE-11, SAVE-12, CONS-07, COMPAT-07, CHECK-03, DOC-07
**Success Criteria** (what must be TRUE):
  1. A public consumer can identify CGB behavior revision 3 through `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` and load the selected generated native-CGB cartridge with `$143=$80`, `$147=$03`, `$148=$00` (32 KiB ROM), and `$149=$02` (8 KiB battery RAM), with no RTC or rumble. Unsupported neighboring tuples and CGB compatibility-mode battery content are refused before replacing an active guest. (PROFILE-11, CONTENT-05)
  2. Through the public media API, a consumer can copy the full 8,192-byte span into caller-owned storage under `gabbaboy-cgb-mbc1-battery-v1`, with contract-consistent generation and independently specified expected bytes. Exact identity and extent import successfully before positive guest advancement. Invalid identity, extent, capacity or timing is rejected while preserving guest state and caller outputs wherever the contract promises preservation. (MEDIA-07, MEDIA-08)
  3. A host can save guest-written bytes and restore them from a complete, validated record in a fresh process before its first positive guest advance. The restored guest shows progress and reaches a second independently specified literal checkpoint. Malformed, truncated and mismatched records are refused before import, preserving the usable guest and previous complete record. After a controlled pre-rename failure, a fresh process can still restore that previous record. (SAVE-10, SAVE-11, SAVE-12)
  4. Source and relocated installed consumers independently pass the journey and refusal controls on local macOS arm64. The installed process is denied checkout and build access, and reports bind the exact LibFuturo and GabbaBoy sources, fixture and oracle, installation, consumer artifacts and target. The canonical `scripts/check.sh` route rejects missing, failed, skipped or stale evidence. (CONS-07, CHECK-03)
  5. GabbaBoy remains optional and default-off. Existing DMG ROM-only, MBC1 and MBC5, CGB ROM-only, CGB MBC5 and compatibility playback, API 7 and sequential Muhtari API 8 regressions pass without changes to public API/ABI or the dependency pin. The CGB guide, support record and fixture provenance document the exact topology, media identity, host ownership, import ordering and limits of the recorded local qualification and orderly replacement recovery. (COMPAT-07, DOC-07)

**Plans**: 3/3 plans executed

Plans:
- [x] 07-01-PLAN.md — Prove exact native-CGB MBC1 admission, full media and a source-built restart.
- [x] 07-02-PLAN.md — Prove save refusal and recovery through source and isolated installed consumers; all eight focused installed cases passed with child checkout/build/staging reads denied.
- [x] 07-03-PLAN.md — Required-result controls and support wording are complete. Final canonical CTest passed 90/90 and required evidence 103/103; sequential API 8 source/installed CTests passed 17/17 and 7/7 with 2/2 required rows. Earlier report omissions were repaired without weakening validation. See the [qualification record](phases/07-cgb-mbc1-battery-save-and-restart/07-QUALIFICATION.md).

#### Verification order and scope

- Before the longer canonical route, validate the exact generated fixture and literal header, checksum and extent, check staged fixture and oracle inputs, and compile the changed consumer against the exact current source. Run focused media and save/refusal checks first. If a check fails, diagnose the first failing stage and repair its cause before resuming the scoped route.
- Run native checks in the background. Use per-process filesystem denial for relocated execution and keep live checkout and build permissions intact. Bind evidence to actual tested source and artifacts from the shared worktree. Preserve existing CI topology unless measured timings establish a benefit.
- Qualification is limited to one generated fixture on the pinned software core and local macOS arm64. A rejection or behavioral failure in the exact pinned core stops qualification of this route pending a scope decision. Keep other cartridge variants and geometries, compatibility-mode battery saves, RTC, rumble, snapshots, crash or power-loss durability, cross-process locking, retail games, hardware, other platforms, hosted CI and source-ref dispatch, Playstead, and release, tag or publication outside this milestone. Use the existing API/ABI, save envelope and dependencies.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 7. CGB MBC1 Battery Save and Restart | v1.6 | 3/3 | Complete; milestone audit passed | 2026-11-19 |
