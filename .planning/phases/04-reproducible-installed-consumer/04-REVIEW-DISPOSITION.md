---
phase: 04
review: 04-REVIEW.md
titles: json
findings:
  - id: CR-01
    severity: critical
    disposition: fixed
    title: "Package config can select a different Nesturbator core"
  - id: CR-02
    severity: critical
    disposition: fixed
    title: "Installed static archive has undeclared sanitizer runtime requirements"
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "CTest cancellation can leave the child process unreaped"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "Relocated consumer does not select the claimed C17 mode"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "Consumer source is linked with sanitizer runtimes but not instrumented"
  - id: CR-03
    severity: critical
    disposition: fixed
    title: "CMake package redirects can override the installed Nesturbator package"
  - id: CR-04
    severity: critical
    disposition: fixed
    title: "PID-snapshot cleanup can miss descendants or signal a reused PID"
  - id: WR-04
    severity: warning
    disposition: fixed
    title: "Nesturbator evidence limits omit the installed-consumer route"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "Interrupting a bounded command leaves its process group running"
  - id: WR-06
    severity: warning
    disposition: fixed
    title: "Signal before CTest PID registration does not promptly cancel CTest"
open: 0
total: 10
recorded: "2026-11-01"
---

# Phase 04: Code Review Disposition

The final review in [04-REVIEW.md](04-REVIEW.md) found no remaining issues. This ledger carries the findings from earlier review iterations and records the fixes applied before the final review.

| Finding | Severity | Disposition | Resolution evidence |
|---------|----------|-------------|--------------------|
| CR-01 | critical | fixed | Installed config directly includes the colocated Nesturbator config; ambient package controls pass. |
| CR-02 | critical | fixed | Installed archive is uninstrumented; plain consumer links without sanitizer runtimes. |
| WR-01 | warning | fixed | Process-group cancellation escalates and reaps; process cleanup regression passes. |
| WR-02 | warning | fixed | Relocated consumer records C17, required ON, and extensions OFF. |
| WR-03 | warning | fixed | Relocated consumer source and link use address/undefined sanitizers. |
| CR-03 | critical | fixed | Direct colocated-config inclusion bypasses package redirects; redirect negative control passes. |
| CR-04 | critical | fixed | Dedicated process groups replace PID snapshots; late TERM-resistant descendant probe passes. |
| WR-04 | warning | fixed | Nesturbator profile now describes the installed and relocated consumer evidence and retains other limits. |
| WR-05 | warning | fixed | Bounded commands install signal handlers that stop and reap their process groups. |
| WR-06 | warning | fixed | CTest checks recorded signals immediately after process-group PID registration. |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
