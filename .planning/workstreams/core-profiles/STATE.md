---
gsd_state_version: "1.0"
milestone: v1.0
milestone_name: Muhtari PAL Profile Qualification
current_phase: 2
current_plan: 1
status: executing
stopped_at: Phase 2 verified locally; native Linux/hosted exact-source gate remains pending
last_updated: "2026-11-12T00:13:57.229Z"
last_activity: 2026-11-12
last_activity_desc: "Recorded Phase 2 verification; Quick 261111-pcs closed the local PAL identity gap"
state_head: 4fb7d1cd6078fbf84dfef40edc0be0cad7c34e66
progress:
  total_phases: 2
  completed_phases: 1
  total_plans: 4
  completed_plans: 4
  percent: 50
---

# Project State

## Project Reference

See: [PROJECT.md](../../PROJECT.md), [WORKFLOW.md](../../WORKFLOW.md), and [milestone context](MILESTONE-CONTEXT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 2 is locally verified; native Linux and hosted exact-source qualification remain gated.

## Current Position

Phase: 2 — PARTIAL (external qualification gate pending)
Current Plan: 01 — local implementation and evidence work complete
Total Plans in Phase: 1
Status: Local criteria verified; native Linux and hosted exact-source results remain open
Last activity: 2026-11-12 — Phase 2 verification recorded; Quick 261111-pcs closed the local PAL identity gap

Progress: [█████░░░░░] 50%

## Performance Metrics

- Total plans completed: 4
- Average duration / total execution time: 33 minutes / 132 minutes.

| Phase | Plans Complete | Status |
|-------|----------------|--------|
| 1. PAL Public Consumer Proof | 3/3 | Complete |
| 2. Canonical Native Qualification | 1/1 | Local criteria verified; native Linux/hosted gate pending |
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 46 | 2 tasks | 8 files |
| Phase 01 P02 | 28 | 2 tasks | 4 files |
| Phase 01 P03 | 41 | 2 tasks | 7 files |
| Phase 02 P01 | 17 | 2 tasks | 9 files |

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
- Phase 2 verification is `gaps_found` with four of six must-haves verified. The local macOS source/installed route, PAL report binding, required-result controls, and profile guide are verified; the only gaps are native Linux/x86_64 and exact-source hosted qualification. No maintainer UAT is required. See [Phase 2 verification](phases/02-canonical-native-qualification/02-VERIFICATION.md).
- Phase 2 native Linux/x86_64 and hosted qualification require the exact final source/ref/workflow mapping, which is currently absent. The maintainer establishes the intended remote branch/PR mapping; the agent then validates the exact binding and runs the existing canonical route. The unrelated browser-host PR and ARM-host emulation cannot close CI-01. Do not repeat unchanged remote discovery.
- Keep CI-01 and milestone acceptance pending until the selected native/hosted evidence passes. Other workstreams' existing gates and accepted scope remain unchanged.

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|-------------|------|--------|--------|-----------|
| 261111-lkt | Harden API8 source worktree fingerprints for tracked and untracked build inputs | 2026-11-11 | 9b15ecc | Verified | [261111-lkt-harden-api8-source-worktree-fingerprints](./quick/261111-lkt-harden-api8-source-worktree-fingerprints/) |
| 261111-pcs | Correct API 8 PAL fixture identity binding and validator controls | 2026-11-11 | 4fb7d1c | Verified | [261111-pcs-correct-api-8-pal-fixture-identity-bindi](./quick/261111-pcs-correct-api-8-pal-fixture-identity-bindi/) |

## Deferred Items

Browser PAL playback, PAL snapshots/save recovery, additional profiles/targets and broader gameplay evidence remain outside this milestone. No software release or tag is selected.

## Session Continuity

Last session: 2026-11-12T00:08:49Z
Stopped at: Phase 2 local verification complete; external native Linux/hosted gate remains pending
Resume file: None

Next actor: The maintainer establishes an authorized exact source/ref/workflow mapping when available; the agent then refreshes the phase discussion and runs the matching native Linux route. Meanwhile, the orchestrator continues the independent browser-host v2.1 PAL playback milestone.
Next command: `$gsd-discuss-phase 2 --ws core-profiles` — resume the phase only after the exact authorized source/ref/workflow mapping changes.
Verification handoff: `status: gaps_found`; the gate-conditional next command is deliberate because the remaining truths require external source/ref authorization and native Linux execution, not a local code fix.
Context durability: Phase 1 verification, Quick fingerprint and PAL identity evidence, Phase 2 validation and verification reports, requirement/roadmap records, and code-review disposition are preserved in workstream artifacts and commits. The source/ref gate is unchanged; no acknowledgement is needed to preserve it.
