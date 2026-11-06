# Phase 12: Battery-Backed Snapshot and Save Recovery - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-05
**Phase:** 12-Battery-Backed Snapshot and Save Recovery
**Areas discussed:** Media-generation postcondition

---

## Media-generation postcondition

| Option | Description | Selected |
|--------|-------------|----------|
| Exact `+1` in the shared API contract | Make the counter arithmetic a cross-profile API promise | |
| Exact `+1` for the qualified Nesturbator profile/build | Match the pinned core behavior without generalizing it to other profiles or builds | ✓ |
| Require only an observable change | Avoid documenting the exact delta even for this pin | |

**User's choice:** “follow ur recs”; after the bounded lens review, follow the synthesized recommendations.
**Notes:** The pinned source excludes `save_generation` from snapshot bytes and increments the live counter exactly once when a successful restore changes the battery span. The chosen contract is profile-specific; the shared API remains general.

### Cross-lens findings applied
- **Host save recovery:** Reuse the single selected save path and existing acknowledgment/staging/rename model. Prove old acknowledgment and bytes survive the pre-rename failure, then reopen the successfully selected restored bytes. No revision-ID or history format is needed for this scope.
- **Restore refusal:** Compare literal continuation, the full battery span and generation, and the exact host acknowledgment after malformed/truncated/incompatible refusal. A valid same-size alternate-content snapshot is a useful identity-mismatch negative control.

## the agent's Discretion

- Select exact generated fixture byte values, private test controls, and result-row names while preserving literal outcomes and identity binding.
- Keep shared generation semantics general and express exact pinned behavior only in the Nesturbator profile.
- No new dependency is indicated; prefer existing helpers and the smallest clear project-owned code.

## Deferred Ideas

None — discussion stayed within the approved Phase 12 scope.
