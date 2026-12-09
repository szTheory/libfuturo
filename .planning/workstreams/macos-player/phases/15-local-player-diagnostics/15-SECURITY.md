---
phase: "15"
slug: "local-player-diagnostics"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-09"
---

# Phase 15 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| App delegate → LFHostDiagnostics | Menu/footer/reveal drive the bounded writer; user actions cannot bypass its bounds. | Capture control state, content digest/byte length |
| Writer → local filesystem | Bundle written under the app-owned Application Support root. | Local diagnostic events, frames, summary, manifest (0600 in 0700) |
| Local bundle → user/Finder | User inspects the bundle locally before choosing to share. | Local evidence; no automatic egress |
| Product binary → boundary checker | Shipped binary is the evidence that test hooks and capture/network surfaces stayed out. | Strings, symbols, linkage, compile records |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-15-01 | Tampering | LFHostDiagnostics bundle directory | high | mitigate | mkdir EEXIST collision retry, lstat owner/0700 checks, O_NOFOLLOW/O_EXCL on every open; non-regular files and paths outside the app-owned root rejected (`LFHostDiagnostics.m`). | closed |
| T-15-02 | Information Disclosure | LFHostDiagnostics event/frame writer | high | mitigate | Fixed template fields and bounded enums; content identity is SHA-256 digest plus byte count only; files 0600, directory 0700; no path, filename, ROM/save bytes, credentials, or machine identifiers. | closed |
| T-15-03 | Denial of Service | event/frame/summary collector | high | mitigate | Enforced bounds `kLFDiagMaxDurationNS` (15 s), 2048 events, 3 checkpoint pairs, 1024 px/dimension, 2 MiB/PNG, 512 KiB events doc, 16 MiB bundle; breach stops capture. | closed |
| T-15-04 | Tampering / Repudiation | JSONL sidecar and finalize ordering | medium | mitigate | Single write per JSONL line, INCOMPLETE created at start and removed only at final finalize, manifest status written last, fsync per image and at finalize. | closed |
| T-15-05 | Information Disclosure | LFHostApplication reveal/finalize path | high | mitigate | Reveal only the app-owned diagnostics directory via `activateFileViewerSelectingURLs:`; bundle files 0600 in a 0700 directory. | closed |
| T-15-06 | Information Disclosure | LFHostApplication alerts and footer | medium | mitigate | Fixed-template alert copy names only the app-owned folder; footer/announcements carry no content path, filename, or credential; failure announcements use high priority. | closed |
| T-15-07 | Information Disclosure | diagnostics_evidence.py redaction scan | high | mitigate | Sentinels for content filename/path, absolute/home paths, credentials, machine identifiers, ANSI, and raw ROM/save bytes; only content identity is a 64-hex digest; private-mode and owner checks enforced. | closed |
| T-15-08 | Information Disclosure | product binary linkage/symbols | high | mitigate | Product boundary checker asserts no ScreenCaptureKit/CGDisplayStream/AVCaptureScreenInput and no socket/Network/CFNetwork listener or URL-session symbols. | closed |
| T-15-09 | Tampering | product compile record | high | mitigate | `LFHostDiagnostics.m` product record requires `LF_HOST_DIAGNOSTICS` and forbids test defines; `--test-diagnostics` is a forbidden argument; `FORBIDDEN_SELECTORS` keeps the test initializer out. | closed |
| T-15-SC | Tampering | dependency acquisition | high | mitigate | No npm/pip/cargo install; standard-library Python and the existing toolchain only; no dependency manifest changed during the phase. | closed |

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
| 2026-12-09 | 10 | 10 | 0 | gsd-secure-phase (orchestrator) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-09
