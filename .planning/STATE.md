---
gsd_state_version: "1.0"
current_phase: 04
status: completed
stopped_at: Milestone audit gaps found — CORE-03 partial and all phase verification records stale
last_updated: "2026-11-01T17:23:01Z"
last_activity: 2026-11-01
last_activity_desc: Initial milestone audit complete; closure blocked by coverage and stale verification
state_head: dcb12c36ab38794ddaf34a306f5be544d0332a18
progress:
  total_phases: 4
  completed_phases: 4
  total_plans: 15
  completed_plans: 15
  percent: 100
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-11-01)

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Milestone audit found closure gaps; refresh phase verification and close CORE-03

## Current Position

Phase: 04 — Reproducible Installed Consumer
Plan: 4 of 4 complete
Status: Phase plans complete; milestone audit found gaps
Last activity: 2026-11-01 — milestone audit and retained-evidence cross-reference complete

Progress: [██████████] 100%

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
- The initial outcome is a native headless public consumer with a real nesturbator adapter, game-written saves across fresh processes, and a relocated installed-consumer route. Phases 1–4 plans are complete; the [milestone audit](v1-MILESTONE-AUDIT.md) found CORE-03 partial and all four verifier reports stale. The milestone remains open.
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

- **Phase 2 — CORE-03 parser coverage:** The named malformed/truncated/unsupported, size, and allocator cases pass with same-history checks. The broader unclassified parser-input space remains unverified, so CORE-03 stays pending. No later phase currently claims this gap; assign bounded follow-up verification or explicitly revise the requirement before milestone close. See [verification](phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md).
- **All phase verification snapshots:** The supported freshness query marks Phases 1–3 stale after shared source/docs changed and Phase 4 stale after a newer clean-source run replaced covered evidence. Historical phase verdicts are passing, and retained current-source results pass, but neither refreshes verifier fingerprints. Resume `$gsd-execute-phase 01`, then the remaining phase verification gates. `verify-work` alone cannot refresh them. See [audit](v1-MILESTONE-AUDIT.md).
- **Phase 1 validation metadata:** Its legacy `status: complete` is not the current `validated` state. Audit discovery classifies it NOT-VALIDATED; `$gsd-validate-phase 1` should reconcile the existing evidence without inventing wave-0 execution.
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

Last session: 2026-11-01T17:23:01Z
Stopped at: Milestone audit complete with gaps; no closure phase or archive started
Resume file: .planning/v1-MILESTONE-AUDIT.md; .planning/audits/v1-evidence.json
Next useful action: Maintainer runs `$gsd-execute-phase 01` to resume the stale verifier gates for completed plans. Preserve the spent hosted/publication allowance; later phases also need verifier refresh. The audit records Phase 1 validation reconciliation and a proposed bounded CORE-03 closure phase. Context is safe to clear after local audit preservation; no user-run product tests are assigned.
