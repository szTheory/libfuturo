# Project Retrospective

*A living document updated after each milestone. Lessons feed forward into future planning.*

## Milestone: v1.0 — Initial experimental native headless integration

**Completed:** 2026-11-01
**Phases:** 4 | **Plans:** 20 | **Tasks:** 39 | **Sessions:** not tracked consistently

### What Was Built
- Experimental C API, synthetic conformance core, normative contract and public consumer checks.
- Thin adapter for the exact pinned Nesturbulator build, with finite parser/load and allocation coverage.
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

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Sessions | Phases | Key Change |
|-----------|----------|--------|------------|
| v1.0 | Not tracked | 4 | Moved from greenfield scope to a verified native headless consumer path with a real core and installed package. |

### Cumulative Quality

| Milestone | Required CTests | Requirement outcomes | Dependency additions |
|-----------|-----------------|-----------------------|----------------------|
| v1.0 | 20 passed | 25/25 complete for the accepted profile | Exact pinned Nesturbulator source dependency; no dependency-count comparison captured. |

### Top Lessons (Verified Across Milestones)

No cross-milestone lessons are established yet; revisit after a later milestone.
