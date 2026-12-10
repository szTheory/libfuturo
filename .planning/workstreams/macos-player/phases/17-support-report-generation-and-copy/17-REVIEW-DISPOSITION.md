---
phase: 17
review: 17-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "Privacy scan false-rejects real `monotonic_ns` values (100 s–1000 s uptime)"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "Path-free validation accepts newlines/control chars; the verifier then rejects the writer's own bundle"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "Control-character fix misses Unicode line separators that still break the one-line message contract"
  - id: IN-01
    severity: info
    disposition: open
    title: "Exported `LFHostDiagnosticsReportMaxEvents` duplicates the static cap and has no consumer"
  - id: IN-02
    severity: info
    disposition: open
    title: "Constant cross-check omits the report-only bounds and schema version"
  - id: IN-03
    severity: info
    disposition: open
    title: "Header method docs omit the newly published report pair"
  - id: IN-04
    severity: info
    disposition: open
    title: "Copy clears the clipboard before the write can fail"
  - id: IN-05
    severity: info
    disposition: open
    title: "Test pasteboard falls back to the general pasteboard and is never released"
  - id: IN-06
    severity: info
    disposition: open
    title: "The copy-report shell check cannot detect copy-time mutation"
  - id: IN-07
    severity: info
    disposition: open
    title: "Usage text omits the new test diagnostics mode"
  - id: IN-08
    severity: info
    disposition: open
    title: "`_TRUSTED_REPORT_LINES`/`_TRUSTED_SUMMARY_LINES` skip logic does not survive wrapping"
  - id: IN-09
    severity: info
    disposition: open
    title: "Writer and verifier still disagree on admitted message/identity content beyond control characters"
  - id: IN-10
    severity: info
    disposition: open
    title: "No regression test for twelve-digit `monotonic_ns` in the interrupted `events.jsonl` sidecar"
open: 10
total: 13
recorded: 2026-12-10T18:05:00Z
---

# Phase 17: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | fix commit 9deb750 — monotonic_ns masked before the machine-identifier heuristic |
| WR-02 | warning | fixed | fix commit 535b281 — C0 controls and DEL rejected in core messages |
| WR-03 | warning | fixed | fix commit 88e2bf5 — U+0085/U+2028/U+2029 rejected in core messages |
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
The three Warnings were fixed and verified (host_diagnostics + diagnostics_evidence_contract 2/2; verifier contract 95/95). The Info findings are latent, non-blocking, and carried forward.
