# Roadmap: libfuturo

## Milestones

- ✅ **v1.0 Initial experimental native headless integration** — completed and archived 2026-11-01; Phases 1–4, 20 plans. See the [roadmap archive](milestones/v1.0-ROADMAP.md), [requirements archive](milestones/v1.0-REQUIREMENTS.md), and [milestone audit](milestones/v1.0-MILESTONE-AUDIT.md).
- ✅ **v1.1 Muhtari Second-Core Contract Proof** — completed and archived 2026-11-02; Phases 5–6, 7 plans, 17 tasks. All seven requirements passed the milestone audit for the selected local macOS arm64 profile; the canonical route passed 29/29 CTests and 33/33 required result rows. See the [roadmap archive](milestones/v1.1-ROADMAP.md), [requirements archive](milestones/v1.1-REQUIREMENTS.md), and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md).
- 📋 **v1.2 Native Interactive Host** — approved high-level Phases 7–8; all seven Phase 7 plan summaries are complete, verification is open pending verifier review, and Phase 8 remains unplanned.

## Phases

<details>
<summary>✅ v1.0 Initial experimental native headless integration (Phases 1–4) — completed 2026-11-01</summary>

- [x] Phase 1: Executable Synthetic Session — 5/5 plans, completed 2026-10-31.
- [x] Phase 2: Real-Core Session and Defined Failures — 8/8 plans, completed 2026-11-01.
- [x] Phase 3: Game Progress Across Process Restart — 3/3 plans, completed 2026-11-01.
- [x] Phase 4: Reproducible Installed Consumer — 4/4 plans, completed 2026-11-01.

</details>

<details>
<summary>✅ v1.1 Muhtari Second-Core Contract Proof (Phases 5–6) — completed 2026-11-02</summary>

- [x] Phase 5: Installed Muhtari Session — 3/3 plans, completed 2026-11-02.
- [x] Phase 6: Durable Muhtari Progress and Verification — 4/4 plans, completed 2026-11-02.

</details>

### v1.2 Native Interactive Host

**Milestone Goal:** A separate macOS native host consumes a relocated installed libfuturo package through only `muhtari-ntsc-v1`. Phase 7 provides the earliest silent dogfood route with caller-supplied content, indexed video, keyboard controls, profile cadence, defined cleanup, and automated production-view pixels/geometry evidence; Phase 8 adds PCM audio. A user-selected title is optional and does not establish broad compatibility.

- [x] **Phase 7: Silent Interactive Host** - Run caller-supplied content through relocated installed artifacts, present video, accept keyboard input, follow the profile cadence, and close or reject content with controlled cleanup. (completed 2026-11-03)
- [x] **Phase 8: Native Audio Output** - Deliver the profile's PCM through the macOS audio path and preserve safe lifecycle behavior while audio is active. (completed 2026-11-03)

## Phase Details

### Phase 7: Silent Interactive Host
**Goal**: The maintainer can launch a separate macOS host from a relocated package, try a locally supplied A78 accepted by the selected Muhtari profile without audio, and control it with the keyboard. The generated diagnostic remains the automated fixture; trying a separate title is optional and does not gate completion.
**Depends on**: Phase 6 (completed installed Muhtari public-session baseline)
**Requirements**: HOST-01, HOST-02, HOST-03, HOST-04, HOST-06, HOST-07
**Success Criteria** (what must be TRUE):
  1. An integrator can configure and link the separate host against relocated `libfuturo::libfuturo` artifacts without headers, libraries, or dependencies resolving into the source or build tree.
  2. The host opens caller-supplied A78 content only through `muhtari-ntsc-v1` and does not depend on diagnostic-specific bytes or output; automated acceptance runs the project-authored diagnostic through the same path.
  3. The native window presents Muhtari's 320 × 242 INDEX8 output using a documented deterministic host palette mapping, with original pixel indices preserved; the generated diagnostic passes independent RGB checks on both the test-created layer and relocated production `LFHostView`, including actual fit/letterbox geometry.
  4. Keyboard input maps all logical joystick controls for the selected profile and is sampled at the documented advance-start point.
  5. Native event handling remains responsive while serialized guest calls run; the host advances no more than one frame per call at the exact profile cadence and first-interval rule. Closing stops new work, waits for an in-flight call to return, then destroys the instance and releases owned buffers; unreadable or invalid content reaches the same controlled cleanup.
**Plans**: 7/7 plans complete
**Wave 1**
- [x] 07-01-PLAN.md — Launch one relocated native session from content selection through presentation and close

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 07-02-PLAN.md — Open caller-selected content through a bounded common file reader

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 07-03-PLAN.md — Control both joysticks through the game view's native responder chain

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 07-04-PLAN.md — Preserve exact guest pacing under timer delay and sustained overload

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 07-05-PLAN.md — Render raw indices through an independently checked native display adapter

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 07-06-PLAN.md — Require complete relocated native-host evidence in the canonical check

**Wave 7** *(gap closure after Wave 6)*
- [x] 07-07-PLAN.md — Capture production LFHostView pixels and geometry in required relocated evidence

**Verification**: Open pending Phase 7 verifier review. Plan execution does not close the phase gate.
**UI hint**: yes

### Phase 8: Native Audio Output
**Goal**: The native host delivers Muhtari PCM to the macOS audio path while keeping libfuturo calls out of the audio callback and preserving safe shutdown.
**Depends on**: Phase 7
**Requirements**: HOST-05
**Success Criteria** (what must be TRUE):
  1. Returned signed-16 mono PCM at 48 kHz reaches the macOS audio path during the interactive session.
  2. The audio callback consumes prepared PCM without calling libfuturo or doing guest work.
  3. Closing an active audio session stops audio and new scheduling, waits for any in-flight guest call to return, and releases the instance and owned buffers using Phase 7's cleanup behavior.
**Plans**: 2/2 plans complete
Plans:
**Wave 1**
- [x] 08-01-PLAN.md — Deliver live Muhtari PCM through the macOS host and fail-closed native smoke

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 08-02-PLAN.md — Verify pool/lifecycle behavior and bind live output into relocated evidence
**UI hint**: yes

HOST-07 remains assigned to Phase 7; Phase 8 rechecks the lifecycle with audio active. Each phase carries its own installed-consumer acceptance evidence and necessary regression checks rather than deferring verification to a separate phase.

## Progress

**Execution Order:** Phase 7 → Phase 8. Plan counts are determined during phase planning.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 7. Silent Interactive Host | 7/7 | Complete    | 2026-11-03 |
| 8. Native Audio Output | 2/2 | Complete    | 2026-11-03 |

## Scope and Acceptance Limits

- All seven approved requirements map exactly once: six to Phase 7 and one to Phase 8. Detailed acceptance commands, independent diagnostic/palette/input/PCM/cadence oracles, and lifecycle failure controls belong in the phase plans. No host behavior is verified by this roadmap. The host must accept caller-supplied content; the generated diagnostic is the automated fixture. A manual title try is optional, not a milestone gate or support promise.
- Use the current public contract and existing Muhtari NTSC profile. Apple system frameworks and a thin Objective-C host shell are the implementation recommendation; host framework dependencies remain outside the SDK's mandatory runtime surface. No new API requirement is created.
- Qualification is limited to the selected local macOS arm64 host route. The spent hosted-CI allowance is not renewed; no hardware checks, sibling work, publication, or release is authorized. Browser and other-platform support remain unqualified; software release `0.1.0` remains unpublished.
- Playstead adoption, machine state, finer-time/event input, browser work, SDL3, other cores/profiles/platforms, and full player UX remain deferred. The selected trusted core runs in-process; controlled errors do not establish crash isolation.
- `lf_advance` is synchronous, calls on an instance are serialized, and the contract does not provide a wall-clock deadline or cancellation. Keep guest work off native event and audio callback threads; close waits for an in-flight call to return and cannot promise bounded shutdown if that call hangs.
