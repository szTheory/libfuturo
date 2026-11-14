# Phase 3: DMG Battery Save Consumer Proof - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-13
**Phase:** 3-DMG Battery Save Consumer Proof
**Areas discussed:** Fixture progress oracle, host save identity, failed replacement

---

## Fixture progress oracle

| Option | Description | Selected |
|--------|-------------|----------|
| Frame/VBlank counter | Deterministic progress tied to the selected frame-level public consumer path. | ✓ |
| Input-edge counter | Requires additional generated-ROM button polling behavior. | |

**Selection:** GSD `--auto` chose the recommended frame/VBlank fixture route under the maintainer's explicit authorization of this phase. The writer and fresh restorer will prove literal `0 → 1 → 2` progress while checking the complete 8,192-byte media span independently.

---

## Host save identity

| Option | Description | Selected |
|--------|-------------|----------|
| LibFuturo-defined save file | Adds a product save format and compatibility policy. | |
| Consumer-owned test envelope | Proves host persistence without defining a LibFuturo file format. | ✓ |

**Selection:** GSD `--auto` chose a test-only host envelope bound to exact content/profile/configuration/media identity/extent and payload integrity. The host validates it before `lf_import_media`.

---

## Failed replacement

| Option | Description | Selected |
|--------|-------------|----------|
| Failure before final rename | Matches `LC-HOST-01` and keeps the prior selected save intact. | ✓ |
| Failure after rename | Needs uncertain post-rename reconciliation beyond this phase. | |

**Selection:** GSD `--auto` chose a partial staging write failure before atomic replacement; a fresh process must recover the previous exact payload and acknowledgment.

---

## the agent's Discretion

- Increment the adapter behavior revision if needed while keeping API revision, public structs/enums, profile ID, and configuration ID stable.
- Choose the smallest clear test-only envelope encoding and reuse local digest/replacement patterns without a new dependency.
- Use separate source/installed process modes and current relocation/isolation harness patterns.

## Deferred Ideas

- CGB battery media, RTC wall-clock catch-up, other mapper families, snapshots, broad game support, and stronger crash/power-loss guarantees.
