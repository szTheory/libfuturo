# Roadmap: libfuturo

## Milestones

- 🚧 **v1.3 — Linux Profile-Aware Reference Host** — selected for Ubuntu 24.04 LTS x86_64; current roadmap below. SDL 3.4.20 remains a candidate pending native feasibility evidence. See [context](MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md), and [research](research/v1.3-linux-profile-aware-host/SUMMARY.md).
- ✅ **v1.2 — Unified macOS Reference Player: GabbaBoy DMG** — completed and archived 2026-11-20; all three phases and 11 requirements passed. See [audit](milestones/v1.2-MILESTONE-AUDIT.md) and [archive](milestones/v1.2-ROADMAP.md).
- ✅ **v1.1 — A78 Console Select Support** — Phase 3 completed and archived 2026-11-19. See [audit](milestones/v1.1-MILESTONE-AUDIT.md) and [archive](milestones/v1.1-ROADMAP.md).
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete; Phase 2 exact-source and notarization release gates remain pending. See [archived roadmap](milestones/v1.0-ROADMAP.md).

## 🚧 v1.3 — Linux Profile-Aware Reference Host

## Phases

- [x] **Phase 7: Exact A78 and DMG Consumer Qualification** - Freshly prove the exact source and relocated installed public consumers for both pinned profiles. (completed 2026-11-21)
- [ ] **Phase 8: Ubuntu Window, Picker, and Audio Feasibility** - The first three plans are execution history. Attempt 3 returned terminal `Failed`/`-1` with no guest result and consumed its send allowance. The remaining plans cover local validation, read-only delivery diagnosis, and a conditional fixed attempt requiring separate approval. SDL remains unselected and Phases 9–10 stay gated.
- [ ] **Phase 9: Profile-Aware Linux Reference Player** - Deliver the shared A78/DMG player journey through the selected Linux backend.
- [ ] **Phase 10: DMG Saves and Ubuntu Acceptance** - Preserve battery saves, document the qualified scope, and bind local/hosted evidence separately.

<details>
<summary>✅ v1.2 Unified macOS Reference Player: GabbaBoy DMG — completed 2026-11-20</summary>

- [x] Phase 4: GabbaBoy DMG Consumer Qualification (1/1 plan)
- [x] Phase 5: A78 and DMG in One macOS Player (8/8 plans)
- [x] Phase 6: Local DMG Battery Saves (3/3 plans)

</details>

## Phase Details

### Phase 7: Exact A78 and DMG Consumer Qualification
**Goal**: A host author can install and use the exact public LibFuturo package for both selected profiles without relying on the source or build tree.
**Depends on**: Nothing (first v1.3 phase)
**Requirements**: QUAL-02, VERIFY-06
**Success Criteria** (what must be TRUE):
  1. A fresh build identifies the selected Muhtari v0.10.0/API 7 A78 profile and GabbaBoy v0.3.0 DMG profile at their recorded commits.
  2. A relocated installed consumer runs generated A78 and DMG fixtures and matches independent input, guest-progress, video, and audio oracles plus the profile-appropriate persistence result: no unsupported A78 save claim and exact supported DMG battery-cartridge capability only.
  3. Deliberate profile/configuration, malformed-content, contradictory-result, and original-prefix controls are rejected with the expected reason and without using filenames as profile identity.
  4. The report binds source, package, fixture, consumer binaries, toolchain, and outcomes for both profiles.
**Plans**: 2/2 plans complete
Plans:
- [x] 07-01-PLAN.md — Preflight Ubuntu 24.04 x86_64 isolation and qualify one shared-fixture A78 source/relocated route with refusal controls.
- [x] 07-02-PLAN.md — Qualify DMG, update the 11-row API coverage matrix, and bind both profiles into local evidence.

### Phase 8: Ubuntu Window, Picker, and Audio Feasibility
**Goal**: A maintainer can choose a native Linux backend from observed Ubuntu desktop behavior before that backend is committed to the player.
**Depends on**: Phase 7
**Requirements**: HOST-13, QUAL-05
**Success Criteria** (what must be TRUE):
  1. A real Ubuntu 24.04 x86_64 desktop session presents and resizes a software-rendered window and enters/leaves standard fullscreen without losing its live test session.
  2. The desktop's real picker can open, cancel, retry, and quit while the event loop remains responsive and callback-owned path data stays valid.
  3. The selected A78 and DMG sample format, rate, and channel layout pass through the candidate audio stream; device-unavailable/loss cases report degraded behavior without claiming physical audibility.
  4. A bounded decision record selects SDL 3.4.20 only if all required native paths pass; otherwise it records the failing contract and a narrowly scoped alternative or blocker without adding an unqualified dependency.
**Plans**: The active phase plan index has four canonical plans: 08-01, 08-04, 08-05, and 08-06. Plans 08-02 and 08-03 are retired attempt history; their summaries and evidence remain preserved, but they are not live plan entries. Plans 08-01 and 08-04 are complete. Plan 08-05 halted before cloud access because no tracked, reviewed read-only invocation route could be proven; its sanitized diagnosis records the blocker. Plan 08-06 remains unstarted and blocked by 08-05. The remaining plans use existing read permissions only; a missing required signal stops the sequence before any send. See the [plan retirement record](phases/08-ubuntu-window-picker-audio-feasibility/08-RETIREMENT.md) and [08-05 summary](phases/08-ubuntu-window-picker-audio-feasibility/08-05-SUMMARY.md).
Plans:
**Wave 1**
- [x] 08-01-PLAN.md — Historical, recorded the time-bound desktop readiness snapshot.
- [x] 08-02-PLAN.md — Retired after its consumed attempt; the blocked `Failed`/22 result at `desktop_session_missing` remains historical, before packages or native probes.
- [x] 08-04-PLAN.md — Validate a separate delivery diagnostic locally, including refusal and redaction checks.

**Wave 2** *(depends on 08-04)*
- [x] 08-03-PLAN.md — Retired after its consumed attempt; the terminal `Failed`/`-1` result without a guest result remains historical.
- [ ] 08-05-PLAN.md — **Halted:** no tracked, reviewed read-only invocation route was available; no AWS call or guest send occurred. Resume only when such a route using already-approved permissions is established.

**Wave 3** *(depends on 08-05 and retains a separate approval gate)*
- [ ] 08-06-PLAN.md — Review a distinct single fixed attempt if eligible. Run it only after explicit approval and fresh read-only rechecks. Select SDL only from complete native evidence.

**Environment snapshot (2026-12-02; not sufficient for current execution)**: The isolated Ubuntu 24.04 x86_64 VM previously reported compositor/display, session D-Bus, portal backend, audio server, one sink, and a working route. The sole later feasibility invocation found no active graphical user session. These readiness observations are time-bound; the native desktop criteria remain untested. Docker, Xvfb, headless, browser, and emulated results still do not satisfy them.

### Phase 9: Profile-Aware Linux Reference Player
**Goal**: A user can play supported A78 and DMG content in one Ubuntu reference app with profile-correct controls, picture, and ordered lifecycle.
**Depends on**: Phase 8
**Requirements**: HOST-11, HOST-12, HOST-14
**Success Criteria** (what must be TRUE):
  1. The user can open valid local A78 or DMG content and the app routes from validated profile/configuration metadata; initial cancel, canceled replacement, and invalid/unsupported replacement leave a usable idle or current session.
  2. A78 and DMG output uses each profile's expected image geometry, palette, and aspect-preserving nearest scaling; the fixed keyboard maps work and held inputs clear on focus loss.
  3. Pause/resume, mute, reset, and standard fullscreen work without corrupting guest progress.
  4. Replacement, close, and quit stop callbacks before retiring the serialized core session, and error paths leave retry available.
**Plans**: TBD
**UI hint**: yes

### Phase 10: DMG Saves and Ubuntu Acceptance
**Goal**: The user can preserve DMG battery-backed progress on this target, and maintainers can state exactly what the Linux qualification proves.
**Depends on**: Phase 9
**Requirements**: SAVE-08, QUAL-03, DOC-04, QUAL-04
**Success Criteria** (what must be TRUE):
  1. DMG battery data restores before guest advance and exports after guest work stops under the XDG data path; fresh-process continuation succeeds for the matching profile/cartridge identity.
  2. Mismatched identity and controlled write failure preserve the last valid save and return bounded recovery feedback.
  3. A full Ubuntu 24.04 desktop run records exact source, core pins, package, fixtures, tool versions, application binary, picker/window journey, and results, separate from headless and hosted evidence.
  4. The player guide explains the two profiles, fixed controls, save behavior, recovery, target boundary, and evidence limits without suggesting broader compatibility.
  5. Hosted qualification remains explicitly pending unless the tested LibFuturo commit is on an authorized ref containing the selected workflow and exact artifacts/results are bound.
**Plans**: TBD

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 7. Exact A78 and DMG Consumer Qualification | 2/2 | Complete    | 2026-11-21 |
| 8. Ubuntu Window, Picker, and Audio Feasibility | 2/4 | In Progress. Local validation and read-only delivery diagnosis are next. Native qualification remains blocked pending required signals and explicit approval of a separate one-shot operation. | - |
| 9. Profile-Aware Linux Reference Player | 0/TBD | Not started | - |
| 10. DMG Saves and Ubuntu Acceptance | 0/TBD | Not started | - |

## Previous Milestone Outcome

One profile-aware macOS reference app opens the qualified A78 and GabbaBoy DMG routes through the public SDK. The DMG path has the documented fixed controls, standard full-screen, local battery saves, and bounded user guidance. The audit passed all requirements, all phase verifications, the cross-phase integration check, and three end-to-end flow groups. Evidence is limited to generated fixtures on local macOS arm64; no public software release, tag, hosted CI run, named-title compatibility, hardware, or other-platform claim is included.

- [Archived requirements](milestones/v1.2-REQUIREMENTS.md)
- [Phase evidence](milestones/v1.2-phases/)
- [Rolling product roadmap and Linux successor proposal](../../PRODUCT-ROADMAP.md)

## Separate earlier release gate

Do not treat local development installation as a release. Phase 2 still requires exact source/ref/workflow binding and Apple notarization access. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phase records](milestones/v1.0-phases/) remain preserved.
