---
phase: "04"
slug: "browser-battery-save-lifecycle"
status: verified
threats_open: 0
asvs_level: 1
register_authored_at_plan_time: true
created: "2026-11-11"
---

# Phase 04 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| User-selected content → browser host | Content is bounded, hashed for local identity, and loaded into the selected core. | Local file bytes; never copied to reports or network requests. |
| Same-origin IndexedDB → active core | Browser storage is untrusted input and is validated before import. | Versioned save envelope, identity fields, bounded media payload, digest. |
| Host → public media-copy API | Host provides a bounded reusable destination and checks returned extent/status. | Battery media bytes remain in memory and local storage only. |
| Test browser server → consumer assets | Test-only loopback server allowlists and hashes the staged public consumer assets. | Fixed test assets; no user content or network endpoint. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-04-01 | Tampering | `lfweb_copy_media` wrapper | medium | mitigate | Validate destination capacity and exact returned extent before reading; bounded browser consumer route passes. | closed |
| T-04-02 | Denial of Service | Per-advance media polling | low | mitigate | Reuse one fixed buffer, measure copy cost, and keep storage work outside guest advancement. | closed |
| T-04-03 | Tampering | IndexedDB save envelope | high | mitigate | Validate identity, version, bounds, and payload digest before import or replacement; contract cases reject malformed and incompatible rows. | closed |
| T-04-04 | Information Disclosure | Content identity and reports | medium | mitigate | Keep content digest in local IndexedDB metadata; never persist file bytes, filename, or path. | closed |
| T-04-05 | Repudiation | Saved status | medium | mitigate | Acknowledge only after transaction completion and exact fresh readback; uncertainty is explicit. | closed |
| T-04-06 | Tampering | Concurrent IndexedDB writers | medium | mitigate | Compare the expected revision inside the readwrite transaction; stale replacement is refused. | closed |
| T-04-07 | Denial of Service | Failed storage transaction | medium | mitigate | Preserve the committed row on pre-commit failure and keep guest advancement independent of storage. | closed |
| T-04-08 | Tampering | Delete-current-save UI | medium | mitigate | Confirm deletion, compare the observed revision in-transaction, and remove only the selected identity. | closed |
| T-04-SC | Tampering | Package dependencies | low | accept | No package-manager installation or new runtime dependency was added. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

## Accepted Risks Log

No accepted security risks. Browser storage remains best-effort and user-clearable; the scope makes no crash, power-loss, eviction-resistance, authentication, backup, or synchronization guarantee.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-11 | 9 | 9 | 0 | GSD phase executor (ASVS L1, plan-authored register) |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-11
