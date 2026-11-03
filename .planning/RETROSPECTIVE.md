# Project Retrospective

*A living document updated after each milestone. Lessons feed forward into future planning.*

## Milestone: v1.0 — Initial experimental native headless integration

**Completed:** 2026-11-01
**Phases:** 4 | **Plans:** 20 | **Tasks:** 39 | **Sessions:** not tracked consistently

### What Was Built
- Experimental C API, synthetic conformance core, normative contract and public consumer checks.
- Thin adapter for the exact pinned Nesturbator build, with finite parser/load and allocation coverage.
- Host-managed save envelopes and recovery through two fresh processes, including a controlled pre-rename write failure.
- Relocatable installed packages and a separate consumer that completes the real-core A/V and save/restart journey.
- A canonical required-verification route with fail-closed result aggregation and exact artifact identity.

### What Worked
- Pinned public source, generated fixtures and separate literal oracles made the core and consumer path reproducible.
- Verification ran at the public and installed-consumer boundaries, with deliberate negative controls for important failure cases.
- Scope and qualification limits remained explicit: the local macOS profile passed, while other profiles and broader claims stayed unqualified.

### What Was Inefficient
- Verifier snapshots needed refresh after shared source and documentation changes. For the next milestone, finish shared changes before refreshing phase fingerprints to avoid repeat runs that only become stale again.
- The initial audit's 24/25 result required a focused scope discussion, bounded evidence work and a new audit; the closeout report now preserves both that historical result and the passing final audit.

### Patterns Established
- Keep each selected core at an exact public revision and keep fixture construction separate from expected results.
- Keep test-only sanitizers and instrumentation out of installed artifacts.
- Let the host own save identity, serialization, commit acknowledgment and failure recovery.
- Test installed packages after relocation and fail closed when required evidence is missing, skipped or cancelled.

### Key Lessons
1. State the selected profile and finite evidence boundary alongside every result; a passing core path does not establish broad compatibility or exhaustive input safety.
2. Separate game-written media, host durable commits and machine snapshots in the contract and tests.
3. Finish cross-phase documentation and code changes before refreshing phase verifiers and the milestone audit.

### Cost Observations
- Model mix: not captured consistently in milestone artifacts.
- Sessions: not counted.
- Plan execution time: 302 minutes total in STATE.md; this excludes research and closeout overhead.
- Notable: 20 plans completed over roughly 26 hours of calendar time from the first to last committed phase task; the repository's closeout worktree included further uncommitted changes.

## Milestone: v1.1 — Muhtari Second-Core Contract Proof

**Completed:** 2026-11-02
**Phases:** 2 | **Plans:** 7 | **Tasks:** 17 | **Sessions:** not tracked consistently

### What Was Built
- A truthful, exact-pinned Muhtari session through relocated installed artifacts, with independent joystick, indexed-video, audio, and cadence expectations.
- Host-owned Muhtari battery discovery, identity and extent rejection, fresh-process restore, and controlled pre-rename failure recovery.
- A default-off public package integration and example, with canonical verification requiring the session, save/restart proof, calibrated negative controls, and contract documentation validation.

### What Worked
- The installed consumer stayed the evidence boundary for both session and persistence behavior; separate literal expectations and deliberate mismatches tested the same oracles used by normal runs.
- Explicit local-profile limits and existing upstream safety stops remained intact while the second core was added.
- The final canonical route and fresh phase verifications provided consistent evidence for the milestone audit.

### What Was Inefficient
- Code review found that the Muhtari documentation validator existed but was not part of the canonical check. Wiring it into the required route and rerunning the complete route added a correction cycle; keep required validators connected to the canonical command and assert their result in traceability evidence.
- A phase verification fingerprint became stale after the review fix and required a refresh. As in v1.0, finish shared source and documentation changes before refreshing verifiers.

### Patterns Established
- Add second-core profile queries without changing existing defaults by passing NULL at configuration-aware discovery call sites.
- Bind save results to the diagnostic source pin, relocated artifacts, fresh-process status, and independent byte/progress expectations.
- Treat contract-documentation validation as a required canonical result alongside compiled tests and consumer evidence.

### Key Lessons
1. Verify the whole canonical route after wiring a previously separate validator; a present script does not establish it runs in the shipped check.
2. Keep phase-verification fingerprints as the final evidence refresh after shared code, docs, and review fixes settle.
3. Preserve the selected profile and failure boundary in audit conclusions; ordinary fresh-process recovery does not establish power-loss or cross-platform guarantees.

### Cost Observations
- Model mix and session count: not captured consistently.
- Plan execution time: 151 minutes in STATE.md (104 minutes for Phase 5 and 47 for Phase 6); research, review, verification refresh, and closeout overhead are excluded.
- No reliable billing or model-cost totals were captured.

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Sessions | Phases | Key Change |
|-----------|----------|--------|------------|
| v1.0 | Not tracked | 4 | Moved from greenfield scope to a verified native headless consumer path with a real core and installed package. |
| v1.1 | Not tracked | 2 | Proved a second pinned core through an installed consumer and added its host-owned battery recovery to the canonical route. |

### Cumulative Quality

| Milestone | Required CTests | Requirement outcomes | Dependency additions |
|-----------|-----------------|-----------------------|----------------------|
| v1.0 | 20 passed | 25/25 complete for the accepted profile | Exact pinned Nesturbator source dependency; no dependency-count comparison captured. |
| v1.1 | 29 passed | 7/7 complete for the accepted local profile | Optional, default-off pinned Muhtari source dependency; no dependency-count comparison captured. |

### Top Lessons (Verified Across Milestones)

- Keep selected profiles, independent oracles, installed-consumer boundaries, and evidence limits explicit across real-core integrations.
- Finish shared source and documentation changes before refreshing phase verification fingerprints and the milestone audit.
- Ensure every required validator is wired into the canonical route and appears in its structured result evidence.
