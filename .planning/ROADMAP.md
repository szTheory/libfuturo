# Roadmap: libfuturo

**Status:** APPROVED — Phases 1–4 plans complete; milestone audit found closure gaps

**Milestone:** Initial experimental native headless integration

**Project mode:** mvp — vertical slices

**Granularity:** standard

## Overview

A host integrator first runs a prescribed synthetic session through the public C SDK, then runs a real nesturbator session through the same boundary, preserves game-written progress across fresh processes, and reproduces the complete journey from a relocated installation. Each slice develops its normative rules, implementation, examples and automated checks together. The final slice closes the complete public adoption and acceptance route; specification and testing begin in Phase 1.

The maintainer approved the [requirements](REQUIREMENTS.md) and this four-phase vertical-slice roadmap. Phases 1–4 have local public-consumer evidence on macOS arm64; Phase 3 verified generated-fixture save/restart and controlled pre-rename recovery, and Phase 4 verified the same journey from relocated installed artifacts. The latest `./scripts/check.sh` route passed 20/20 CTests and all 22 required result rows, including distinct installed save/restart, installed load/refusal, and the Phase 02 iNES v1 implicit-CHR-RAM load proof. Phase 02 plans are executed, but the phase remains in progress with the CORE-03 broad parser-input gap pending. Hosted execution after Phase 1, hardware, and other-target qualification are not claimed; the earlier one-run hosted allowance remains spent.

## Phases

- [x] **Phase 1: Executable Synthetic Session** - A C host runs a prescribed session through the public SDK with explicit input, guest progress, outputs and lifecycle. (completed 2026-10-31)
- [ ] **Phase 2: Real-Core Session and Defined Failures** - The same host runs a publicly pinned nesturbator adapter and observes truthful load, execution and failure behavior. (plans complete; 2026-11-01 refresh found CORE-03 acceptance gap)
- [x] **Phase 3: Game Progress Across Process Restart** - The real fixture writes persistent progress that a fresh process restores, with failed host writes preserving the previous commit. (completed 2026-11-01)
- [x] **Phase 4: Reproducible Installed Consumer** - An integrator reproduces the complete proof from relocated public artifacts and receives calibrated, truthful verification results. (completed 2026-11-01)

## Delivery and Acceptance Rules

- Requirement mappings identify one primary phase responsible for final acceptance. Work may start earlier and later slices retain regression coverage. In particular, Phase 4 owns complete baseline specification/conformance/automation acceptance, not their initial creation.
- Phase 1 includes a bounded initial nesturbator adapter build/load probe against a declared public pin and an explicit mapping of timing, output and save seams. Phase 2 completes the real session before save semantics and the baseline are finalized. A public-pin/API blocker is recorded immediately; synthetic work cannot replace the real-core gate.
- From Phase 1, expose a canonical local verification entry point and have this project's CI invoke the same checks for the delivered slice. Include meaningful happy, error and boundary assertions with independently stated expected results. Extend that route with real-adapter, save-restart and installed-consumer checks as those capabilities arrive. Calibrate consequential assertions when introduced; Phase 4 closes complete coverage and required-result aggregation.
- Phase planning names the observable result, public consumer boundary, executable command, failure case and oracle for each acceptance behavior. The agent performs repeatable engineering verification and records actual references/results under [WORKFLOW.md](WORKFLOW.md). Maintainer approval and required phase boundaries remain separate decisions.
- Public checks use this checkout and declared public inputs. Build only the needed upstream library targets with unrelated upstream tests/campaigns disabled. No private sibling includes, unreleased local changes, other-project edits, upstream workflow advancement, stopped campaigns or hardware runs are implied.
- The selected deployment is trusted in-process source/static integration. Native callers obey documented pointer, handle and lifetime preconditions; defined errors do not provide crash containment. Capabilities and numeric limits describe the actual selected core/profile.
- Guest-work bounds, declared atomic-quantum overshoot and actual guest progress remain separate from wall-time deadlines or preemption. The first real profile is frame-oriented; do not invent arbitrary-cycle yields, sub-frame input precision or concurrency.
- The host owns storage and durable acknowledgment. Persistent game media, machine snapshots and host durable revisions are separate concepts. Snapshot restore remains unsupported unless its rejection-without-mutation guarantee is established; snapshots are not a completion dependency.
- Browser/player GUI work, muhtari comparison, plugins, crash isolation and other [v2 requirements](REQUIREMENTS.md#v2-requirements) remain deferred. Refresh the [rolling product roadmap](PRODUCT-ROADMAP.md) at meaningful transitions without promoting candidates implicitly.

## Phase Details

### Phase 1: Executable Synthetic Session

**Goal:** As a host author, I want to compile and run a small C program against the public SDK, so that I can observe a complete prescribed synthetic session with explicit ownership, timing, and output behavior.
**Mode:** mvp
**Depends on:** Nothing (first phase)
**Requirements:** SPEC-02, SDK-01, CORE-01, CORE-02, CORE-04, CORE-05, CORE-06, CORE-07, CONF-01
**Success Criteria** (what must be TRUE):

1. A C host compiles using public SDK declarations without implementation-private headers, language objects or UI/device types; its documentation identifies experimental surfaces and separates API, ABI, behavior, persistent-media and snapshot compatibility claims.
2. The host queries synthetic identity, capabilities and applicable limits, sees explicit unsupported results, and creates/uses/destroys an owned instance under serialized-call rules, including cleanup after a controlled partial-initialization failure.
3. Logical input produces prescribed software video and bounded audio through the public host path, with the sample ordering, format, dimensions/stride/extent, audio layout/count/rate and buffer ownership/lifetimes sufficient to interpret the results.
4. Bounded execution reports the declared guest-time unit, actual progress, stop reason and permitted atomic-quantum overshoot; the consumer does not mistake a guest-work bound for a wall-time guarantee.
5. The runnable synthetic example produces independently prescribed input/execution/A/V/persistent-media results, and the initial canonical local/CI checks exercise successful sessions plus representative invalid requests and buffer boundaries rather than only compilation.

**Plans:** 5/5 plans complete; 5/5 complete
**Wave 1**
- [x] 01-01-PLAN.md

**Wave 2**
- [x] 01-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 01-03-PLAN.md

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 01-04-PLAN.md

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 01-05-PLAN.md

**UI hint:** no

### Phase 2: Real-Core Session and Defined Failures

**Goal:** As a host integrator, I want to run a real NES core through libfuturo, so that I can observe defined failure behavior.
**Mode:** mvp
**Depends on:** Phase 1
**Requirements:** CORE-03, CORE-08, CONF-02, REAL-01
**Success Criteria** (what must be TRUE):

1. The host creates, loads, supplies logical input, advances, consumes described software A/V and closes an exact public nesturbator pin through a thin libfuturo-owned adapter using its existing public C library; the generated cartridge and narrow library build require no private sibling files or upstream campaign execution.
2. For the selected frame-oriented profile, the host observes the real input sampling boundary, output conversion/layout, actual guest progress, stop reason and supported limits without fabricated timing precision or unsupported capabilities.
3. Bounded content and effective machine configuration load successfully; refused validation and controlled allocation failures preserve the prior usable session according to the documented load postcondition.
4. The host distinguishes invalid, unsupported, over-limit and resource-exhaustion results, observes their specified state effects, and cannot count partial guest progress or an incomplete frame as full success.
5. Deterministic synthetic scenarios exercise short/boundary buffers, bounded-output pressure and controlled resource failures through the public boundary; the canonical route includes the real adapter and detects a deliberately wrong consequential result for the behavior it asserts.

**Plans:** 8/8 plans executed. All gap-closure plans have summaries; the current Phase 02 verification still reports the broad CORE-03 parser-input gap.

**Wave 1**
- [x] 02-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 02-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 02-03-PLAN.md

**Wave 4** *(consumes completed Wave 3; gap closure begins)*
- [x] 02-04-PLAN.md — Public battery-preservation tracer and 66 admission/header cases

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 02-05-PLAN.md — Complete finite 307-case parser matrix

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 02-06-PLAN.md — 21 allocation layouts, executable positives and status/state calibration

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 02-07-PLAN.md — Isolated parser/CPU instrumentation and normal archive checks

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 02-08-PLAN.md — Focused installed proof, fail-closed aggregation and evidence reconciliation

[Finite matrix](phases/02-real-core-session-and-defined-failures/02-LOAD-MATRIX.md) and [planning checks](phases/02-real-core-session-and-defined-failures/02-GAP-PLAN-CHECK.md). The latest I04-01 public-load result is recorded in [validation](phases/02-real-core-session-and-defined-failures/02-VALIDATION.md); it does not close the broader CORE-03 gap.
**UI hint:** no

### Phase 3: Game Progress Across Process Restart

**Goal:** A host integrator can preserve real game-written progress across fresh processes and recover the previous committed save after a controlled host-storage failure.
**Mode:** mvp
**Depends on:** Phase 2
**Requirements:** SAVE-01, SAVE-02, SAVE-03, SAVE-04, REAL-02
**Success Criteria** (what must be TRUE):

1. The host obtains stable copies of real game-written persistent bytes with the loaded session's identity, geometry and change information, without retaining an invalidated live core pointer or treating host imports as guest writes.
2. Before execution begins, the host imports compatible saved bytes; wrong identity or size is refused before live save contents change, with checks covering the real adapter's writable-span mapping and synthetic failure cases.
3. One host process runs the generated save-capable cartridge and commits game-written progress, exits, and a second fresh process loads/imports those bytes and observes the independently expected continued progress through the real core.
4. A controlled host write failure leaves the previous committed save recoverable, while successful acknowledgment names the exact payload/generation actually written; serialization or a dirty flag alone never counts as durable storage.
5. An integrator regenerates the real input/A/V/save fixtures from owned source and recorded generation inputs, checks their identities and applicable rights/notices, and runs the save/restart and failed-write checks through the growing canonical verification route.

**Plans:** 3/3 plans complete; phase verification passed
**Wave 1**
- [x] 03-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 03-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 03-03-PLAN.md

**Cross-cutting constraints:**
- Repeating the same import after successful load and before positive guest advancement leaves the same live media bytes and does not increment guest-change generation; import after positive advancement is rejected without mutation.
- Imports are serialized per instance; concurrent use remains unsupported, and tests make no simultaneous importer/guest-advance guarantee.

**UI hint:** no

### Phase 4: Reproducible Installed Consumer

**Goal:** As a new integrator, I want to reproduce the complete native headless journey using installed public artifacts, so that I can tell exactly which contract obligations and profile were verified.
**Mode:** mvp
**Depends on:** Phase 3
**Requirements:** SPEC-01, CONF-03, CONS-01, CONS-02, AUTO-01, AUTO-02, AUTO-03
**Success Criteria** (what must be TRUE):

1. A separate consumer builds and runs the real input/A/V/save-restart journey against a staged and relocated SDK/core installation using only installed public files and declared dependencies, without source-tree or original staging-path access.
2. A new integrator follows documented public inputs and commands to reproduce the supported proof and identify the exact core, host, build, target profile and artifact identities exercised; unrun/unsupported profiles remain explicit.
3. Core and host authors can implement the baseline from normative lifecycle, ownership/lifetime, time/input, limit, error and owning-layer postcondition rules that agree with the public declarations, examples and verified behavior.
4. Deliberate bounded implementation violations cause conformance to fail with the relevant obligation and actionable failure; the controls demonstrate that the consequential assertions are not vacuous.
5. One canonical required route runs locally and in this project's CI across real-adapter, relocated-consumer and fresh-process save seams; aggregation rejects required failure, unexpected skip/cancellation or missing proof, keeps advisory/unsupported statuses distinct, and supplies agent-executed verification references and truthful outcomes to the maintainer.

**Plans:** 4/4 plans complete
Plans:
**Wave 1**
- [x] 04-01-PLAN.md — Relocated installed consumer tracer

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 04-02-PLAN.md — Complete real-core save/restart from installed artifacts

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 04-03-PLAN.md — Normative baseline and calibrated conformance

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 04-04-PLAN.md — Identity record and fail-closed canonical verification
**UI hint:** no

## Progress

Execution order, after the relevant phase planning: Phase 1 → Phase 2 → Phase 3 → Phase 4. No plan count is estimated before planning.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Executable Synthetic Session | 5/5 | Complete    | 2026-10-31 |
| 2. Real-Core Session and Defined Failures | 8/8 | In Progress — gap closure; CORE-03 pending | Pending |
| 3. Game Progress Across Process Restart | 3/3 | Complete    | 2026-11-01 |
| 4. Reproducible Installed Consumer | 4/4 | Complete    | 2026-11-01 |

## Coverage and Evidence Limits

All 25 approved v1 requirements map exactly once to a primary phase: 9 in Phase 1, 4 in Phase 2, 5 in Phase 3 and 7 in Phase 4. Phase 4 passed verification; its canonical route also passes the earlier phases' regression checks. The [milestone audit](v1-MILESTONE-AUDIT.md) supports 24/25 requirements and traces 18/18 integration connections and 7/7 retained-evidence flows. Phase 01’s verification refresh now passes with a current fingerprint and retained local evidence; its legacy validation status is reconciled as `validated` without inventing Wave 0. Phase 02 now has a current `gaps_found` report: the named cases pass but broad CORE-03 parser-input coverage is pending. Its refreshed local canonical route and review fixes pass. The shared README/seam corrections made Phase 01 stale again; Phases 03–04 remain stale. The checked gap plans define bounded coverage; run `$gsd-execute-phase 02 --gaps-only` to implement them, complete shared source/docs work, then separately refresh affected snapshots; the historical audit does not restamp fingerprints. The Phase 01 refresh also fixed escaped-trigger scanning and clarified disjoint output spans, with a clean focused review and passing canonical route. CORE-03's broad parser-input coverage is the sole pending v1 requirement. No later phase currently claims CORE-03's unclassified parser-input gap, so assign bounded follow-up verification or explicitly revise the requirement before milestone close. See [REQUIREMENTS.md](REQUIREMENTS.md#traceability). No v2 requirement is assigned.

The [research summary](research/SUMMARY.md), [nesturbator source review](../docs/research/upstream-2026-10-31/09-nesturbator-integration.md) and [owned-core sequence](../docs/research/upstream-2026-10-31/11-owned-core-sequence.md) informed the approved order. They are source observations and recommendations, not runtime proof. The exact public pin `2338608ab184f040620a30d17756f5e06a42d4e3` passed a generated NROM session, literal A/V checks, named load/frame failures, generated-fixture save/restart, and controlled pre-rename recovery through the public consumer on local macOS 26.6.2 arm64. The retained clean-source canonical route passed 14/14 CTests and all 15 required result rows with Apple Clang 21.0.0 (clang-2100.1.1.101), CMake/CTest 4.4.3, and macOS SDK 26.5. The audit inspected that run without rerunning product tests. The relocated consumer and save/restart route are verified for this profile. CORE-03's broad unclassified parser-input space, hosted CI after Phase 1, hardware, and other-target rows remain unverified.

A future failure in the selected real-core route must remain visible and preserve the accepted real-core/progress outcome; any core substitution requires an explicit requirements/roadmap revision. This roadmap does not authorize publication or renew any upstream safety stop.
