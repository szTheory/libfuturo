---
phase: "03"
slug: "game-progress-across-process-restart"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-01"
---

# Phase 03 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Host consumer → public API and adapter | Host buffers and identity metadata enter the selected core adapter. | Content/config identity, media identity, bytes, and guest generation. |
| Save file → host parser | Persisted input is untrusted and must be bounded before allocation or import. | Envelope fields and media payload. |
| Host process → save destination | Temporary stages and an existing destination may be malformed or raced. | Complete envelope bytes and rename operation. |
| Writer process → fresh restorer | Only committed bytes and explicit acknowledgment persist between process lifetimes. | Save envelope and acknowledgment fields. |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-03-01 | Tampering | Media import validation | medium | mitigate | Envelope bounds, host content/config identity, media identity, and exact loaded extent are checked before span mutation; real consumer import controls pass in `./scripts/check.sh`. | closed |
| T-03-02 | Information disclosure | Adapter save-span mapping | medium | mitigate | Source span remains adapter-local and reads return bounded caller-owned copies; `nesturbator_session` checks copy lifetime and exact extent. | closed |
| T-03-03 | Tampering | Synthetic import dispatcher | medium | mitigate | Buffer shape, identity, extent, and timing are checked before copying; `synthetic_boundaries` checks unchanged state on rejection. | closed |
| T-03-04 | Tampering | Save envelope parser/import path | medium | mitigate | Checked bounds, exact file length, host identity, and media metadata are validated before public import; `nesturbator_save_restart` passes. | closed |
| T-03-05 | Denial of service | Temporary staging/commit path | medium | mitigate | Payload is bounded, staging is unique and same-directory, pre-rename failure cleans the stage and preserves the old destination; the fresh-restorer failure path passes. | closed |
| T-03-06 | Tampering | Commit acknowledgment | medium | mitigate | Acknowledgment follows successful rename and is tied to immutable copied bytes plus captured generation; the required process test passes. | closed |
| T-03-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package-manager dependency or install step was added by this phase; all plans record an empty added-dependency list. | closed |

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
| 2026-11-01 | 7 | 7 | 0 | Codex orchestrator, ASVS L1 |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-01
