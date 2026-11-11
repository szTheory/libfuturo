# Phase 5: Browser Save Qualification and Guidance - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-10  
**Phase:** 5-browser-save-qualification-and-guidance  
**Areas discussed:** browser scenario and reload proof, native failure/conflict/deletion evidence, documentation, CI aggregation and timing

The maintainer's standing instruction authorizes bounded specialist fan-out and proceeding with a coherent evidence-based recommendation without an acknowledgment loop. No new product decision or scope expansion was required.

## Browser scenario and reload proof

| Option | Description | Selected |
|--------|-------------|----------|
| Dedicated `host-saves` scenario | Isolates save/reload state from lifecycle checks while reusing the existing build, installed consumer, pinned browser, Linux job, and serial aggregator. | ✓ |
| Fold into `host-lifecycle` | Avoids another inventory entry, but couples storage failures with unrelated lifecycle failures and obscures evidence. | |

**Maintainer's standing choice:** Follow the recommended dedicated scenario within the accepted route and CI boundary.
**Notes:** Keep the same origin through reload; reselect the generated fixture and use a media oracle to prove restore before positive guest progress. Use readiness predicates rather than fixed delays.

## Native transaction, stale-writer, refusal, and deletion proof

| Option | Description | Selected |
|--------|-------------|----------|
| Real IndexedDB for browser-specific claims; fast doubles for broad injected errors | Abort a real transaction after request success, use two same-origin pages for stale revisions, verify refusal and selected-row deletion, and keep quota injection in Node contracts. | ✓ |
| Keep every failure case in the IndexedDB fake | Cheap and deterministic, but does not qualify Chrome commit, rollback, origin sharing, or reload behavior. | |
| Add a production test-only storage API | Direct control, but expands shipped surface when a browser-child harness hook can exercise the real API. | |

**Maintainer's standing choice:** Follow the recommendation, including deletion preservation of a second identity's row. Phase 4 context had already assigned this browser acceptance to Phase 5; the roadmap wording is being made explicit.
**Notes:** Do not fill CI storage to provoke quota. Do not add test hooks to the public C API or installed production interface.

## Consumer guidance

| Option | Description | Selected |
|--------|-------------|----------|
| Update `docs/browser-host.md` in place | Removes the stale session-only statement and keeps one existing consumer guide. | ✓ |
| Add a separate battery-save guide | Risks duplicating the route and leaving the old claim in place. | |

**Maintainer's standing choice:** Follow the recommendation.
**Notes:** State the exact route and best-effort limits. Do not imply broader compatibility, backup, crash recovery, or release status.

## CI evidence

| Option | Description | Selected |
|--------|-------------|----------|
| Extend the current strict scenario inventory in the existing Linux job and measure added cost | Preserves one job/build path and retains exact result, attempt, identity, failure, and timing checks. | ✓ |
| Add a separate browser job, matrix row, dependency, retry, or sharding | Adds cost and maintenance without evidence of a critical-path need. | |

**Maintainer's standing choice:** Keep the existing route and job; assess optimizations only from measured timings.
**Notes:** Prior hosted route evidence is 132.68 seconds total, 20.49 seconds browser setup, and 46.86 seconds serial scenarios. The new scenario's duration is unmeasured; measure it before proposing optimization.

## the agent's Discretion

- Keep scenario reporting minimized to booleans, statuses, counts, and approved fixed fixture provenance.
- Isolate the one-shot IDB abort wrapper to the test browser child and restore patched methods after use.
- Use the existing generated-fixture continuation oracle where it provides an independent result.

## Deferred Ideas

- Cross-core/profile save library, export/import, backup, sync, persistence permissions, encryption, browser matrix, crash/power-loss support, snapshots, release, and branch-protection policy changes remain outside Phase 5.
