# Roadmap: GabbaBoy Core Profiles

## Milestones

- 🚧 **v1.5 — GabbaBoy CGB MBC5 Battery-Backed Save Persistence** — Plans 06-01 and 06-02 source evidence passed; Plan 06-03 installed-consumer qualification is next.
- ✅ **v1.4 — GabbaBoy CGB Profile Current-Baseline Requalification** — completed 2026-11-15; see [roadmap](milestones/v1.4-ROADMAP.md), [requirements](milestones/v1.4-REQUIREMENTS.md), [audit](milestones/v1.4-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.4-phases/).
- ✅ **v1.3 — DMG MBC5 Battery-Backed Save Persistence** — completed 2026-11-14; see [roadmap](milestones/v1.3-ROADMAP.md) and [audit](milestones/v1.3-MILESTONE-AUDIT.md).
- ✅ **v1.2 — DMG Battery-Backed Save Persistence** — archived with bounded planning/traceability debt; see [roadmap](milestones/v1.2-ROADMAP.md) and [audit](milestones/v1.2-MILESTONE-AUDIT.md).
- ✅ **v1.1 — CGB-CPU-E Profile Qualification** — see [roadmap](milestones/v1.1-ROADMAP.md) and [audit](milestones/v1.1-MILESTONE-AUDIT.md).
- ✅ **v1.0 — Game Boy DMG Profile Qualification** — see [roadmap](milestones/v1.0-ROADMAP.md) and [audit](milestones/v1.0-MILESTONE-AUDIT.md).

## Completed phase detail

<details>
<summary>✅ v1.4 — GabbaBoy CGB Profile Current-Baseline Requalification (Phase 5) — completed 2026-11-15</summary>

- [x] Phase 5: CGB Profile Current-Baseline Requalification (6/6 plans) — current-source and relocated-installed consumer qualification passed for the selected local macOS arm64 route.

The milestone audit passed all eight requirements, the one phase, five integration paths, and four end-to-end flow families with no in-scope gaps or technical debt. The canonical route passed 67/67 CTests, 80/80 required-result rows, and all 19 installed GabbaBoy consumer cases. Qualification remains limited to the pinned CGB-CPU-E software model and generated fixtures on local macOS arm64. No release, product tag, or publication was produced. See the [archived roadmap](milestones/v1.4-ROADMAP.md), [requirements](milestones/v1.4-REQUIREMENTS.md), [audit](milestones/v1.4-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.4-phases/).

</details>

## Current focus

v1.5 extends the existing host-owned save workflow to one generated native-CGB MBC5 type `$1B` cartridge with a 32 KiB ROM and exactly 8 KiB battery RAM. A host can preserve guest-written progress, close the process, and restore that progress before the next process advances the guest. The selected evidence target is local macOS arm64 against pinned GabbaBoy v0.3.0, through public source and relocated installed consumers. See [requirements](REQUIREMENTS.md) and [research](research/v1.5-cgb-mbc5-battery/SUMMARY.md).

## Phases

Phase numbering continues from the archived v1.4 Phase 5.

- [ ] **Phase 6: CGB MBC5 Battery Save and Restart** — Preserve and restore the selected CGB cartridge's progress through public source and installed consumers, with refusal-safe media and host-save handling.

## Phase Details

### Phase 6: CGB MBC5 Battery Save and Restart

**Goal**: A LibFuturo host can preserve and restore the selected generated native-CGB MBC5 cartridge's progress across processes through the public source and relocated installed package, while invalid media and failed save replacement preserve the guest and prior save.
**Depends on**: Phase 5 (complete and archived); reuses the qualified DMG MBC5 save pattern from Phase 4. No unrelated external gate blocks this phase.
**Requirements**: PROFILE-10, CONTENT-04, MEDIA-05, MEDIA-06, SAVE-07, SAVE-08, SAVE-09, CONS-06, COMPAT-06, CHECK-02, DOC-06
**Success Criteria** (what must be TRUE):
  1. A public consumer can query the CGB battery behavior and load the exact native-CGB `$1B`/32 KiB ROM/8 KiB RAM fixture; unsupported neighboring topologies and compatibility-mode battery content are refused before replacing an active guest. (PROFILE-10, CONTENT-04)
  2. The consumer can copy and import all 8,192 bytes using a CGB-specific media identity and the established generation/import-order contract; an independent full-span oracle checks initial and guest-written bytes, and invalid media calls preserve guest state and caller outputs as promised. (MEDIA-05, MEDIA-06)
  3. A fresh process can validate and restore a consumer-owned save before positive guest advancement, observe restored progress, and reach a second independent checkpoint; malformed or mismatched records and a controlled pre-rename failure preserve the prior complete save and usable guest. (SAVE-07, SAVE-08, SAVE-09)
  4. Source and relocated installed consumers independently pass that same journey and refusal controls on local macOS arm64, with matching exact-source/core/fixture/package/consumer identities and checkout/build access denied for installed execution; canonical evidence validation rejects missing, failed, skipped, or stale results. (CONS-06, CHECK-02)
  5. Existing DMG and CGB playback/save consumers and compatibility regressions retain their behavior with optional/default-off packaging, the public API/ABI, and the dependency pin preserved; support guidance describes only the tested topology, ownership, ordering, evidence, and recovery limits. (COMPAT-06, DOC-06)
**Plans**: Four plans / eight tasks, independently reviewed; see [06-01](phases/06-cgb-mbc5-battery-save-and-restart/06-01-PLAN.md), [06-02](phases/06-cgb-mbc5-battery-save-and-restart/06-02-PLAN.md), [06-03](phases/06-cgb-mbc5-battery-save-and-restart/06-03-PLAN.md), and [06-04](phases/06-cgb-mbc5-battery-save-and-restart/06-04-PLAN.md). The [validation map](phases/06-cgb-mbc5-battery-save-and-restart/06-VALIDATION.md) covers all plan tasks and v1.5 requirements.
- [x] 06-01-PLAN.md
- [x] 06-02-PLAN.md
- [ ] 06-03-PLAN.md
- [ ] 06-04-PLAN.md

### Acceptance and execution boundaries

- Before a dependency-heavy build or long native route, check fixture/header literals and checksum, exact mode/topology/media extent, staged fixture/oracle headers, and compile the changed consumer object against the exact source. Run focused media and save/refusal cases before `./scripts/check.sh`.
- Record the first failing stage. Repair its cause before resuming the scoped route once; do not repeat broad checks without new evidence. The spent v1.4 one-time requalification is historical and does not supply v1.5 evidence or another v1.4 run.
- Compare the complete RAM span against independently authored expected bytes. Restore in a fresh process before its first positive advance, and keep guest generation separate from host save revision and durable acknowledgment.
- Use the existing per-process path-denial mechanism or isolated scratch fixtures. Never change live checkout or build permissions. Launch automated native checks in the background and verify attributable processes finish.
- Preserve the dirty shared tree. Existing dirty consumer/fixture/build/document edits are unverified inputs, not v1.5 implementation or qualification. Bind final reports to the actual tested source and installed artifacts.
- Retain the existing CI topology; change it only when measured timings show a real benefit. Run the established API 8 compatibility route sequentially. Hosted qualification is outside this milestone.

### Scope limits

This phase does not qualify other cartridge types or ROM/RAM geometries, larger bank behavior, compatibility-mode battery saves, RTC/rumble, snapshots, a LibFuturo save-file API, crash/power-loss durability, cross-process locking, retail-game or hardware/perceptual compatibility, browser/other-platform/hosted support, or software release/tag/publication. v1.4 remains archived with its original playback-only evidence.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 6. CGB MBC5 Battery Save and Restart | v1.5 | 2/4 | In Progress | — |

**Next command:** `$gsd-execute-phase 6 --ws gabbaboy` — continue with Plan 06-03's staged relocated-installed consumer and paired-evidence qualification.
