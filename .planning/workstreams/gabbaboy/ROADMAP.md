# Roadmap: libfuturo

## v1.3 — GabbaBoy DMG MBC5 Battery-Backed Save Persistence

**Workstream:** `gabbaboy`  
**Selected:** 2026-11-14  
**Scope:** One generated DMG MBC5 type `$1B` cartridge with 32 KiB ROM and 8 KiB battery RAM, qualified through source-built and relocated installed public consumers on local macOS arm64.

## Overview

A host integrator can use the existing optional/default-off `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` profile to copy MBC5 battery RAM into host-owned storage, validate and restore it before guest work in a fresh process, and observe continued progress. LibFuturo reuses the established `lf_copy_media` / `lf_import_media` boundary; the host owns the save envelope, file operations, replacement, and acknowledgment. Acceptance is one vertical consumer outcome covering exact content admission, full-span media behavior, restart and refusal/recovery cases, relocated-package evidence, compatibility, and guidance.

The scope retains the pinned GabbaBoy v0.3.0 dependency, public API/ABI, and existing CI topology. Only generated type `$1B`, ROM-size code `$00`, RAM-size code `$02` is selected; other MBC5 shapes, rumble, CGB battery media, other platforms, and crash or power-loss guarantees remain unsupported. The worktree already contains an uncommitted CGB implementation diff; it is not the committed baseline and is excluded from v1.3 changes, evidence identities, and commits. Never alter live checkout/build permissions for isolation; use the existing per-process deny profile. Run short fixture/load/media preflights before the several-minute canonical check. See the [research summary](research/v1.3-mbc5/SUMMARY.md) and [requirements](REQUIREMENTS.md) for the evidence basis and exact boundaries.

## Phases

- [x] **Phase 4: DMG MBC5 Battery Save Consumer Proof** - A host preserves and restores the selected generated MBC5 game's battery progress through source and relocated-installed public consumers, with refusal-safe operations and bounded local evidence. (completed 2026-11-14)

## Phase Details

### Phase 4: DMG MBC5 Battery Save Consumer Proof

**Goal**: A host integrator can preserve and restore progress from the one supported GabbaBoy DMG MBC5 battery cartridge using the existing LibFuturo media API, with exact ownership and identity, refusal-safe behavior, and reproducible source and relocated-installed evidence.
**Depends on**: Completed GabbaBoy v1.0 Phase 1, v1.1 Phase 2, and v1.2 Phase 3; specifically, the existing DMG profile, media API, and MBC1 save journey.
**Requirements**: PROFILE-08, CONTENT-02, MEDIA-03, MEDIA-04, SAVE-04, SAVE-05, SAVE-06, CONS-04, COMPAT-04, CI-03, DOC-04
**Success Criteria** (what must be TRUE):
  1. A consumer can query the existing DMG profile and load the generated 32 KiB MBC5 `$1B` / 8 KiB RAM cartridge; unsupported MBC5 types or geometries are refused without replacing a usable active guest, and the profile describes the bounded media capability and caller ownership without changing the public API/ABI.
  2. A consumer can copy exactly 8,192 bytes into independent caller-owned storage and import only matching MBC5 media identity and extent at the established pre-advance boundary; independent full-span literals establish guest-written contents, and rejected calls preserve live guest/media and caller outputs.
  3. A source-built consumer commits fixture-derived progress in host-owned storage; a fresh process validates the envelope before import, imports before positive guest advancement, observes the restored checkpoint, and reaches a second independent literal checkpoint. Malformed or mismatched records are rejected before import, and a controlled pre-rename failure leaves the previous complete record restorable by a fresh process.
  4. The same journey and refusal controls pass through a relocated installed consumer with evidence bound to exact source, generated fixture/license, installed package, consumer artifacts, media identity, and oracle; the relocated process cannot access checkout/build paths, and missing, failed, skipped, or mismatched evidence cannot satisfy the canonical local route.
  5. The canonical local checks retain default-off packaging, ROM-only and MBC1 `$03` behavior, API 7/default-off and Muhtari API 8 NTSC/PAL regressions without a new job or public API/ABI revision; the GabbaBoy guide and support record state the exact fixture, ownership, import ordering, local macOS arm64 evidence, and limits. Short fixture/load/media preflights run before the several-minute canonical route; no crash/power-loss, hardware, retail-game, broad MBC5, hosted, or other-platform claim is made.

**Plans**: 4/4 plans complete
**Wave 1**
- [x] 04-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 04-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 04-03-PLAN.md

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 04-04-PLAN.md

## Requirement Coverage

| Requirement | Owning phase | Status |
|-------------|--------------|--------|
| PROFILE-08 | Phase 4 | Complete |
| CONTENT-02 | Phase 4 | Complete |
| MEDIA-03 | Phase 4 | Complete |
| MEDIA-04 | Phase 4 | Complete |
| SAVE-04 | Phase 4 | Complete |
| SAVE-05 | Phase 4 | Complete |
| SAVE-06 | Phase 4 | Complete |
| CONS-04 | Phase 4 | Complete |
| COMPAT-04 | Phase 4 | Complete |
| CI-03 | Phase 4 | Complete |
| DOC-04 | Phase 4 | Complete |

All 11 requirement IDs present in the active v1.3 requirements file map exactly once to Phase 4, with no orphaned or duplicated requirements.

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 4. DMG MBC5 Battery Save Consumer Proof | 4/4 | Complete    | 2026-11-14 |
