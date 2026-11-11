---
gsd_state_version: "1.0"
milestone: v1.0
milestone_name: Muhtari PAL Profile Qualification
current_phase: 1
current_phase_name: PAL Public Consumer Proof
current_plan: 3
status: Phase 1 verified; Phase 2 planning next
stopped_at: Phase 1 verification and fingerprint Quick passed; Phase 2 planning next
last_updated: "2026-11-11T21:24:58.936Z"
last_activity: 2026-11-11
last_activity_desc: Phase 1 passed goal-backward verification on macOS arm64. Quick 261111-lkt closed the source-fingerprint review finding and passed the exact-head API 8 route. Phase 2 native Linux/hosted and public-guide gates remain pending.
state_head: 9b15ecca701db382582c4b420a2b0891c9906620
progress:
  total_phases: 2
  completed_phases: 1
  total_plans: 3
  completed_plans: 3
  percent: 50
---

# Project State

## Project Reference

See: [PROJECT.md](../../PROJECT.md), [WORKFLOW.md](../../WORKFLOW.md), and [milestone context](MILESTONE-CONTEXT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 1 is verified complete; Phase 2 — Canonical Native Qualification is next in `core-profiles` v1.0.

## Current Position

Phase: 1 of 2 (PAL Public Consumer Proof — complete)
Current Plan: — (3/3 plans complete)
Total Plans in Phase: 3
Status: Phase 1 verification passed; Phase 2 planning is next
Last activity: 2026-11-11 — Quick 261111-lkt verified complete tracked/untracked input fingerprinting; the exact-head API 8 source and relocated installed consumers passed on macOS arm64.

Progress: [█████░░░░░] 50%

## Performance Metrics

- Total plans completed: 3
- Average duration / total execution time: 38 minutes / 115 minutes.

| Phase | Plans Complete | Status |
|-------|----------------|--------|
| 1. PAL Public Consumer Proof | 3/3 | Complete |
| 2. Canonical Native Qualification | 0/TBD | Not started; Linux/hosted gate pending |
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 46 | 2 tasks | 8 files |
| Phase 01 P02 | 28 | 2 tasks | 4 files |
| Phase 01 P03 | 41 | 2 tasks | 7 files |

## Accumulated Context

### Decisions

- Use released Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` for one separately named API 8 PAL joystick profile through existing public fields; no public API/ABI expansion or sibling-repository operations.
- Phase 1 owns the complete macOS arm64 source and relocated installed-consumer proof, generated project-owned A78 fixture, independent video/audio/timing oracle, refusal controls and API 7/default-off plus API 8 NTSC/snapshot regressions.
- PAL snapshots and battery-save/recovery remain unsupported. Keep the existing NTSC selectors, defaults, pins and accepted snapshot scope unchanged. No browser, hardware-calibration, retail-game or cross-build state claims.
- Phase 2 reuses those same consumers and evidence in the existing unfiltered `./scripts/check-muhtari-api8.sh`, manifest/validator and Linux workflow; no new dependency, duplicate job or scenario retry. The guide states actual target qualification.
- [Phase 01]: Carry the selected Muhtari profile identity internally and retain the legacy NTSC creation helper for API 7 callers.
- [Phase 01]: Keep PAL snapshot support unsupported and assert repeated output only across fresh sessions.
- [Phase 01]: Keep PAL snapshot and NTSC battery-media operations explicitly unsupported before guest progress; verify a rejected PAL load preserves live NTSC continuation.
- [Phase 01]: Source and relocated installed PAL consumers share one public oracle and fail-closed evidence model; Linux and hosted qualification remain pending Phase 2.

### Pending Todos

None outside the selected roadmap.

### Blockers/Concerns

- Phase 1 is complete: source and relocated installed consumers pass with exact identity-bound evidence on macOS arm64. See [Phase 1 verification](phases/01-pal-public-consumer-proof/01-VERIFICATION.md).
- Phase 2 native Linux/x86_64 and hosted qualification require the exact final source/ref/workflow mapping, which is currently absent. The maintainer establishes the intended remote branch/PR mapping; the agent then validates the exact binding and runs the existing canonical route. The unrelated browser-host PR and ARM-host emulation cannot close CI-01. Do not repeat unchanged remote discovery.
- Keep CI-01 and milestone acceptance pending until the selected native/hosted evidence passes. Other workstreams' existing gates and accepted scope remain unchanged.

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|-------------|------|--------|--------|-----------|
| 261111-lkt | Harden API8 source worktree fingerprints for tracked and untracked build inputs | 2026-11-11 | 9b15ecc | Verified | [261111-lkt-harden-api8-source-worktree-fingerprints](./quick/261111-lkt-harden-api8-source-worktree-fingerprints/) |

## Deferred Items

Browser PAL playback, PAL snapshots/save recovery, additional profiles/targets and broader gameplay evidence remain outside this milestone. No software release or tag is selected.

## Session Continuity

Last session: 2026-11-11T21:24:58Z
Stopped at: Phase 1 verification and Quick 261111-lkt passed; Phase 2 awaits planning
Resume file: None

Next actor: The orchestrator commits the verification and reconciled workstream records, then starts autonomous Phase 2 planning; no Phase 1 user UAT is needed.
Next command: `$gsd-autonomous --from 2 --ws core-profiles` — discuss, plan, implement, and verify the locally actionable Phase 2 work while preserving the external Linux/hosted gate.
Context durability: Phase 1 implementation and Quick fingerprint fix are committed through `9b15ecc`. The verification report, Quick artifacts, code-review disposition, and reconciled roadmap, requirements, and state edits are in the worktree and await the orchestrator's metadata commit.
