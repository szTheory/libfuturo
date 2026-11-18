# Roadmap: libfuturo

## Milestones

- 📋 **v1.5 Additive Playstead LibFuturo Runtime** — Phases 13–14; implementation is authorized within the recorded limits and currently blocked by the package-consumption dependency in Phase 13.
- ✅ **v1.4 Playstead Runtime Integration Architecture Decision** — completed 2026-11-17; one decision-only phase, two plans, nine requirements. See the [archived roadmap](milestones/v1.4-ROADMAP.md), [requirements](milestones/v1.4-REQUIREMENTS.md), and [audit](milestones/v1.4-MILESTONE-AUDIT.md).
- ✅ **v1.3 Playstead GB/MBC1 Snapshot Readiness** — completed 2026-11-17; three phases, eight plans, twelve requirements. See the [archived roadmap](milestones/v1.3-ROADMAP.md), [requirements](milestones/v1.3-REQUIREMENTS.md), and [audit](milestones/v1.3-MILESTONE-AUDIT.md).

## Current Milestone: v1.5 Additive Playstead LibFuturo Runtime

**Goal:** A Playstead user can explicitly start a new session with the qualified LibFuturo DMG MBC1 runtime, persist and reopen its game save and machine snapshot independently, and retain every existing mGBA session and record under its original owner.

The authorized [source and data-model review](research/v1.5-playstead-source-review/SOURCE-REVIEW.md) found concrete Playstead launch and persistence entry points, plus missing runtime ownership in battery-save line keys and manual state selections. The [milestone context](MILESTONE-CONTEXT.md) and [requirements](REQUIREMENTS.md) select the additive route and record its limits. The review describes a heavily uncommitted working tree; it is source observation, not a released build or executed integration result.

**Selected route:** `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, generated or licensed content, exact relocated installed LibFuturo package, local macOS arm64.

**Authority:** The maintainer has authorized Phase 13 Playstead writes and isolated local/server fixture tests and migration-recovery runs. Live-database access, app stand-up, deployment, and release remain out of scope. No mGBA record conversion, aliasing, worker/sandbox, extra profile/platform, hardware, or crash/power-loss claim is selected.

## Phases

Phase numbering continues after Phase 12. Carry `--ws playstead-integration` through every command.

- [ ] **Phase 13: Runtime-Owned Saves and Snapshot Selections** — Keep battery lines, snapshot history, and selected heads under their runtime owner while preserving legacy mGBA records and refusing mismatched operations.
- [ ] **Phase 14: Explicit LibFuturo Sessions and Installed Continuation** — Let users choose the exact LibFuturo route for new sessions and prove independent save/snapshot continuation through the installed package.

## Phase Details

### Phase 13: Runtime-Owned Saves and Snapshot Selections

**Goal**: A user's battery saves and machine snapshots for the same content remain independently owned and selected by runtime, while existing mGBA sessions, history, and acknowledgments retain their original meaning.
**Depends on**: Completed v1.4 decision and the authorized current-source review; Playstead implementation requires separate write/run authorization.
**Requirements**: RUNTIME-02, RUNTIME-03, RECORD-01, RECORD-02, RECORD-03, RECORD-04
**Success Criteria** (what must be TRUE):
  1. Opening an existing session still selects its mGBA runtime, battery-save line, and snapshot selection, with the same saved bytes, revision IDs, and acknowledgments.
  2. For the same content, the user can retain distinct runtime-owned battery-save lines and distinct runtime-owned machine-state histories and manual selections; changing one owner's selection cannot redirect the other owner's record.
  3. Every LibFuturo save or snapshot resolves to the exact runtime/core/build, installed package, profile/effective configuration, content, and relevant format identity; a console label, byte extent, or revision provenance alone cannot select it.
  4. Battery saves and whole-machine snapshots remain independently captured, persisted, selected, and recovered; neither record is treated as the other's durable acknowledgment.
  5. Wrong-runtime, wrong-content, and unsupported-profile save/state operations report refusal before changing the selected durable record, its bytes, or its acknowledgment.

**Plans**: 0/4 plans executed
**Wave 1**
- [ ] 13-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [ ] 13-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [ ] 13-03-PLAN.md

**Wave 4** *(blocked on Wave 3 completion)*
- [ ] 13-04-PLAN.md

**Execution gate (2026-11-18):** Wave 0 refreshed the exact target in [13-WAVE0.md](phases/13-runtime-owned-saves-and-snapshot-selections/13-WAVE0.md). The branch and commit match the reviewed source, but Playstead has no LibFuturo consumer and no digest for a host-consumed package. Plan 13-01 blocks identity-dependent edits without that evidence, while Phase 14 currently owns package consumption. The phase is paused before source edits pending a plan-boundary decision. The recommended adjustment is to let Phase 13 prove generic owner-scoped persistence and mGBA preservation, then keep exact installed-package identity validation in Phase 14.

### Phase 14: Explicit LibFuturo Sessions and Installed Continuation

**Goal**: A user can explicitly create and reopen a new LibFuturo session for the selected DMG MBC1 route, keeping battery-save progress independent of snapshot rewind and existing mGBA records.
**Depends on**: Phase 13 and explicit Playstead implementation authority.
**Requirements**: RUNTIME-01, JOURNEY-01, JOURNEY-02, JOURNEY-03, JOURNEY-04
**Success Criteria** (what must be TRUE):
  1. The new-session interface offers an explicit LibFuturo choice only for the selected supported route and records that choice before the session can write a save or snapshot.
  2. Through the exact relocated installed package, the user can advance the generated or licensed DMG MBC1 game and create its battery-save revision and whole-machine snapshot without source-checkout or build-tree access.
  3. After orderly close, fresh runtime sessions reopen and restore that session's battery save and snapshot through the same exact owner and content identity, with independently observable guest continuation.
  4. Loading an earlier snapshot preserves the newer selected battery-save revision and acknowledgment until the user explicitly selects a replacement that is persisted, reopened, and verified.
  5. The complete journey and wrong-runtime/content/profile controls preserve all pre-existing mGBA save/state bytes, revision IDs, selections, and acknowledgments.

**Plans**: TBD
**UI hint**: yes

## Progress

**Execution order:** Phase 13 → Phase 14. Planning is authorized; sibling Playstead implementation remains gated.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 13. Runtime-Owned Saves and Snapshot Selections | 0/4 | Blocked     | — |
| 14. Explicit LibFuturo Sessions and Installed Continuation | 0/TBD | Not started | — |

**Coverage:** All 11 v1.5 requirements map exactly once: six to Phase 13 and five to Phase 14. No requirement is implemented or verified by creating this roadmap.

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

Phase 13 Wave 0 is recorded. Run `$gsd-plan-phase 13 --gaps --ws playstead-integration` to resolve the package-consumption dependency before resuming implementation. The maintainer's existing authorization covers scoped Playstead writes and isolated tests; no additional authorization is needed for those actions once the plan gate is resolved.
