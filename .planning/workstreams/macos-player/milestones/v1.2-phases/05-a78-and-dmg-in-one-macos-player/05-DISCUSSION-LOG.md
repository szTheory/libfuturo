# Phase 5: A78 and DMG in One macOS Player - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-20
**Phase:** 5-A78 and DMG in One macOS Player
**Areas discussed:** Fixed DMG keyboard map

---

## Fixed DMG keyboard map

| Option | Description | Selected |
|--------|-------------|----------|
| Arrows, Z=A, X=B, Return=Start, Shift=Select | Reuses the current A78 Z/X button roles and adds native-keyboard Start/Select keys. | ✓ |
| Arrows, X=A, Z=B, Return=Start, Shift=Select | Reverses the two face-button keys. | |
| Different map | The maintainer supplies another fixed assignment. | |

**User's choice:** Arrows, Z=A, X=B, Return=Start, Shift=Select.
**Notes:** The recommended mapping was accepted.

---

## the agent's Discretion

- Keep the in-app control help and error presentation within the current native AppKit style.
- Select adapter boundaries and generated tests that prove the accepted profile behavior.

## Deferred Ideas

- Local DMG battery saves are Phase 6 work. Machine snapshots, CGB support, configurable controls, and physical controllers remain out of scope.
