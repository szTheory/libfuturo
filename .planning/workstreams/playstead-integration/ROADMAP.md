# Roadmap: libfuturo

## Milestones

- 📋 **v1.5 Additive Playstead LibFuturo Runtime** — Phases 13–14; implementation is authorized within the recorded limits, with generic persistence ownership in Phase 13 and exact package consumption in Phase 14.
- ✅ **v1.4 Playstead Runtime Integration Architecture Decision** — completed 2026-11-17; one decision-only phase, two plans, nine requirements. See the [archived roadmap](milestones/v1.4-ROADMAP.md), [requirements](milestones/v1.4-REQUIREMENTS.md), and [audit](milestones/v1.4-MILESTONE-AUDIT.md).
- ✅ **v1.3 Playstead GB/MBC1 Snapshot Readiness** — completed 2026-11-17; three phases, eight plans, twelve requirements. See the [archived roadmap](milestones/v1.3-ROADMAP.md), [requirements](milestones/v1.3-REQUIREMENTS.md), and [audit](milestones/v1.3-MILESTONE-AUDIT.md).

## Current Milestone: v1.5 Additive Playstead LibFuturo Runtime

**Goal:** A Playstead user can explicitly start a new session with the qualified LibFuturo DMG MBC1 runtime, persist and reopen its game save and machine snapshot independently, and retain every existing mGBA session and record under its original owner.

The authorized [source and data-model review](research/v1.5-playstead-source-review/SOURCE-REVIEW.md) found concrete Playstead launch and persistence entry points, plus missing runtime ownership in battery-save line keys and manual state selections. The [milestone context](MILESTONE-CONTEXT.md) and [requirements](REQUIREMENTS.md) select the additive route and record its limits. The review describes a heavily uncommitted working tree; it is source observation, not a released build or executed integration result.

**Selected route:** `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, generated or licensed content, exact relocated installed LibFuturo package, local macOS arm64.

**Authority:** The maintainer has authorized Phase 13 Playstead writes and isolated local/server fixture tests and migration-recovery runs. Live-database access, app stand-up, deployment, and release remain out of scope. No mGBA record conversion, aliasing, worker/sandbox, extra profile/platform, hardware, or crash/power-loss claim is selected.

## Phases

Phase numbering continues after Phase 12. Carry `--ws playstead-integration` through every command.

- [ ] **Phase 13: Runtime-Owned Saves and Snapshot Selections** — Add generic runtime-owner dimensions to battery lines, snapshot histories, and selected heads while preserving legacy mGBA records and refusing mismatched operations. Test owner separation with synthetic fixtures; do not claim LibFuturo package adoption.
- [ ] **Phase 14: Explicit LibFuturo Sessions and Installed Continuation** — Let users choose the exact LibFuturo route for new sessions, bind its records to the package Playstead actually consumes, and prove independent save/snapshot continuation through the installed package.

## Phase Details

### Phase 13: Runtime-Owned Saves and Snapshot Selections

**Goal**: A user's battery saves and machine snapshots for the same content remain independently owned and selected by runtime, while existing mGBA sessions, history, and acknowledgments retain their original meaning.
**Depends on**: Completed v1.4 decision and the authorized current-source review; Phase 13 Playstead writes and isolated fixture tests are authorized.
**Requirements**: RUNTIME-02, RECORD-01, RECORD-02, RECORD-03, RECORD-04
**Success Criteria** (what must be TRUE):
  1. Opening an existing session still selects its mGBA runtime, battery-save line, and snapshot selection, with the same saved bytes, revision IDs, and acknowledgments.
  2. For the same content, the user can retain distinct runtime-owned battery-save lines and distinct runtime-owned machine-state histories and manual selections; changing one owner's selection cannot redirect the other owner's record.
  3. New owner resolution uses a runtime-owner key separate from content, slot, and save kind; the schema retains multiple owners without requiring a real LibFuturo consumer in this phase.
  4. Battery saves and whole-machine snapshots remain independently captured, persisted, selected, and recovered; neither record is treated as the other's durable acknowledgment.
  5. Wrong-runtime, wrong-content, and unsupported-profile save/state operations report refusal before changing the selected durable record, its bytes, or its acknowledgment.

**Plans**: 3/4 plans executed
**Wave 1**
- [x] 13-01-PLAN.md — Local owner-scoped battery saves and migration recovery

**Wave 2**
- [x] 13-02-PLAN.md — Server owner-scoped saves/state heads and recovery

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 13-03-PLAN.md — Local owner-scoped snapshots and save/restore separation

**Wave 4** *(blocked on Wave 3 completion)*
- [ ] 13-04-PLAN.md — Local/server refusal controls and final validation

**Execution update (2026-11-18):** Wave 0 refreshed the exact target in [13-WAVE0.md](phases/13-runtime-owned-saves-and-snapshot-selections/13-WAVE0.md). The maintainer accepted the phase-boundary adjustment: Phase 13 implements generic owner-scoped persistence and mGBA preservation using synthetic owner fixtures; Phase 14 owns binding product records to the exact package Playstead consumes. Phase 13's authorized writes and isolated fixture checks may proceed.

**Final-gate update (2026-11-18):** Phase 13 plans 13-01 through 13-03 are complete, and 13-04 owner/refusal behavior passes focused local/server checks and independent review. Two assembled snapshot fixtures were corrected; the post-fix 85-test selection passes. Phase acceptance is still halted: the canonical macOS suite has 21 failures outside those persistence/sync controls, and server `mix precommit` stops at five unrelated formatting files. The raw 102-failure server diagnostic is noncanonical because it bypassed the required browser evidence wrapper; a Phase 24 test also appears to require a different private evidence-root pattern than that wrapper supplies. See [13-04 summary](phases/13-runtime-owned-saves-and-snapshot-selections/13-04-SUMMARY.md) and [validation](phases/13-runtime-owned-saves-and-snapshot-selections/13-VALIDATION.md). Phase 14 remains pending.

### Phase 14: Explicit LibFuturo Sessions and Installed Continuation

**Goal**: A user can explicitly create and reopen a new LibFuturo session for the selected DMG MBC1 route, keeping battery-save progress independent of snapshot rewind and existing mGBA records.
**Depends on**: Phase 13 and explicit Playstead implementation authority.
**Requirements**: RUNTIME-01, RUNTIME-03, JOURNEY-01, JOURNEY-02, JOURNEY-03, JOURNEY-04
**Success Criteria** (what must be TRUE):
  1. The new-session interface offers an explicit LibFuturo choice only for the selected supported route and records that choice before the session can write a save or snapshot.
  2. Every LibFuturo record is bound to the exact core/build, installed package consumed by Playstead, profile/effective configuration, content digest, and relevant save/state format; identity is not inferred from an mGBA manifest or placeholder.
  3. Through the exact relocated installed package, the user can advance the generated or licensed DMG MBC1 game and create its battery-save revision and whole-machine snapshot without source-checkout or build-tree access.
  4. After orderly close, fresh runtime sessions reopen and restore that session's battery save and snapshot through the same exact owner and content identity, with independently observable guest continuation.
  5. Loading an earlier snapshot preserves the newer selected battery-save revision and acknowledgment until the user explicitly selects a replacement; the complete journey and negative controls preserve all pre-existing mGBA records.

**Plans**: TBD
**UI hint**: yes

## Progress

**Execution order:** Phase 13 → Phase 14. Phase 13 writes/tests are authorized; Phase 14 product operational runs remain outside the current scope.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 13. Runtime-Owned Saves and Snapshot Selections | 3/4 | Halted at final gates | 2026-11-18 |
| 14. Explicit LibFuturo Sessions and Installed Continuation | 0/TBD | Not started | — |

**Coverage:** All 11 v1.5 requirements map exactly once: five to Phase 13 and six to Phase 14. No requirement is implemented or verified by creating this roadmap.

## Archived Milestones

<details>
<summary>✅ v1.4 Playstead Runtime Integration Architecture Decision — completed 2026-11-17</summary>

- [x] Phase 12: Runtime and State-Identity Architecture Decision — 2/2 plans, 9/9 requirements verified. This phase produced an ADR only; it did not inspect or modify a Playstead checkout or implement a runtime.

</details>

<details>
<summary>✅ v1.3 Playstead GB/MBC1 Snapshot Readiness — completed 2026-11-17</summary>

- [x] Phases 9–11: snapshot contract, fresh-process save-revision separation, and relocated installed qualification. See the [v1.3 archive](milestones/v1.3-ROADMAP.md) for phase details.

</details>

## Current Focus

Phase 13 owner-scoped persistence and focused preservation/refusal tests are implemented and reviewed. Resume `$gsd-execute-phase 13 --ws playstead-integration` after the unrelated target-wide format and suite failures recorded in the Phase 13 validation are resolved; Phase 14 product operations remain outside the current authorization.
