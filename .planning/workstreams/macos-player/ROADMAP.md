# Roadmap: libfuturo

## v1.1 — A78 Console Select Support

**Workstream:** `macos-player`

**Selected:** 2026-11-19

**Status:** Phase 3 is in progress; the direct-core Select gate passed.

A macOS arm64 player can use the Atari 7800 console Select switch through the existing Muhtari API 7 NTSC player. This milestone qualifies the selected profile with generated content and automated consumer evidence.

## Phases

- [ ] **Phase 3: A78 Console Select** - Expose the native Game menu action and prove the one-advance Select pulse and release at the guest boundary.

## Phase Details

### Phase 3: A78 Console Select
**Goal**: A macOS arm64 user can select the A78 console switch from the Game menu during active play, and an SDK consumer can drive the same switch through the normal `muhtari-ntsc-v1` profile.
**Depends on**: The existing local API 7 player and SDK consumer delivered before v1.1.
**Requirements**: INPUT-02, ADAPT-01, HOST-03, HOST-04, VERIFY-02, VERIFY-03, REG-01, DOC-02
**Success Criteria** (what must be TRUE):

1. A consumer using the existing `lf_input` layout can discover and submit logical Select bit `0x00020000` only on the normal `muhtari-ntsc-v1` profile and configuration. Source and relocated installed consumers both observe the generated guest's active-low Select signal as released, asserted for the intended steady-state advance, then released on the next successful advance.
2. The actual native **Game > Select** menu item has an accessible label and no keyboard shortcut. A user can invoke it with a ready, advancing supported session. AppKit disables it while paused or without a supported ready session.
3. Invoking the menu action produces one successful guest advance with Select asserted and the next successful advance with Select released. Automated checks show that non-advancing work and recoverable failures preserve a pending pulse, repeated pending actions coalesce, and terminal failure or session replacement clears it.
4. The canonical focused checks continue to verify Button 1/2, directions and Reset, and confirm Select stays unavailable on API 8, PAL, diagnostic and Muhtari-disabled/default-off paths. Existing build configurations use their current production dependencies.
5. The player guide explains how to invoke Select, when it is available and which console profile it applies to. It describes the generated-fixture scope of the verification.

**Plans**: 1/4 plans complete

Plans:

- [x] 03-01-PLAN.md — Exact pinned-core generated-guest gate passed with the documented 800/801 sample range; see [gate receipt](phases/03-a78-console-select/03-SELECT-GATE.md).
- [ ] 03-02-PLAN.md — Scope the public Select bit and verify it through source and relocated SDK consumers.
- [ ] 03-03-PLAN.md — Verify API 8 NTSC and PAL refusals and align the SDK guide and example.
- [ ] 03-04-PLAN.md — Add the native Game menu action, verify the session pulse and update the player guide.

**UI hint**: yes

#### Planning and verification

1. Make fixture timing the first plan and a prerequisite for any public exposure. Use the exact released Muhtari v0.10.0/API 7 pin (`d5fd241e3f4d701d73867cc2e465c56a6fe6793d`) to probe a lawfully generated A78 fixture and an independent oracle for the guest-visible active-low SWCHB D1 signal. Warm past the partial frame after fast boot. Confirm high/low/high on successive successful steady-state advances and use wrong-assertion and missing-release controls to demonstrate that the oracle can fail. If the exact pin or guest oracle cannot establish that behavior, record the evidence and stop before adding public or menu support.
2. After the probe passes, scope both input advertisement and acceptance to the normal `muhtari-ntsc-v1` configuration. The API 7 input mask is shared with PAL. Map the accepted logical bit to `MUHTARI_SWITCH_SELECT` at the existing guest-input sampling boundary and prove the guest sequence through both the source and relocated installed public consumers.
3. Exercise the actual AppKit target/action and the serialized session path for the positive and negative cases. Reuse the existing native host and consumer routes. Run cheap contract and changed-source compile checks before dependency-heavy builds and the long canonical route. Reuse existing CI where a check adds recurring coverage at a distinct boundary. Keep the fixture-timing probe as focused evidence if its proof is already covered by the canonical checks.

## Requirement Coverage

| Requirement | Phase | Status |
|---|---|---|
| INPUT-02 | Phase 3 | Pending |
| ADAPT-01 | Phase 3 | Pending |
| HOST-03 | Phase 3 | Pending |
| HOST-04 | Phase 3 | Pending |
| VERIFY-02 | Phase 3 | Pending |
| VERIFY-03 | Phase 3 | Pending |
| REG-01 | Phase 3 | Pending |
| DOC-02 | Phase 3 | Pending |

All 8 v1 requirements are mapped exactly once.

## Progress

| Phase | Plans Complete | Status | Completed |
|---|---|---|---|
| 3. A78 Console Select | 1/4 | In progress | - |

## Boundaries

- Scope and evidence are recorded in the [milestone context](MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md) and [research summary](research/v1.1-a78-console-select/SUMMARY.md).
- The [v1.0 release phase](milestones/v1.0-ROADMAP.md#phase-2-verified-macos-release-and-dogfood-install) remains pending on exact LibFuturo source/ref/workflow binding and Apple notarization access. The Phase 3 result is local SDK and player qualification for the generated fixture and selected profile.
- Playstead, new dependencies, hardware runs, sibling-repository operations, named-title qualification and release activity stay outside the approved milestone. Follow the [maintainer workflow defaults](../../WORKFLOW.md) for background checks and agent-owned verification.
