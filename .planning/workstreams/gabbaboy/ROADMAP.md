# Roadmap: GabbaBoy Core Profiles

## Milestones

- ✅ **v1.0 — Game Boy DMG Profile Qualification** — archived; see [roadmap](milestones/v1.0-ROADMAP.md) and [audit](milestones/v1.0-MILESTONE-AUDIT.md).
- ✅ **v1.1 — CGB-CPU-E Profile Qualification** — archived; see [roadmap](milestones/v1.1-ROADMAP.md) and [audit](milestones/v1.1-MILESTONE-AUDIT.md).
- ✅ **v1.2 — DMG Battery-Backed Save Persistence** — archived with bounded planning/traceability debt; see [roadmap](milestones/v1.2-ROADMAP.md) and [audit](milestones/v1.2-MILESTONE-AUDIT.md).
- ✅ **v1.3 — DMG MBC5 Battery-Backed Save Persistence** — completed 2026-11-14; audit records one non-blocking validator-inventory traceability warning; see [roadmap](milestones/v1.3-ROADMAP.md) and [audit](milestones/v1.3-MILESTONE-AUDIT.md).
- 🚧 **v1.4 — GabbaBoy CGB Profile Current-Baseline Requalification** — one phase, Phase 5.

## Phases

<details>
<summary>✅ v1.3 — DMG MBC5 Battery-Backed Save Persistence — completed 2026-11-14</summary>

- [x] Phase 4: DMG MBC5 Battery Save Consumer Proof (4/4 plans) — completed 2026-11-14.

The local macOS arm64 qualification covers one generated 32 KiB MBC5 type `$1B` cartridge with 8 KiB battery RAM. Its audit passed all 11 requirements, one phase, four integration paths, and three end-to-end flows; it records one non-blocking per-test evidence inventory warning. See the [archived requirements](milestones/v1.3-REQUIREMENTS.md), [audit](milestones/v1.3-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.3-phases/).

</details>

### 🚧 v1.4 — GabbaBoy CGB Profile Current-Baseline Requalification (Planning)

**Milestone Goal:** Make the optional CGB profile durable in current LibFuturo source and requalify native-CGB and DMG-compatibility generated fixtures through source-built and relocated-installed consumers on local macOS arm64.

- [ ] **Phase 5: CGB Profile Current-Baseline Requalification (blocked)** - Core source behavior and bounded support guidance are complete; source/installed qualification remains blocked by two required report identity rows.

## Phase Details

### Phase 5: CGB Profile Current-Baseline Requalification
**Goal**: A host can opt into the GabbaBoy CGB-CPU-E profile from current LibFuturo source and installed artifacts, run generated native-CGB and DMG-compatibility fixtures through the public consumer boundary, and rely on the documented limits without changing existing DMG behavior or the public contract.
**Depends on**: Phase 4; this is a current-baseline requalification. The v1.1 archive is historical evidence, and current committed HEAD is DMG-only; the existing dirty CGB implementation, test, and documentation edits must be made durable and qualified as this phase's work.
**Requirements**: PROFILE-09, CONTENT-03, OUTPUT-04, REFUSAL-01, CONS-05, COMPAT-05, CHECK-01, DOC-05
**Success Criteria** (what must be TRUE):
  1. A consumer can enable the optional `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` profile from current source and the installed package, while the default remains off; the profile reports the pinned core/build identity, frame and input semantics, RGB24 video, native stereo audio, cadence, bounds, and supported operations without changing public API, ABI, or enums.
  2. The ROM header alone selects native CGB or DMG-compatibility behavior for the CGB profile, with no separate mode switch; unsupported mode/content and failed replacement leave the previously loaded guest usable.
  3. Source and installed consumers exercise both generated fixtures with expected frame progress, logical input, bounded complete stereo output, deterministic RGB555-to-RGB24 expansion, independent row-stride/capacity/arithmetic checks, and documented refusal behavior that preserves caller spans and guest state where promised.
  4. The canonical local `scripts/check.sh` route requires current-source and relocated-installed results for both fixtures, validates source/core/fixture/package identities and negative controls, and proves the relocated process cannot read or write checkout/build paths; the existing DMG ROM-only, MBC1/MBC5 battery-save, API 7/default-off, and Muhtari API 8 NTSC/PAL regressions pass without changing CI topology.
  5. The profile guide and support ledger describe the selected pinned CGB-CPU-E software model, generated fixtures, RGB24 mapping, and local macOS arm64 evidence, and make the persistence, RTC, snapshot, game-level, hardware/perceptual, browser, other-platform, hosted, and release limits clear.
**Plans:** 2/4 complete; 4/4 attempted. Plans 05-03 and 05-04 have blocked qualification outcomes.

Plans:
**Wave 1**
- [x] 05-01-PLAN.md — Source CGB tracer, fixture output, refusal, and boundary coverage

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 05-02-PLAN.md — Relocated installed consumer evidence and 16-to-19 inventory consistency

**Wave 3** *(Plan 05-02 is complete; Plan 05-04 does not depend on blocked Plan 05-03)*
- [ ] 05-03-PLAN.md — Bounded support guidance and first current-source qualification (blocked: canonical invocation failed; its one-run limit is spent)
- [ ] 05-04-PLAN.md — Separate host-permitted preflight and one canonical qualification invocation (blocked: preflight passed; sole canonical run exited 1 with two required identity rows failed; no retry authorized)

## Requirement Coverage

| Requirement | Owning phase | Status |
|-------------|--------------|--------|
| PROFILE-09 | Phase 5 | Complete |
| CONTENT-03 | Phase 5 | Complete |
| OUTPUT-04 | Phase 5 | Complete |
| REFUSAL-01 | Phase 5 | Complete |
| CONS-05 | Phase 5 | Pending |
| COMPAT-05 | Phase 5 | Pending |
| CHECK-01 | Phase 5 | Pending |
| DOC-05 | Phase 5 | Complete |

All eight v1.4 requirements map exactly once to Phase 5. Qualification is limited to generated fixtures and the pinned software model on local macOS arm64. Short exact-source fixture/load/output preflights precede the canonical route; current timing evidence does not justify CI topology changes.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 4. DMG MBC5 Battery Save Consumer Proof | v1.3 | 4/4 | Complete | 2026-11-14 |
| 5. CGB Profile Current-Baseline Requalification | v1.4 | 2/4 complete; 4/4 attempted | Blocked | - |
