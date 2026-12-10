# Phase 16: Failure-Path Evidence Capture - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-09
**Phase:** 16-Failure-Path Evidence Capture
**Areas discussed:** Failure record contract, Failure-capture trigger, Abnormal-exit recovery, Error detail and redaction

---

## Failure record contract

| Option | Description | Selected |
|--------|-------------|----------|
| Extend the writer | Add a failure-kind initializer and manifest kind to LFHostDiagnostics, with a dedicated failure.json plus summary.txt. One owner of bytes, permissions, bounds, and the verifier. | ✓ |
| Separate writer | Add a separate LFHostFailureRecord writer. Cleaner separation, but doubles the privacy/bounds/permissions surface and needs a second verifier. | |
| Events-only record | Reuse events.json with a single failure event and no dedicated failure.json. Smallest code change, but the failure contract is implicit. | |

**User's choice:** Extend the writer (Recommended)
**Notes:** None.

## Identity fields

| Option | Description | Selected |
|--------|-------------|----------|
| Optional digest | Always record player/build identity, attempted profile, stage, and error codes; digest and byte length only when the read reached that point. Never path or filename. | ✓ |
| Require digest | Require a digest before writing any record. Stronger correlation, but a read-stage failure produces no evidence. | |
| Stage and error only | Record only stage and error, no content identity. Simplest, but no correlation with the user's file. | |

**User's choice:** Optional digest (Recommended)
**Notes:** None.

## Failure-capture trigger

| Option | Description | Selected |
|--------|-------------|----------|
| Write on failure | The record is written the moment an open fails, before the alert appears; the alert offers reveal/copy. Evidence guaranteed. | ✓ (delegated) |
| Ask, then write | The alert asks first and the record is written only on yes. Explicit consent, one extra click, evidence lost if dismissed. | |
| Write on action | Nothing written until the user picks an action in the alert. Keeps the off-by-default posture exactly, but a dismissed alert leaves no evidence. | |

**User's choice:** "follow ur recs" — delegated to Claude.
**Notes:** Chosen: write on failure. Rationale: the record is small and path-free, a failed open is already user-initiated, and a dismissed alert must not discard the only evidence.

## Abnormal-exit recovery surface

| Option | Description | Selected |
|--------|-------------|----------|
| Alert + menu item | A first-launch alert per incomplete bundle plus a menu item that stays enabled while incomplete evidence exists. | ✓ (delegated) |
| Launch alert only | Only a one-time launch alert. Discoverable, but dismissed evidence is only findable in Finder. | |
| Menu item only | Only a menu item enabled when incomplete evidence exists. No modal interruption. | |

**User's choice:** "follow ur recs" — delegated to Claude.
**Notes:** Chosen: alert + menu item. Rationale: the alert is rare (only after an abnormal exit) and the menu item gives a persistent path without re-prompting.

## Error detail and redaction

| Option | Description | Selected |
|--------|-------------|----------|
| Codes + checked message | Structured codes and host-authored stage text always; a bounded core message only after a path-token check. | ✓ |
| Codes only | Structured codes and host-authored text only; no core message. | |

**User's choice:** Accepted the recommendation.
**Notes:** Redaction must fail closed.

---

## Claude's Discretion

- Failure-capture trigger (write on failure) and abnormal-exit surface (alert + menu item), delegated by the owner.
- Exact failure-alert wording and menu label — delegated to the Phase 16 UI-SPEC.
- Failure-record event/byte cap — reuse v1.5 constants or a smaller documented bound.
- Path-token pattern set — planner's choice, must fail closed.

## Deferred Ideas

- Report pair and timing summary (Phase 17); clipboard/save/retention (Phase 18); boundary/docs (Phase 19).
- Crash handler, dump, upload, telemetry, screen capture — out of scope.
- Performance diagnosis and pacing fix — separate outcome.
