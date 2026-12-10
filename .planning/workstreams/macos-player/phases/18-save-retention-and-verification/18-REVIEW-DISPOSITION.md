---
phase: 18
review: 18-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "Truncated-tail timing check is still bypassable; the comment overstates what it enforces (residual of prior WR-04)"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "Docs still state pruning runs before bundle creation (regression from the WR-05 fix)"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "A partial delete leaves evidence that no later operation can clean, and the retry guidance cannot succeed (gap exposed by the WR-07 fix)"
  - id: IN-01
    severity: info
    disposition: open
    title: "Host incomplete-evidence scan still stops at 100 entries after the store cap removal"
  - id: IN-02
    severity: info
    disposition: open
    title: "All-zero delete result still announces 'Deleted 0 diagnostics bundles'"
  - id: IN-03
    severity: info
    disposition: open
    title: "verify_save rejects common unrelated entries in a user folder"
  - id: IN-04
    severity: info
    disposition: open
    title: "Retention cap remains a duplicated magic literal"
  - id: IN-05
    severity: info
    disposition: open
    title: "Prune docs overstate ordering for protected finalized bundles"
  - id: IN-06
    severity: info
    disposition: open
    title: "Test-usage string omits new modes and flags"
  - id: IN-07
    severity: info
    disposition: open
    title: "CMake test comment misstates the prior journey count"
  - id: IN-08
    severity: info
    disposition: open
    title: "Bundle names use local wall-clock time, so lexical 'oldest first' is not strictly chronological"
  - id: IN-09
    severity: info
    disposition: open
    title: "Save-folder announcement strips C0/DEL but not Unicode separators or bidi controls"
  - id: IN-10
    severity: info
    disposition: open
    title: "Partial-failure test seam says names are 'consumed' but they are not"
open: 10
total: 13
recorded: 2026-12-10T20:10:00Z
---

# Phase 18: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | fix commit c5c579d — bounded truncated-report timing tamper; documented sound-bounds deviation |
| WR-02 | warning | fixed | fix commit 7436877 — prune-after-creation docs + pin |
| WR-03 | warning | fixed | fix commit d14d507 — delete-all/prune sweep partial-delete quarantine remnants |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
| IN-04 | info | open | - |
| IN-05 | info | open | - |
| IN-06 | info | open | - |
| IN-07 | info | open | - |
| IN-08 | info | open | - |
| IN-09 | info | open | - |
| IN-10 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
The first fix pass also resolved eight earlier warnings (WR-01..WR-08: delete-all cache re-derivation, armed-label sync, verify-save KeyError, verify-save timing bounds, prune-after-init, unbounded enumeration, quarantine rollback, atomicity docs) in commits 5e56819..8ec2cc4. The three Warnings in this ledger were the re-review's residuals and are now fixed. Ten Info findings are latent, non-blocking, and carried forward.
