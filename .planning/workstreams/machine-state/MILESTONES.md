# Milestones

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
