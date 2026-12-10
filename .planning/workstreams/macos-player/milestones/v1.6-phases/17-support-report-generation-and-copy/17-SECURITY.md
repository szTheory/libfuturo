---
phase: "17"
slug: "support-report-generation-and-copy"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-10"
---

# Phase 17 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Report write to bundle publication | A report write can fail after other files were written; a partial pair must not be published. | Report text, bundle metadata |
| Report file to clipboard | The copy action reads a writer-produced file and places it on the pasteboard. | Redacted report text |
| Writer constants to verifier constants | The independent oracle hard-codes bounds that must match the compiled writer. | Numeric bounds |
| Documentation to shipped behavior | The docs gate must pin only facts the code actually implements. | Product claims |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-17-01 | Information Disclosure | `report.json`, `report.txt` | high | mitigate | Reports carry only identity, a SHA-256 digest, a byte count, numeric timing, event types, and bounded recent events; the verifier independently re-scans both files for paths, filenames, sentinels, credentials, and machine identifiers (`diagnostics_evidence.py` privacy scan, `SUMMARY_PRIVACY`, sentinel tokens). | closed |
| T-17-02 | Tampering | Report and bundle files | high | mitigate | Atomic 0600 writes with `O_NOFOLLOW`/`O_EXCL`/`O_CLOEXEC` under a 0700 directory (`LFHostDiagnostics.m:590-623,781,838,1300`); the verifier rejects symlinks, foreign owners, group/other bits, and unexpected entries (`diagnostics_evidence.py:262,358`). | closed |
| T-17-03 | Denial of Service | Report size and event tail | medium | mitigate | Each report capped at 512 KiB (`kLFDiagMaxReportBytes`, `MAX_REPORT_BYTES`), at most 20 events (`MAX_REPORT_EVENTS`), 16 MiB bundle bound (`MAX_BUNDLE_BYTES`); fail closed without publishing a partial report. | closed |
| T-17-04 | Information Disclosure | `copySupportReport:` | high | mitigate | Copies only the writer-produced `report.txt`; never copies `events.json`, frames, or failure internals; no network or upload path exists (`LFHostApplication.m:3393,4171`). | closed |
| T-17-05 | Tampering | Report file read | medium | mitigate | Opens with `O_RDONLY \| O_NOFOLLOW \| O_CLOEXEC`, requires a regular current-user file with no group/other bits, bounds the read to 512 KiB, and compares pre/post SHA-256 (`LFHostApplication.m:1712,1748,1767`). | closed |
| T-17-06 | Elevation of Privilege | Copy source selection | medium | mitigate | The source URL is set only by a successful writer finalize in this process; the menu cannot inject an arbitrary path, and an unset source disables the action (`validateMenuItem:` at `LFHostApplication.m:4171`). | closed |
| T-17-07 | Tampering | Capture and failure finalize | high | mitigate | On report write failure, a capture keeps the interrupted shape and a failure record publishes nothing; injection is consumed once (`LFHostDiagnostics.m:39-42,672,991-1023,1699-1710,1890-1905`); the verifier accepts the interrupted shape and rejects report files in it. | closed |
| T-17-08 | Information Disclosure | Zero-event and disabled copy states | medium | mitigate | Closed-loop clipboard round-trip with a named test pasteboard; the action is disabled when no completed report exists; no network or upload added. | closed |
| T-17-09 | Tampering | Verifier bound constants | medium | mitigate | The verifier parses the writer source constants with a restricted integer-product parser (`test_diagnostics_evidence.py:403-467,1144`) and fails by constant name on drift. | closed |
| T-17-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package-manager installs occurred; the package-legitimacy gate invariant is retained. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

No accepted risks.

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-10 | 10 | 10 | 0 | gsd-secure-phase (L1 mitigation check) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-10
