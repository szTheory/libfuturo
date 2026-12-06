---
phase: "07"
slug: "exact-a78-and-dmg-consumer-qualification"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
register_authored_at_plan_time: true
created: "2026-11-21"
---

# Phase 07 — Security

> Per-phase security contract: planned threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Exact-source fetch to package build | Pinned Muhtari and GabbaBoy source becomes local build input. | Core source, package metadata, revisions |
| Installed package to relocated consumer | A downstream process must use only the moved public package after original paths are denied. | Installed headers, libraries, fixture allowlist |
| Generated fixture to consumer/oracle | Generated content is bounded input; byte identity is independent of labels. | A78 and DMG generated fixtures, expected outputs |
| Route results to qualification report | Multiple route records may be incomplete or contradictory. | Run IDs, preflight, target, hashes, test results |
| Toolchain setup | Build tools are provisioned inside the disposable pinned Ubuntu target. | Tool packages and local run evidence |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-07-01 | Tampering | Exact Muhtari source/package inputs | high | mitigate | Pinned source probe and validator bind origin/version/revision to route and package results. | closed |
| T-07-02 | Information disclosure | Relocated A78 consumer and original prefixes | high | mitigate | Read-only, network-disabled relocated route proves moved-package access and denies checkout/build/original stage. | closed |
| T-07-03 | Tampering | A78 fixture identity and bounds | high | mitigate | One run-owned 16,512-byte fixture is byte-digest checked across both routes and not identified by label. | closed |
| T-07-04 | Tampering | Exact GabbaBoy source/package | high | mitigate | Pinned source probe and validator bind origin/version/revision and package metadata across both DMG routes. | closed |
| T-07-05 | Information disclosure | Relocated DMG consumer | high | mitigate | Moved package and fixture allowlist are positively checked; checkout/build/original stage access is denied before configure/build/test. | closed |
| T-07-06 | Tampering | DMG cartridge and fixture | high | mitigate | Bounded generated 32 KiB cartridge, independent oracle, exact 8 KiB battery extent, and refusal controls bind media support to the supported identity. | closed |
| T-07-07 | Tampering | Evidence aggregation | high | mitigate | Validator recomputes current source fingerprint, orders attempts by run-start ID, cross-binds route/preflight/target identities, and rejects contradictory evidence. | closed |
| T-07-SC | Tampering | Package-manager dependencies | high | mitigate | No npm, pip, or cargo dependency was added; standard build tools are provisioned in the disposable Ubuntu container. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward `threats_open`.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).*

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-21 | 8 | 8 | 0 | gsd-security-auditor |
| 2026-12-06 | 8 | 8 | 0 | Phase 07 verification refresh |

## Sign-Off

- [x] All threats have a disposition.
- [x] No accepted risks remain undocumented.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-21

The December 6 refresh reran the target and path-denial gates, pinned identity checks, fixture and archive comparisons, and evidence contradiction controls using the existing toolchain image. [Current qualification and run evidence](07-QUALIFICATION.md)

## Evidence Scope

This phase's security review covers local emulated Ubuntu 24.04 x86_64 source and relocated-consumer routes. Native Ubuntu desktop, hosted CI, hardware, and DMG save-file lifecycle remain unrun and are not represented as mitigated by this phase.
