# Phase 17: Support Report Generation and Copy - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-10
**Phase:** 17-Support Report Generation and Copy
**Areas discussed:** Report shape, Backward compatibility, Copy feedback, Report depth

---

## Report shape

| Option | Description | Selected |
|--------|-------------|----------|
| Dedicated pair | Add a versioned `report.json` plus a human `report.txt` beside the existing files. One contract for failure and capture bundles. | ✓ |
| Extend existing files | Extend `summary.txt` and `events.json`. Fewer artifacts, but entangled with capture internals. | |

**User's choice:** Dedicated pair (Recommended)
**Notes:** None.

## Backward compatibility

| Option | Description | Selected |
|--------|-------------|----------|
| Required new, accept old | Every newly written bundle must carry the pair; the verifier still accepts older v1.5 bundles without it. | ✓ |
| Optional everywhere | The pair is optional in all bundles. Maximum compatibility, but a new bundle can omit it silently. | |

**User's choice:** Required new, accept old (Recommended)
**Notes:** None.

## Copy feedback

| Option | Description | Selected |
|--------|-------------|----------|
| Modal alert | An alert confirms the copy. Unmissable, but interrupts playback. | |
| Non-modal status | A footer status or VoiceOver announcement confirms without interrupting. | ✓ |

**User's choice:** Non-modal status
**Notes:** Keeps the copy action non-disruptive during play.

## Report depth

| Option | Description | Selected |
|--------|-------------|----------|
| Concise one page | Identity, stage/error chain, timing summary, last 20 events. Fast to read and paste. | ✓ |
| Detailed event table | Full bounded event table. More forensic detail, much longer. | |

**User's choice:** Concise one page
**Notes:** Matches the seed's "concise human-readable report" intent.

---

## Claude's Discretion

- Menu label and non-modal confirmation wording.
- p95 method and metric field names, provided units and boundary are stated.

## Deferred Ideas

- Save panel, retention, delete-all (Phase 18); boundary/docs (Phase 19).
- Crash handler, upload, telemetry, screen capture — out of scope.
- Performance diagnosis/fix — separate outcome.
