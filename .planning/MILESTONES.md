# Project Milestones

## v1.2 Native Interactive Host (Shipped: 2026-11-03)

**Delivered:** A separate relocated macOS host accepts caller-supplied content through the selected Muhtari profile, presents the production view, handles keyboard input and guest pacing, and sends PCM through the native audio path.

**Phases completed:** 2 phases, 9 plans, 18 tasks

**Key accomplishments:**
- Caller content now opens through one bounded reader, and the installed native host recovers from load failures to a working retry.
- Both joystick ports now use silent native key handling, with focus-safe release and advance-start sampling verified against installed Muhtari output.
- The relocated native smoke now proves generated startup pixels and 320:242 raster geometry at the actual production LFHostView boundary.
- A bounded AVAudioPlayerNode path now carries the installed Muhtari session's PCM to macOS output, with live success gated on playback and stop evidence.
- Added deterministic pool and offline-render coverage, required identity-bound live output evidence, and verified reserved-call audio teardown before destruction.

**Verification:** Both phase verifiers passed. All seven requirements passed for the selected local macOS 26.6.2 arm64 profile; the canonical route passed 30/30 CTests and 35/35 required results. The milestone audit found no blocking requirement, integration or end-to-end gaps. It retains two non-blocking implementation warnings and advisory UI follow-ups; see the [audit](milestones/v1.2-MILESTONE-AUDIT.md).

**Stats:** 94 files changed (+17,989/−70 lines across source, tests, documentation, evidence and planning); 24 primary C/Objective-C source files changed (+8,508/−0 lines); 2 phases, 9 plans, 18 tasks; 2 calendar days (2026-11-02 → 2026-11-03).

**Git range:** `a2b70f1` → `0df5978`.

**Tag:** None. GSD tag creation is disabled; software release `0.1.0` remains unpublished.

**What's next:** No next milestone scope is selected. Run `$gsd-new-milestone` to choose an outcome, define fresh requirements and establish its roadmap.

---

## v1.1 Muhtari Second-Core Contract Proof (Shipped: 2026-11-02)

**Phases completed:** 2 phases, 7 plans, 17 tasks

**Key accomplishments:**
- The exact-pinned Muhtari core now runs through a moved public installation, with all ten joystick controls checked against independent INDEX8 and PCM expectations.
- Installed Muhtari refusal continuation, exact public frame preflights, a calibrated indexed-output negative control, and a private cumulative guest-limit test are required by the canonical check.
- A fresh default-off SDK consumer, a fixture-driven public Muhtari example, and executable INDEX8/cadence traceability complete the Phase 5 integration.
- Configuration-aware discovery now selects an owned 34,816-byte Muhtari battery span, and a relocated consumer restores 1/1 progress in a fresh process and continues to 2/2.
- The installed Muhtari consumer now rejects incompatible saves without live-media changes and recovers the prior 1/1 commit after a controlled pre-rename failure.
- The canonical check now requires distinct relocated Muhtari save evidence and a normal-first same-comparator proof that rejects an intentional battery-byte or progress mismatch.
- Existing synthetic, Nesturbator, and Muhtari callers now pass NULL through configuration-aware discovery while retaining their prior default selections.

**Verification:** Both phase verifiers and the milestone audit passed for the selected local macOS arm64 profile: 7/7 requirements, 5/5 integration seams, 3/3 end-to-end flows, 29/29 CTests, and 33/33 required result rows. The open-artifact audit found no open or previously acknowledged items.

**Tag:** None. GSD tag creation is disabled; software release 0.1.0 remains unpublished.

**What's next:** OpenGSD v1.2 Native Interactive Host is selected, with the approved high-level Phase 7–8 roadmap in [ROADMAP.md](ROADMAP.md). Phase 7 is a silent interactive dogfood host; Phase 8 adds native audio. Phase 7 has not started; use `$gsd-discuss-phase 7` to clarify its implementation and acceptance approach.

---

## v1.0 Initial experimental native headless integration (Completed: 2026-11-01)

**Delivered:** An experimental C SDK and host contract now run a synthetic session and a pinned real core through a relocated installed consumer, including defined failure behavior and game-save recovery across process restart.

**Phases completed:** 1–4 (4 phases, 20 plans, 39 tasks)

**Key accomplishments:**
- Established the experimental public C API, synthetic conformance core, normative contract and independent literal checks.
- Ran the exact pinned Nesturbator through the public consumer, with finite parser/load and allocation failure evidence and private test-only ASan/UBSan instrumentation.
- Added host-owned save identity and commit handling, two fresh-process restorers, and controlled pre-rename failure recovery using generated fixtures and a separate oracle.
- Built a separate consumer that completes the real session and save/restart journey from relocated installed artifacts.
- Passed the canonical local route, all four phase verifiers, and the milestone audit for the accepted macOS arm64 profile.

**Verification:** 25/25 requirements, 22/22 integration seams, 7/7 end-to-end flows, 20/20 CTests and 22/22 required result rows. The open-artifact audit had no open or previously acknowledged items.

**Stats:** The committed phase range changes 159 files (+33,041/−334 lines, including source, tests, documentation, evidence and planning). The range spans 2026-10-31 to 2026-11-01. Final verification used a dirty worktree; its source and contract refresh changes were later committed in `8842758`. The archive and closeout commits are outside this phase range.

**Git range:** `6ced3d9` → `c4d9084`.

**Tag:** None. GSD tag creation is disabled. Product tag `v0.1.0` remains reserved for the actual software release, which has not been published.

**What's next:** OpenGSD v1.1 — Muhtari Second-Core Contract Proof — is selected with an approved two-phase roadmap (Phases 5–6). Phase 5 discussion is next; phase execution has not started.

---
