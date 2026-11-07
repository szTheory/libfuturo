# Roadmap: libfuturo

## Milestones

- ✅ **v1.4 In-Process Machine-State Contract Proof** — Phase 11 (shipped 2026-11-05; [archive](milestones/v1.4-ROADMAP.md))
- ✅ **v1.5 Battery-Backed Snapshot and Save Recovery** — Phase 12 (shipped 2026-11-05; [archive](milestones/v1.5-ROADMAP.md))
- 🚧 **v1.6 Battery-Free Fresh-Process Snapshot Restore** — Phase 13 historically accepted; its verifier is stale; Phase 13.1 closure in progress

## Milestone v1.6 — Battery-Free Fresh-Process Snapshot Restore

**Goal:** A host can capture battery-free machine state, successfully write and close its checkpoint, orderly stop the capturing process, then restore and independently verify continuation in a fresh process using the exact same content, configuration, and LibFuturo/core build.

**Workstream:** `machine-state`. Phase numbering continues after completed Phase 12. All seven approved requirements form one end-to-end restart outcome; identity, refusal safety, continuation, qualification, and contract documentation are part of that outcome.

**Exact qualification boundary:** Nesturbator release `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, project-generated battery-free content, and local macOS arm64. Both source and relocated installed LibFuturo consumers must prove the complete workflow through the public `lf_*` API. Neither core-side support nor prior same-instance evidence qualifies this new boundary.

**Identity policy:** Bind the snapshot-envelope version, exact LibFuturo and core builds, native state format, profile, effective configuration/options, and a cryptographic digest of the exact loaded content. The per-instance successful-load epoch is not stable identity across processes.

**Storage boundary:** The host owns checkpoint file I/O and storage policy. Acceptance requires a successful write/close, orderly shutdown, and subsequent reopen and byte verification. It establishes no crash or power-loss durability.

## Phases

<details>
<summary>✅ v1.4 In-Process Machine-State Contract Proof (Phase 11) — SHIPPED 2026-11-05</summary>

- [x] Phase 11: In-Process Snapshot Capture and Restore (4/4 plans) — completed 2026-11-05

</details>

<details>
<summary>✅ v1.5 Battery-Backed Snapshot and Save Recovery (Phase 12) — SHIPPED 2026-11-05</summary>

- [x] Phase 12: Battery-Backed Snapshot and Save Recovery (4/4 plans) — completed 2026-11-05

</details>

- [x] **Phase 13: Battery-Free Fresh-Process Snapshot Restore** - Restore a host checkpoint after orderly process restart, with stable identity, independent continuation, and refusal preservation through both consumer routes. (completed 2026-11-06)
- [ ] **Phase 13.1: Close v1.6 audit gaps: fresh-process snapshot contract and capability checks**

## Phase Details

### Phase 13: Battery-Free Fresh-Process Snapshot Restore

**Goal:** A LibFuturo host can resume the selected battery-free machine snapshot in a fresh process after orderly shutdown, accepting only matching stable identity and preserving the receiver on refusal.
**Depends on:** Completed Phases 11–12 public snapshot API, exact-pin adapter, generated-fixture oracles, and source/relocated installed consumer foundations. No dependency on blocked v1.3 Phases 9–10.
**Requirements:** SNAP-09, SNAP-10, SNAP-11, SNAP-12, SNAP-13, QUAL-02, DOC-02
**Success Criteria** (what must be TRUE):

1. In each source and relocated installed consumer route, Process A captures caller-owned snapshot bytes through the public API, successfully writes and closes a host-managed checkpoint, and exits orderly before Process B starts. Process B reopens and verifies the bytes, creates a fresh instance, loads the exact same generated battery-free content/configuration with the exact same LibFuturo/core build, and successfully restores.
2. Restore acceptance binds the snapshot-envelope version, exact LibFuturo/core builds, native state format, profile, effective configuration/options, and exact loaded-content digest. A fresh receiver can restore matching state without relying on the capturing instance's successful-load epoch as stable identity.
3. After valid restore, Process B replays a fixed input/work sequence and matches independently specified literal frame, tick, video, and audio expectations through both consumer routes. Expected values are not taken from the restore run; a deliberately wrong oracle fails qualification.
4. Both consumer routes refuse wrong LibFuturo/core build, wrong profile, wrong effective configuration/options, different content of the same byte length, and corrupt or truncated checkpoint inputs before receiver mutation. Independent literal continuation after each refused restore proves the receiver was preserved.
5. Both routes produce required evidence bound to the exact release/source, LibFuturo/core builds, envelope/native format, profile/configuration, content digest, local macOS arm64 target, and consumer/package artifacts. Missing, mismatched, or failed required evidence rejects qualification. A consumer reading the public snapshot contract and Nesturbator profile finds the same identity policy, epoch limit, host-owned I/O, orderly-restart boundary, and evidence limits.

**Plans:** 5/5 plans complete
**Wave 1**
- [x] 13-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 13-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 13-03-PLAN.md

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 13-04-PLAN.md

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 13-05-PLAN.md

### Decisive Evidence for Phase 13

The phase plan must name the executable consumer commands, checkpoint lifecycle checks, independent literal oracles, refusal controls, and report/artifact identities. Extend the canonical local `./scripts/check.sh` route to require the new source and relocated installed evidence; no checks are run or claimed by this roadmap.

| Observable outcome | Required evidence in each consumer route |
|--------------------|------------------------------------------|
| An actual orderly restart restores captured bytes | Separate Process A and Process B lifecycles: caller-owned capture, successful host write/close and A exit, then B start/reopen/exact-byte verification/fresh-instance load/restore. A same-process reconstruction does not satisfy this proof. |
| Stable identity distinguishes content and builds | Match every accepted identity field across processes; independently exercise wrong LibFuturo and core build identities, profile, configuration/options, and a valid different battery-free content fixture with the same byte length. Extent equality or a matching load epoch cannot qualify content identity. Envelope/native-format mismatches must also be refused under the identity policy. |
| Restored continuation matches an independent oracle | Fixed replay in B checks literal frame/tick/video/audio results specified independently of the restore run, with a deliberate wrong-oracle failure control. |
| Every refused restore preserves the receiving machine | Wrong-identity, different same-length content, corruption, and truncation cases each check refusal and subsequent independent literal continuation of the receiver. A refusal status alone is insufficient. |
| The installed proof exercises the shipped consumer boundary | Repeat the full positive and negative workflow against relocated installed artifacts without checkout/build/staging dependencies. Bind required results to the moved package and consumer binaries; deliberate missing/mismatched/failed-evidence controls must reject qualification. |

## Limits and Deferred Direction

- Qualify only battery-free restore after successful host checkpoint write/close and orderly process shutdown/start. Host file I/O remains outside core semantics; no crash, abrupt-termination, power-loss, fsync, or broader storage-durability guarantee is included.
- Battery-backed fresh-process restore and save-revision recovery across restart remain deferred. Preserve v1.5's exact battery-backed same-process, same-live-instance, same-successful-load-session qualification separately.
- No cross-build/version/core/state-format/profile/configuration/platform/architecture portability, browser or hardware qualification, Playstead adoption, rewind, rollback, replay product, or netplay is included.
- No shared signature, ABI, or state-format standardization is an objective. Future semantic alignment needs demonstrated adapter friction and an explicit compatibility decision.
- The separate v1.3 NES release-bound package/profile/scenario gate remains blocked and unchanged. It and HOST-05 remain Immediate product-roadmap items; Muhtari API 8 remains Mid absent a named adopter need. Selecting this workstream milestone does not reorder product-wide priorities.
- The hosted allowance remains spent. No sibling-repository changes or runs, hosted execution, hardware run, release, publication, or renewed operational allowance is authorized.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 11. In-Process Snapshot Capture and Restore | v1.4 | 4/4 | Complete | 2026-11-05 |
| 12. Battery-Backed Snapshot and Save Recovery | v1.5 | 4/4 | Complete | 2026-11-05 |
| 13. Battery-Free Fresh-Process Snapshot Restore | v1.6 | 5/5 | Historical acceptance; verification stale | 2026-11-06 |

## Current Workstream State

Phase 13's original acceptance passed on 2026-11-06; see its historical [verification report](phases/13-battery-free-fresh-process-snapshot-restore/13-VERIFICATION.md), [validation record](phases/13-battery-free-fresh-process-snapshot-restore/13-VALIDATION.md), and [security record](phases/13-battery-free-fresh-process-snapshot-restore/13-SECURITY.md). The later v1.6 milestone audit found that the public header contradicted the qualified fresh-process exception and that source/installed A/B handlers lacked the required capability query. Phase 13.1 is active; its single plan has no completed summary. The latest current-source canonical run exited 1 with 34/39 CTests passing; five tests failed, and relocation stopped at load-refusal before installed consumer results. Stryker/Vitest workers and an Elixir test suite were active in other checkouts under heavy host load. Treat this run as inconclusive, not as qualification or proof of a product regression. Phase 13's verification is stale because Phase 13.1 changed covered files; `verification.status` currently points to `$gsd-execute-phase 13 --ws machine-state`. After the Phase 13.1 canonical gate passes, run that command to refresh Phase 13, then finish Phase 13.1 verification and rerun the milestone audit. Keep v1.6 open and do not mark SNAP-09, QUAL-02, or DOC-02 complete until fresh evidence passes. Resume with `$gsd-execute-phase 13.1 --ws machine-state` after read-only process inspection confirms the external test suites have finished. No next milestone is selected. The separate v1.3 release gate remains blocked and unchanged; details are in the [v1.3 workstream roadmap](../nes-through-libfuturo/ROADMAP.md).

The [rolling product roadmap](../../PRODUCT-ROADMAP.md) owns immediate, near, mid, and long-term direction. The [machine-state knowledge reference](../../notes/machine-state-knowledge.md) retains source-backed findings and identity limits.

### Phase 13.1: Close v1.6 audit gaps: fresh-process snapshot contract and capability checks (INSERTED)

**Goal:** Align the public snapshot declaration and both qualified fresh-process consumers with the v1.6 capability-discovery and stable-identity contract, without broadening the qualified profile or durability claims.
**Requirements**: SNAP-09, QUAL-02, DOC-02
**Depends on:** Phase 13
**Success Criteria** (what must be TRUE):

1. The public header describes ordinary same-instance validity and the exact qualified battery-free Nesturbator fresh-process exception, including that other profiles and battery-backed routes do not inherit it.
2. Source and relocated-installed Process A and Process B entry paths query `lf_get_capability("nesturbator-ntsc-v1", NULL, LF_CAP_SNAPSHOT, &supported)` and require `LF_OK` with `supported == 1U` before snapshot operations; unavailable capability fails the route before snapshot operations.
3. The canonical local `./scripts/check.sh` passes both fresh-process routes and required-result validation after the changes.
4. The refreshed verification and milestone audit agree that SNAP-09, QUAL-02, and DOC-02 are complete.
**Plans:** 0/1 plans executed

Plans:
- [ ] 13.1-01-PLAN.md
