# Roadmap: libfuturo

## Milestones

- ✅ **v1.0 Initial experimental native headless integration** — completed and archived 2026-11-01; Phases 1–4, 20 plans. See the [roadmap archive](milestones/v1.0-ROADMAP.md), [requirements archive](milestones/v1.0-REQUIREMENTS.md), and [milestone audit](milestones/v1.0-MILESTONE-AUDIT.md).
- ✅ **v1.1 Muhtari Second-Core Contract Proof** — completed and archived 2026-11-02; Phases 5–6, 7 plans, 17 tasks. All seven requirements passed the milestone audit for the selected local macOS arm64 profile; the canonical route passed 29/29 CTests and 33/33 required result rows. See the [roadmap archive](milestones/v1.1-ROADMAP.md), [requirements archive](milestones/v1.1-REQUIREMENTS.md), and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md).
- 📋 **v1.2 Native Interactive Host** — Phases 7–8 proposed for roadmap approval; seven approved requirements, no implementation started.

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

**Milestone Goal:** A separate macOS native host consumes a relocated installed libfuturo package through only `muhtari-ntsc-v1`, presenting indexed video, accepting keyboard controls, playing PCM, and pacing one-frame advances with defined cleanup and errors.

- [ ] **Phase 7: Installed Visual Host** - Launch the diagnostic from relocated installed artifacts, present its video, and close or reject content with controlled cleanup.
- [ ] **Phase 8: Paced Interactive Audio** - Complete the host with every supported keyboard control, native PCM playback, and the profile's exact frame cadence.

## Phase Details

### Phase 7: Installed Visual Host
**Goal**: An integrator can launch a separate macOS host from a relocated package, see the Muhtari diagnostic, and end or reject a session with controlled cleanup.
**Depends on**: Phase 6 (completed installed Muhtari public-session baseline)
**Requirements**: HOST-01, HOST-02, HOST-03, HOST-07
**Success Criteria** (what must be TRUE):
  1. An integrator can configure and link the separate host against relocated `libfuturo::libfuturo` artifacts without headers, libraries, or dependencies resolving into the source or build tree.
  2. A user can supply content to the host and open the project-authored Muhtari diagnostic through public profile/session APIs selecting only `muhtari-ntsc-v1`.
  3. The native window visibly presents the diagnostic's 320 × 242 INDEX8 frames using a documented deterministic host palette mapping, with original pixel indices preserved.
  4. Closing the host stops scheduling and any active audio, destroys the instance, and releases owned session/content buffers; unreadable or invalid content reports a controlled error and reaches the same cleanup.
**Plans**: TBD
**UI hint**: yes

### Phase 8: Paced Interactive Audio
**Goal**: A user can control the diagnostic with the keyboard while the native host plays Muhtari audio and advances at the declared frame cadence.
**Depends on**: Phase 7
**Requirements**: HOST-04, HOST-05, HOST-06
**Success Criteria** (what must be TRUE):
  1. A user can exercise every logical joystick control supported by the selected profile using documented keyboard mappings, and the diagnostic reflects input sampled at advance start.
  2. The diagnostic's returned signed-16 mono PCM at 48 kHz reaches the macOS audio path, with no libfuturo calls from the audio callback.
  3. A running session follows the profile's exact `39375000/656711` steady-state cadence and documented first-interval rule, submits at most one frame per `lf_advance`, and does not synthesize guest ticks.
  4. Closing the interactive session stops both scheduling and audio and releases its instance and owned buffers, retaining Phase 7's cleanup behavior after audio integration.
**Plans**: TBD
**UI hint**: yes

Phase 8 rechecks the Phase 7 lifecycle obligation with audio active; HOST-07 remains assigned only to Phase 7. Each phase carries its own installed-consumer acceptance evidence and necessary regression checks rather than deferring verification to a separate phase.

## Progress

**Execution Order:** Phase 7 → Phase 8. Plan counts are determined during phase planning.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 7. Installed Visual Host | 0/TBD | Not started | - |
| 8. Paced Interactive Audio | 0/TBD | Not started | - |

## Scope and Acceptance Limits

- All seven approved requirements map exactly once: four to Phase 7 and three to Phase 8. Detailed acceptance commands, independent diagnostic/palette/input/PCM/cadence oracles, and lifecycle failure controls belong in the phase plans. No host behavior is verified by this roadmap.
- Use the current public contract and existing Muhtari NTSC profile. Apple system frameworks and a thin Objective-C host shell are the implementation recommendation; host framework dependencies remain outside the SDK's mandatory runtime surface. No new API requirement is created.
- Qualification is limited to the selected local macOS arm64 host route. The spent hosted-CI allowance is not renewed; no hardware checks, sibling work, publication, or release is authorized. Browser and other-platform support remain unqualified; software release `0.1.0` remains unpublished.
- Playstead adoption, machine state, finer-time/event input, browser work, SDL3, other cores/profiles/platforms, and full player UX remain deferred. The selected trusted core runs in-process; controlled errors do not establish crash isolation.
