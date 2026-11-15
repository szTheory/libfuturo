# Phase 5: CGB Profile Current-Baseline Requalification - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in `05-CONTEXT.md`.

**Date:** 2026-11-14  
**Phase:** 5-CGB Profile Current-Baseline Requalification  
**Areas discussed:** None — the phase scope and product choices were already locked by v1.4 requirements and prior accepted CGB decisions.

---

No unresolved user-facing gray area was found. Implementation details remain with the agent under the current phase requirements and project workflow.

## the agent's Discretion

- Preserve existing consumer and save-route patterns while integrating the CGB checks.
- Use short exact-source preflights before the canonical local route.

## Deferred Ideas

- CGB battery saves, RTC, snapshots, game-level/hardware/perceptual qualification, browser and other-platform support, hosted qualification, and release/tag/publication.

## 2026-11-15 follow-up decision

The user approved: “Plan a separate run.” Record this as **D-08** in `05-CONTEXT.md`: Plan 05-03's single canonical invocation remains failed and spent; Plan 05-04 may make exactly one new canonical invocation only after its host-permitted relocated MBC5 preflight proves sandbox launch and checkout/build read denial. A failed preflight stops before the long route; a failed canonical invocation is recorded without retry. Keep D-07 and all of Plan 05-03's failure evidence unchanged.

## 2026-11-15 final requalification decision

The user approved: “Fix and requalify once.” Plan 05-04 remains a recorded failure; no prior result is overwritten. The observed cause is a dirty `scripts/check.sh` line that prints the MBC5 oracle marker without a terminating newline, concatenating the next `target=...` field. Restore that line and add a cheap static producer-contract assertion to `tests/gabbaboy_result_controls.cmake`. Run the result controls, shell syntax check, and diff whitespace check before the host-permitted MBC5 isolation preflight. If those pass and the child proves checkout/build reads are denied, run `./scripts/check.sh` once. Stop on any preflight failure; no canonical retry. Preserve unrelated edits and do not change checkout/build permissions or CI.
