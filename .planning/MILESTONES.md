# Project Milestones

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

**What's next:** OpenGSD v1.1 — Muhtari Second-Core Contract Proof — is selected. Requirements and phase mapping are being defined; phase execution starts only after the generated roadmap is approved.

---
