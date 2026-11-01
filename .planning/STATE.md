---
gsd_state_version: "1.0"
current_phase: 02
status: gaps_found
stopped_at: Phase 02 refreshed; CORE-03 coverage gap awaits gap-closure planning
last_updated: "2026-11-01T18:08:45Z"
last_activity: 2026-11-01
last_activity_desc: Phase 02 checks and review fixes pass; fresh verifier reports CORE-03 gap
state_head: 18e41d842398aa43f1a48d4f83116d55e35c4efa
progress:
  total_phases: 4
  completed_phases: 3
  total_plans: 15
  completed_plans: 15
  percent: 100
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-11-01)

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 02 verification refreshed; plan bounded CORE-03 gap closure before further snapshot refreshes

## Current Position

Phase: 02 — Real-Core Session and Defined Failures (current verification: gaps_found)
Plan: 3 of 3 complete; no plans re-executed; all 15 milestone plan summaries retained
Status: Named behaviors pass; broader CORE-03 parser-input coverage remains pending
Last activity: 2026-11-01 — final canonical local check passed; two documentation review warnings fixed; verifier refreshed with a current fingerprint

Progress: all planned tasks complete; Phase 02 acceptance and milestone close remain pending

## Performance Metrics

**Velocity:**
- Total plans completed: 15
- Average duration: 12.5 minutes
- Total execution time: 188 minutes

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Executable Synthetic Session | 5 | 63 min | 12.6 min |
| 2. Real-Core Session and Defined Failures | 3 | 43 min | 14.3 min |
| 3. Game Progress Across Process Restart | 3 | 35 min | 11.7 min |
| 4. Reproducible Installed Consumer | 4 | 47 min | 11.8 min |
| 01 | 5 | - | - |

**Recent Trend:**
- Last 5 plans: 03-03 (18 min), 04-01 (12 min), 04-02 (8 min), 04-03 (10 min), 04-04 (17 min)
- Trend: Five observations; too little data for a reliable trend

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 8 min | 2 tasks | 9 files |
| Phase 01 P02 | 7 min | 2 tasks | 5 files |
| Phase 01 P03 | 11 min | 2 tasks | 6 files |
| Phase 01 P04 | 10 min | 2 tasks | 7 files |
| Phase 01 P05 | 27 min | 2 tasks | 7 files |
| Phase 02 P01 | 12min | 2 tasks | 8 files |
| Phase 02 P02 | 15min | 2 tasks | 4 files |
| Phase 02 P03 | 16min | 2 tasks | 13 files |
| Phase 03 P01 | 13min | 2 tasks | 8 files |
| Phase 03 P02 | 4min | 2 tasks | 4 files |
| Phase 03 P03 | 18min | 2 tasks | 5 files |
| Phase 04 P1 | 12 min | 2 tasks | 5 files |
| Phase 04 P2 | 8 min | 2 tasks | 5 files |
| Phase 04 P3 | 10 min | 2 tasks | 10 files |
| Phase 04 P4 | 17 min | 2 tasks | 6 files |

## Accumulated Context

### Decisions

Accepted product decisions are in [PROJECT.md](PROJECT.md#key-decisions); working defaults are in [WORKFLOW.md](WORKFLOW.md).

- The maintainer approved all 25 v1 requirements and the four-phase mvp vertical-slice roadmap; 24 requirements are verified and CORE-03's broad parser-input space remains pending.
- The initial outcome is a native headless public consumer with a real nesturbator adapter, game-written saves across fresh processes, and a relocated installed-consumer route. Phases 1–4 plans are complete; the [milestone audit](v1-MILESTONE-AUDIT.md) found CORE-03 partial and stale verifier reports; Phase 02 has since been refreshed with a CORE-03 gap; Phase 01 was refreshed but is stale again after the current shared-doc fixes. The milestone remains open.
- Trusted in-process source/static cores are accepted; plugins, isolation, browser/player GUI work and muhtari comparison are deferred. Snapshot restore remains unsupported unless rejection safety is established.
- Specification and automated checks co-evolve from Phase 1. Phase 4 completed installed-consumer/conformance/automation acceptance; this did not defer early testing.
- [Phase 01]: Keep the C API experimental, opaque-owned, synchronous, and serialized per instance.
- [Phase 01]: Define synthetic-v1 with integer steps, Gray8 video, native signed-16 mono audio, and in-memory media.
- [Phase 01]: Use the exact public nesturbator commit 2338608ab184f040620a30d17756f5e06a42d4e3 through the embedded static target.
- [Phase 01]: The approved create/destroy probe established the exact pin prerequisite; Phase 2 completed the real session and named failure cases, and Phase 3 completed local save/restart and controlled pre-rename recovery.
- [Phase 01]: Track source API, binary ABI, behavior, persistent-media, and snapshot compatibility as separate claims.
- [Phase 01]: Kept `src/synthetic.c` unchanged after the Phase 1 lifecycle/boundary checks; Phase 2 later corrected malformed-load status classification and added regression coverage.
- [Phase 01]: Calibrate the independent session oracle with the same literal comparison, requiring a successful normal run and exact wrong-video mismatch.
- [Phase 01]: Use standard macos-15 arm64 hosted execution and log the actual provider image and toolchain versions on each run.
- [Phase 01]: Pin official actions/checkout v7.0.1 to full SHA 3d3c42e5aac5ba805825da76410c181273ba90b1 and disable credential persistence.
- [Phase 01]: Keep GitHub Actions manual-only and activation-gated. The one approved public macOS arm64 run succeeded and its allowance is spent; a later dispatch requires separate authorization.
- [Phase 01]: Publish only the approved 20-file source-only tree under Apache-2.0 without importing the planning/history-bearing repository; the initial public commit is `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`.
- [Phase 01]: Do not configure cache or artifact upload without measured timing value or an identified retention need.
- [Phase 02]: Keep the pinned Nesturbator adapter thin and report frame progress, source-reported ticks, and software A/V as separate measured values.
- [Phase 02]: Named refused-load and frame/JAM cases preserve the prior usable session; broader CORE-03 parser-input coverage remains pending.
- [Phase 02]: Classify missing or malformed synthetic load spans as invalid arguments; a well-formed request can still be unsupported.
- [Phase 02]: `./scripts/check.sh` is the canonical local/CI command and requires the nine scoped checks, including calibrated negative controls.
- [Phase 02]: Evidence is limited to the selected local macOS arm64 profile; no hosted, hardware, installed-consumer, or other-target claim is made. Phase 3 separately established local save/restart behavior.
- [Phase 03]: Media copy and import are serialized per instance; no cross-thread coherence is claimed.
- [Phase 03]: Save content identity uses the generated cartridge SHA-256; configuration and media identity remain distinct.
- [Phase 03]: Imports are accepted only after content load and before the first positive guest advancement.
- [Phase 03]: Keep synthetic content bounded to the project-owned LFT1 test signature rather than adding a general cartridge or media format.
- [Phase 03]: Use profile media extent for fixed/dynamic capability and lf_media_info.extent_bytes for exact loaded geometry.
- [Phase 03]: Keep content/configuration identity, save serialization, and durable acknowledgment in the host consumer.
- [Phase 03]: Treat rename as the ordinary local save commit point and limit evidence to serialized pre-rename failure recovery.
- [Phase 03]: Two distinct fresh restorers recover the committed generated save, and the local macOS arm64 check passes; OS-crash, power-loss, post-rename, multi-writer, cross-core, and broader platform recovery remain unqualified.
- [Phase 04]: Use the exact pinned Nesturbator CMake package as a separately declared dependency, then assert its imported config and archive, the libfuturo config and archive, and the public include directory all resolve under the moved prefix. — The package remains relocatable and preserves separate package identity/notices. Explicit path assertions and a real downstream link show that the consumer used installed artifacts rather than source or build files.
- [Phase 04]: Use reversible directory permission blocking during the installed-consumer configure, build, and run stages; keep normal and SIGTERM cleanup controls as required path-isolation prerequisites. — The macOS sandbox-exec candidate was unavailable in this environment. Directory permission blocking was tested against the actual checkout, build, and stage paths; the child probes failed to traverse/read them, and both ordinary completion and deliberate SIGTERM restored the exact prior modes. This is local proof, not a security sandbox.
- [Phase 04]: Keep generated fixture construction and literal save expectations in separate consumer-owned headers. — This keeps the expected save bytes independent from the code that generates the MMC1 test image.
- [Phase 04]: Use stable IDs for shared contract obligations and keep profile-specific values in profile documentation. — This ties public declarations, examples, profiles, and conformance assertions to one shared normative baseline while preserving each selected core profile as the authority for its own concrete limits and behavior.
- [Phase 04]: Classify CTest cancellation from a recorded process signal and exit status alongside the fresh JSON inventory and JUnit report. — The local CTest interruption probe showed SIGTERM exits 143 and leaves JUnit absent, while ordinary failure, timeout, and missing registration have other report/log evidence. JUnit alone cannot identify cancellation, so the route retains parent-process facts and fails closed when they are absent.

### Pending Todos

None yet.

### Blockers/Concerns

- **Phase 2 — CORE-03 parser coverage:** The refreshed verifier reports gaps_found. The named malformed/truncated/unsupported, size, and allocator cases pass with same-history checks. The broader unclassified parser-input space remains unverified, so CORE-03 stays pending. No later phase currently claims this gap; assign bounded follow-up verification or explicitly revise the requirement before milestone close. See [verification](phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md).
- **Remaining phase verification snapshots:** Phase 01 now passes with a current fingerprint, preserved local evidence, resolved code-review findings, and validated metadata. Phase 02 now has a current `gaps_found` report for CORE-03. Phases 03–04 remain stale, and the two shared documentation fixes made Phase 01 stale again (README.md and docs/nesturbator-seams.md only). Plan the Phase 02 gap first, finish source/docs changes, then refresh the affected snapshots; `verify-work` alone cannot refresh fingerprints. The historical [audit](v1-MILESTONE-AUDIT.md) remains unchanged.
- **Milestone version metadata:** The initial milestone is named but has no release version in ROADMAP/state. The audit uses v1 only for the accepted requirement set; choose/reconcile a release version before a later archive/tag action.
- **Profile limits:** Phases 1–4 evidence is local macOS 26.6.2 arm64 only. Hosted CI after Phase 1, hardware, and other targets remain unverified; the one approved hosted dispatch from Phase 1 remains spent.
- **Preserved authority limits:** No sibling changes or upstream CI/campaign/hardware runs are authorized. Existing nesturbator/muhtari stops remain intact; public consumer builds must not invoke them indirectly.
- **One-time publication/CI authority:** `szTheory/libfuturo` is public from the approved 20-file source-only tree under Apache-2.0. Run 41255584562 was the single approved hosted dispatch and succeeded. Its allowance is spent; no further hosted dispatch or retry is authorized by that approval.

## Deferred Items

Initial product deferrals live in [REQUIREMENTS.md](REQUIREMENTS.md#v2-requirements) and [PRODUCT-ROADMAP.md](PRODUCT-ROADMAP.md); none is silently promoted here.

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Milestone close | No milestone has closed | Not applicable | - | - |

## Session Continuity

Last session: 2026-11-01T18:08:45Z
Stopped at: Phase 02 verification refresh complete; acceptance remains pending for CORE-03
Resume file: .planning/phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md
Next useful action: Maintainer runs `$gsd-plan-phase 02 --gaps` to define bounded parser-input coverage and closure criteria. No user-run product tests are assigned. Do not re-execute the three completed plans. The final `./scripts/check.sh` passed fourteen CTests and the separate relocated consumer (all fifteen required outcomes); evidence is preserved under the Phase 02 evidence directory. Standard review found two stale-documentation warnings, both fixed and recorded; no confirmed implementation defect was found. Current CORE-03 remains partial, not accepted risk or human UAT. Phase 01 is stale again only because the reviewed README/seam corrections changed covered files; Phases 03–04 also require later supported refresh. Complete pending shared source/docs work before repeating those snapshots to avoid duplicate refreshes. No phase.complete call, next-phase execution, hosted run, release, publication or archive was performed. Historical hosted acceptance remains bound to its original identity and spent allowance. Decisions, evidence and current position are saved in .planning for the local commit; no user action is needed to preserve this handoff.
