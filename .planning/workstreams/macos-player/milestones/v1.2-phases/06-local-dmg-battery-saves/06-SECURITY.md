---
phase: "06"
slug: "local-dmg-battery-saves"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-20"
---

# Phase 06 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Local save file to host parser | Existing files may be malformed, stale, oversized, or from another cartridge. | Versioned identity fields and an 8,192-byte battery payload. |
| Host to public SDK media import | Host-owned save bytes cross into guest-owned battery media. | Validated SDK media identity, exact extent, and payload. |
| App shutdown to session owner queue | Close, quit, and replacement coordinate guest work and local writes. | Quiescent battery bytes and one save outcome. |
| Generated fixture and save output to repository | Test media and records must not enter tracked product content. | Generated ROM and scratch save files remain in ignored build or scratch paths. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-06-01 | Tampering | Battery envelope parser | high | mitigate | Validate version, profile/configuration/content/media identity, exact lengths, and payload digest before import; `host_dmg_battery_save` covers malformed identities and payloads. | closed |
| T-06-02 | Tampering | Staged record replacement | high | mitigate | Lock writes, compare the loaded record version, validate staged bytes, atomically replace, then read back; failed readback restores prior bytes or removes an unconfirmed first record. | closed |
| T-06-03 | Elevation of Privilege | Player guide claims | low | mitigate | The static `--docs` contract requires the supported routes, exact save boundary, and compatibility limits. | closed |
| T-06-04 | Tampering | Identity refusal path | high | mitigate | Reject mismatched or malformed records before import or overwrite; preserve the previous bytes and guest defaults. | closed |
| T-06-05 | Denial of Service | Orderly save failure path | medium | mitigate | Report failure once, preserve the last valid bytes, and complete requested shutdown without a retry loop. | closed |
| T-06-06 | Tampering | Test fixture/artifact paths | low | mitigate | Keep generated fixture, process results, and save data under ignored build or scratch storage. | closed |
| T-06-SC | Tampering | Dependency installation | high | mitigate | No package-manager dependency installation was planned or performed; no package manifest or lockfile was changed for this phase. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*  
*Severity: critical > high > medium > low — only open threats at or above the configured threshold count toward `threats_open`.*

## Accepted Risks Log

No accepted threats.

The evidence does not include simultaneous lock-contention stress or OS-crash/power-loss simulation. Those are verification limits, not claims of stronger durability; the player guide makes no power-loss guarantee.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-20 | 7 | 7 | 0 | GSD phase review |

## Sign-Off

- [x] All threats have a disposition.
- [x] No accepted threats need a separate risk entry.
- [x] `threats_open: 0` confirmed at ASVS level 1.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-20
