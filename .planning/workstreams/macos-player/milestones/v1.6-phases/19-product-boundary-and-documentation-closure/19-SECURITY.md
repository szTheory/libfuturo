---
phase: "19"
slug: "product-boundary-and-documentation-closure"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-10"
---

# Phase 19 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Shipped product binary to user | The signed product exposes local support controls and must not link a broader reporting, capture, or crash surface. | Support controls and approved copy |
| Product build config to shipped binary | Test-only definitions and seams must not enter the product compile. | Compile definitions and symbols |
| Documentation to user or maintainer | The written contract must match shipped behavior and cannot silently weaken. | Contract prose |
| Source tree to claimed evidence | The canonical gate must run on the exact delivered tracked source. | Build and test evidence |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-19-01 | Tampering | `check-product-boundary.py` | high | mitigate | Requires the four support controls and action paths, adds calibration mutations (22 total after the code-review fix), and fails the canonical gate on any accepted recontamination. | closed |
| T-19-02 | Information Disclosure | shipped product linkage | high | mitigate | Requires absence of upload, network, screen-capture, and crash-handler markers in linked text, binary strings, and undefined symbols; calibrated with a synthetic Crashpad marker. | closed |
| T-19-03 | Elevation of Privilege | product launch path | high | mitigate | Requires exactly one `startDiagnosticsCapture` reference inside `toggleDiagnostics:` and none (including `toggleDiagnostics:`) in `applicationDidFinishLaunching:` or `startHost`; calibrated with a synthetic launch-time reference. | closed |
| T-19-04 | Repudiation | docs and docs gate | medium | mitigate | Section-scoped pins require every contract and excluded-surface fact; the final gate runs only after a source rebuild with tracked paths confirmed. | closed |
| T-19-05 | Tampering | stale build artifact used for evidence | medium | mitigate | Task 3 rebuilds the SDK, product, and test targets from the delivered source and greps the fresh canonical log. | closed |
| T-19-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package-manager install or dependency-manifest change occurs; the canonical build reuses the pinned Nesturbator and Muhtari inputs and verifies their digests. | closed |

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
| 2026-12-10 | 6 | 6 | 0 | gsd-secure-phase (L1 mitigation check) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-10
