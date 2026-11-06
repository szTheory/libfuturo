# Milestones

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
