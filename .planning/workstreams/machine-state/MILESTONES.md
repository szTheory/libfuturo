# Milestones

## v1.8 Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof (Completed: 2026-11-09)

**Delivered:** Qualified one exact Muhtari API 8 battery-backed snapshot route across orderly process restart while preserving the host-selected save until explicit verified commit.

**Phases completed:** 1 phase, 5 plans, 13 tasks

**Key accomplishments:**
- Added an opt-in API 8 profile and project-generated HSC/SaveKey fixture, preserving API 7 and default-off behavior.
- Proved the source-consumer A/B route with R2 snapshot restore, R3 host-save custody, refusal preservation, and independent continuation.
- Proved the same route through a relocated installed consumer with separate artifact-bound evidence and production validation.
- Aligned public contract, profile documentation, and the route's exact scope limits.

**Stats:**
- Five plans and 13 tasks; four plan summaries record 270 minutes of execution, while Plan 15-05's resumed duration was not reliably measured.
- The task total sums `actuals.tasks` across all five plan summaries; the GSD dry-run rollup counted 11 because it omitted Plan 15-05's two tasks.
- API 8 source and relocated installed suites passed 12/12 and 6/6 tests. The API 7/default-off canonical run passed 40/40 CTests and 51/51 required results.
- No dependency was added; existing CMake/CTest, pinned core, and consumer infrastructure were reused.

**Closeout:** Verified; the audit passed all 9 requirements, the phase, 9 requirement integration paths, and both source/installed end-to-end flows. The pre-close artifact scan found 0 open and 0 previously acknowledged items. No in-scope tech debt remains.

**Scope and evidence limits:** Exact Muhtari v0.11.1/API 8 profile `muhtari-ntsc-v2`, one generated HSC/SaveKey fixture, and local macOS arm64 only. The evidence covers successful checkpoint close, orderly exit, and fresh-process reopen; it does not claim hosted CI, hardware, other targets/profiles/cores, crash or power-loss durability, uncertain post-rename recovery, authentication, stable API/ABI/state-format compatibility, release, or publication. The separate v1.3 NES gate remains blocked.

**Archive:** [Roadmap](milestones/v1.8-ROADMAP.md) · [Requirements](milestones/v1.8-REQUIREMENTS.md) · [Audit](milestones/v1.8-MILESTONE-AUDIT.md) · [Phase records](milestones/v1.8-phases/)

**Tag:** Not created; v1.8 is planning metadata, and software release `0.1.0` remains unpublished.

**What's next:** Select the next workstream milestone with `$gsd-new-milestone --ws machine-state`.

---

## v1.7 Battery-Backed Fresh-Process Restore and Save Recovery (Completed: 2026-11-07)

**Delivered:** Qualified the exact Nesturbator v0.1.12 battery-backed A/B restore and save-recovery journey through source and relocated installed LibFuturo consumers on local macOS arm64.

**Phases completed:** 1 phase, 4 plans, 8 tasks

**Key accomplishments:**
- The source consumer proves orderly Process A checkpoint close/exit, newer R3 save selection, fresh Process B import-before-work, restore to R2, and explicit verified R2 commit.
- The relocated installed consumer independently proves the same public workflow, refusal-preservation vector, and wrong-oracle controls against moved package artifacts.
- The canonical result inventory requires separate identity-bound source and installed battery A/B reports, fail-closed evidence controls, and contract traceability.
- Review fixed WR-01 so every consecutive rejected restore is followed immediately by a full preservation-vector check.

**Stats:**
- 4 plans, 8 tasks, and 153 minutes of recorded plan execution time.
- Delivery range `ba04328` → `454dc20` (2026-11-07): 39 tracked paths changed, with 6,435 insertions and 251 deletions; closeout/archive commits follow.
- Final canonical local run passed 40/40 CTests and 51/51 required results; CTest runtime was 168.60 seconds.
- No new dependency was added; the work reused the existing pinned Nesturbator core and relocation pipeline.

**Closeout:** Verified; the pre-close audit found 0 open and 0 previously acknowledged items. The milestone audit passed all 8 requirements, 1 phase, 2 consumer integration paths, and 4 end-to-end flows. No in-scope tech debt remains.

**Scope and evidence limits:** Qualification is limited to Nesturbator `v0.1.12` / `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated battery-backed MMC1 content, and local macOS arm64 source plus relocated installed consumers. It establishes successful checkpoint close and orderly process restart only. Crash/power-loss durability, other cores/platforms, hardware, browser, release, publication, and the separate v1.3 NES gate remain outside this milestone.

**Archive:** [Roadmap](milestones/v1.7-ROADMAP.md) · [Requirements](milestones/v1.7-REQUIREMENTS.md) · [Audit](milestones/v1.7-MILESTONE-AUDIT.md) · [Phase records](milestones/v1.7-phases/)

**Tag:** Not created; v1.7 does not authorize a software release or publication.

**What's next:** Select the next machine-state milestone with `$gsd-new-milestone --ws machine-state` when ready.

---

## v1.6 Battery-Free Fresh-Process Snapshot Restore (Shipped: 2026-11-07)

**Delivered:** Qualified battery-free snapshot restore after an orderly process restart for the exact Nesturbator profile, through source and relocated installed LibFuturo consumers.

**Phases completed:** 2 phases, 6 plans, 12 tasks

**Key accomplishments:**
- Bound cross-process restore to the exact builds, profile, configuration/options, native state format, and loaded-content digest; kept the load epoch as same-instance protection.
- Proved checkpoint close, orderly Process A exit, fresh Process B restore, and independent literal continuation through both source and relocated installed consumers.
- Exercised identity, malformed-input, and refusal-preservation cases, including different same-length content.
- Required identity-bound lifecycle and artifact evidence in the canonical gate; added capability checks before snapshot operations in all source and installed A/B entry paths.
- Aligned the public contract and Nesturbator profile with the exact qualification boundary and its durability limits.

**Stats:**
- 61 files changed, with 7,997 insertions and 196 deletions across the v1.6 Git range, including implementation and planning records.
- 2 phases, 6 plans, 12 tasks, and 466 minutes of recorded plan execution time.
- 2 days from milestone definition to close.

**Git range:** `8232f08` → `89efcf2` (2026-11-05 to 2026-11-07).

**Closeout:** Verified; the pre-close artifact audit found 0 open and 0 previously acknowledged items. The milestone audit passed all 7 requirements, 2 phases, 1 integration path, and 5 end-to-end flows. The final canonical local gate passed 39/39 CTests and 48/48 required results.

**Known deferred items:** 0 open or acknowledged artifact items at close. Scope exclusions and external gates are recorded below.

**Scope and evidence limits:** Evidence is limited to Nesturbator `v0.1.12` / `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated battery-free content, and local macOS arm64. Only successful checkpoint close and orderly shutdown/reopen are qualified; crash, abrupt-termination, `fsync`, and power-loss durability are not. The separate v1.3 release gate remains blocked and unchanged; hosted CI, other targets, hardware, release, and publication remain outside this closeout.

**Archive:** [Roadmap](milestones/v1.6-ROADMAP.md) · [Requirements](milestones/v1.6-REQUIREMENTS.md) · [Audit](milestones/v1.6-MILESTONE-AUDIT.md) · [Phase records](milestones/v1.6-phases/)

**Tag:** `v1.6` (local annotated tag; not pushed).

**What's next:** Start the next machine-state milestone with `$gsd-new-milestone --ws machine-state`.

---

## v1.5 Battery-Backed Snapshot and Save Recovery (Shipped: 2026-11-05)

**Delivered:** Qualified battery-backed snapshot restore and host save-revision recovery for the exact generated MMC1 fixture through source and relocated installed LibFuturo consumers on local macOS arm64.

**Phases completed:** 1 phase, 4 plans, 9 tasks

**Key accomplishments:**
- Added battery-backed snapshot restore with independent literal continuation, video, audio, and complete-media checks through both public consumer routes.
- Verified changed-byte and identical-byte guest media-generation behavior while keeping it separate from host durable-save acknowledgment.
- Preserved the last acknowledged revision through a partial staging-write failure, then committed and reopened a distinct revision containing restored bytes.
- Added malformed, truncated, incompatible, alternate-layout, and wrong-oracle controls; the canonical gate passed 35/35 CTests and 42/42 required results.

**Stats:**
- 40 tracked files changed, with 5,415 insertions and 160 deletions across the Phase 12 Git range.
- 1 phase, 4 plans, 9 tasks, and 116 minutes of recorded plan execution time.
- Git range: `03ad6ac` → `1540899` (2026-11-05).

**Closeout:** Verified; the open-artifact scan was clear with no new or previously acknowledged items.

**Scope and evidence limits:** Qualification is limited to Nesturbator `v0.1.12` / `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, the generated battery-backed MMC1 fixture, and local macOS arm64. Restore remains same-process, same-instance, and same-successful-load-session. The audit passed all 7 requirements, 4 integration paths, and 4 end-to-end flows. Its non-blocking identity note records a tracked-diff fingerprint rather than a full-tree hash; no preserved untracked files were found under source, headers, tests, CMake, or scripts.

**Archive:** [Roadmap](milestones/v1.5-ROADMAP.md) · [Requirements](milestones/v1.5-REQUIREMENTS.md) · [Audit](milestones/v1.5-MILESTONE-AUDIT.md) · [Phase records](milestones/v1.5-phases/)

**Tag:** Not created; the project configuration sets `git.create_tag` to `false`.

**What's next:** Select the next machine-state workstream milestone with `$gsd-new-milestone --ws machine-state`.

---

## v1.4 In-Process Machine-State Contract Proof (Shipped: 2026-11-05)

**Delivered:** Added a bounded, identity-bound machine snapshot path for the exact pinned Nesturbator profile, with same-instance replay and refusal-preservation evidence through source and relocated installed consumers.

**Phases completed:** 1 phase, 4 plans, 5 tasks

**Key accomplishments:**
- Added public snapshot capability, sizing, capture, and restore operations for the selected Nesturbator route.
- Bound snapshot state to the profile, configuration, core build, state format, content extent, and successful-load epoch; refused invalid restores before mutation.
- Verified literal frame, tick, video, and audio continuation through both source and relocated installed consumers, including wrong-oracle and refusal controls.
- Required source and installed snapshot evidence in the canonical local route; the final run passed 33 CTests and all 39 required result rows.

**Stats:**
- 36 tracked files changed, with 4,715 insertions and 27 deletions across code and planning.
- 1 phase, 4 plans, 5 tasks; 106 minutes of recorded plan execution time.
- Git range: `9d787a6` → `f1fa01e` (2026-11-04 to 2026-11-05).

**Scope limits:** Evidence is for the exact Nesturbator pin and generated battery-free NROM on the local macOS arm64 route. It does not qualify durable files, process-restart restore, battery-backed restore, portability, other profiles/platforms, or the separate v1.3 release gate.

**Archive:** [Roadmap](milestones/v1.4-ROADMAP.md) · [Requirements](milestones/v1.4-REQUIREMENTS.md) · [Audit](milestones/v1.4-MILESTONE-AUDIT.md) · [Phase records](milestones/v1.4-phases/)

**What's next:** Select the next milestone for this workstream with `$gsd-new-milestone --ws machine-state`.

---
