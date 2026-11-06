# Roadmap: libfuturo

## Milestones

- ✅ **v1.4 In-Process Machine-State Contract Proof** — Phase 11 (shipped 2026-11-05)
- 🚧 **v1.5 Battery-Backed Snapshot and Save Recovery** — Phase 12 (in progress)

## Milestone v1.5 — Battery-Backed Snapshot and Save Recovery

**Goal:** A host can restore a battery-backed machine snapshot within the existing live session, observe the restored battery media, and commit it as a distinct durable save revision without losing its previous acknowledged revision when a replacement commit fails.

**Workstream:** `machine-state`. Numbering continues after Phase 11. The separate v1.3 released-gameplay package/profile/scenario gate remains blocked in [nes-through-libfuturo](../nes-through-libfuturo/ROADMAP.md); this milestone neither replaces nor satisfies it.

**Exact qualification boundary:** Immutable Nesturbator release `v0.1.12`, source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, a project-generated battery-backed MMC1 fixture, and local macOS arm64. Both source and relocated installed LibFuturo consumers must establish the behavior. The core release and its state API alone do not qualify the LibFuturo route.

Restore remains limited to the same process, live instance, and successful-load session. Battery-backed snapshots remain unsupported until the battery RAM, guest-generation, and host save-revision effects below are resolved and qualified together.

## Phases

<details>
<summary>✅ v1.4 In-Process Machine-State Contract Proof (Phase 11) — SHIPPED 2026-11-05</summary>

- [x] Phase 11: In-Process Snapshot Capture and Restore (4/4 plans) — completed 2026-11-05

</details>

- [x] **Phase 12: Battery-Backed Snapshot and Save Recovery** - Restore machine and battery state, expose changed media, and preserve acknowledged host saves through failed replacement commits. (completed 2026-11-05)

## Phase Details

### Phase 12: Battery-Backed Snapshot and Save Recovery

**Goal:** A LibFuturo consumer can restore the selected battery-backed machine state and safely reconcile the resulting media with host-owned durable save revisions.
**Depends on:** Phase 11's exact-pin snapshot API and source/installed consumer foundations, plus the existing generated MMC1 save and host commit/recovery route. No dependency on v1.3 Phases 9–10.
**Requirements:** SNAP-06, SNAP-07, SNAP-08, SAVE-07, SAVE-08, QUAL-01, DOC-01
**Success Criteria** (what must be TRUE):

1. Through the public API, a consumer discovers snapshot support and captures/restores the selected released Nesturbator profile with the generated battery-backed MMC1 fixture in the same process, live instance, and successful-load session. Restored battery RAM and fixed replay match independent literal progress, video, and audio expectations.
2. When restore changes battery RAM, the consumer observes the expected changed guest media generation and copies the exact restored bytes through the public media API; it treats that generation separately from the host's durable revision and acknowledgment.
3. After restoring an older snapshot, the host can recover its previous acknowledged save revision through a controlled partial staging-write failure before rename. A later successful commit selects a distinct durable revision containing the restored bytes, which the host can reopen and verify.
4. Malformed, truncated, and incompatible battery-backed snapshots are refused before mutation; literal continuation, battery bytes/generation, and the host's acknowledged revision show that the active state and durable save were preserved.
5. Source and relocated installed LibFuturo consumers produce required evidence bound to the exact release/source, profile/configuration, fixture, target, and installed artifacts. A wrong literal oracle, mismatched identity, or missing/failed required proof rejects qualification, and the public contract/profile state the same battery, recovery, and process/instance/session limits.

**Plans:**
**Wave 1**
- [x] 12-01-PLAN.md — Battery restore and distinct-save tracer through both public consumers

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 12-02-PLAN.md — Refusal preservation, exact-fixture eligibility, and wrong-oracle controls

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 12-03-PLAN.md — Shared/profile contract, fixture oracle documentation, and traceability

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 12-04-PLAN.md — Required source/installed evidence and identity-bound qualification

### Cheapest decisive evidence for Phase 12

Use one lawful generated battery-backed MMC1 program with distinguishable battery revisions and independently specified continuation/media expectations. Reuse the existing consumer and relocation pipeline where it preserves this evidence boundary.

| Observable outcome | Decisive consumer evidence |
|--------------------|---------------------------|
| Snapshot restores guest machine and battery state | Capture the earlier state, advance and change battery bytes, restore, and replay fixed input/work. Check literal progress/A/V and the complete expected battery span, rather than only equality with an earlier run. |
| Restored media can become a new host save revision | Preserve the newer acknowledged revision, restore older machine/RAM state, observe/copy the changed media generation, and inject one partial staging-write failure before rename. Reopen the acknowledged revision to prove it survived, then commit the restored bytes as a distinct revision and reopen that selected revision. |
| Refusal preserves active and durable state | Exercise malformed/truncated/incompatible snapshots and compare subsequent literal continuation, full battery bytes/generation, and acknowledged revision before/after refusal. |
| Evidence cannot silently qualify the wrong route | Repeat the public workflow from source and separately against relocated installed artifacts through the canonical local `./scripts/check.sh` route. Require exact identities and successful result rows; deliberate wrong-oracle, identity-mismatch, and missing-proof controls must fail. |

The phase plan names the executable commands, report fields, fixtures, failure point, and independent oracles. The final canonical source and relocated installed routes passed, including installed host timing/audio, battery recovery, contract traceability, and required-result controls. The GSD phase-goal verification passed all six truths. Exact identity and timing are recorded in the [Phase 12 validation report](phases/12-battery-backed-snapshot-and-save-recovery/12-VALIDATION.md) and build identity file.

## Limits and Deferred Direction

- Fresh-process, different-instance, or different successful-load-session snapshot restore remains unsupported. The current per-instance successful-load epoch is a stale-session guard, not a unique process or content identity.
- No durable snapshot-file format, crash/power-loss or post-commit recovery guarantee, multi-writer save policy, other battery layout, core/profile, platform, browser, hardware, rewind, rollback, or netplay qualification is included.
- Muhtari API 8 and fresh-process same-build restore remain proposed later outcomes. Core-side API availability, shared authorship, and planned/unmerged APIs do not qualify a LibFuturo profile.
- API semantic-alignment feedback remains a recommendation for future core milestones. Common signatures, ABI, and state format are not frozen without demonstrated adapter friction and an explicit compatibility decision.
- No sibling-repository operation, hosted CI, hardware, release, publication, or renewed operational allowance is authorized. Existing external stops remain in force.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 11. In-Process Snapshot Capture and Restore | v1.4 | 4/4 | Complete | 2026-11-05 |
| 12. Battery-Backed Snapshot and Save Recovery | v1.5 | 4/4 | Complete    | 2026-11-05 |

## Context and Prior Evidence

See the [v1.4 roadmap archive](milestones/v1.4-ROADMAP.md), [requirements archive](milestones/v1.4-REQUIREMENTS.md), and [milestone audit](milestones/v1.4-MILESTONE-AUDIT.md) for the full record.

The [machine-state knowledge reference](../../notes/machine-state-knowledge.md) retains source-backed findings, the alternatives and ordering, identity limitations, and future promotion triggers. The [rolling product roadmap](../../PRODUCT-ROADMAP.md) owns the immediate/near/mid/long view.
