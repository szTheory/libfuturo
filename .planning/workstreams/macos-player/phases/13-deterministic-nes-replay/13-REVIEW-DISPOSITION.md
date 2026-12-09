---
phase: 13
review: 13-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "write_replay_report leaks its staging temp file and fd on failure"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "1–16 checkpoint scenarios pass schema validation but crash the report path"
  - id: IN-01
    severity: info
    disposition: open
    title: "Docs say logs are capped at 128 KiB, but oversized logs drop the whole bundle"
  - id: IN-02
    severity: info
    disposition: open
    title: "verify/compare report schema=1 for a schema-2 report"
  - id: IN-03
    severity: info
    disposition: open
    title: "Consumer-skip runs emit a spurious capture invalid diagnostic"
open: 3
total: 5
recorded: 2026-12-09T18:45:00Z
---

# Phase 13: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | 4051d87: close staging fd and unlink temp on publication failure |
| WR-02 | warning | fixed | 4051d87: refuse non-3 checkpoint counts before launch |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
