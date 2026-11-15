---
phase: "04"
slug: "dmg-mbc5-battery-save-consumer-proof"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-14"
---

# Phase 04 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Caller to adapter/core | Cartridge data, media identity, pointers and lengths enter the native adapter. | ROM headers, media bytes, buffer capacities |
| Host save to consumer | Save records and file paths enter the consumer's restore and replacement flow. | Bounded record bytes and paths |
| Build/install to relocated consumer | Package metadata and test binaries enter a downstream process isolated from checkout/build paths. | Installed artifacts, CMake package metadata, test evidence |
| Test results to support claims | Machine reports and generated fixture metadata support compatibility and documentation claims. | Source identity, route results, fixture and license metadata |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-04-01 | Tampering | Cartridge admission | medium | mitigate | Validate cartridge type, ROM/RAM geometry, DMG mode and flags before replacing active content; test preservation after refusal. | closed |
| T-04-02 | Tampering | Media import/copy | medium | mitigate | Validate media identity and exact extent before mutation, stage complete copies, and assert guest/caller preservation on refusal. | closed |
| T-04-03 | Tampering | Save-envelope parser/import | medium | mitigate | Validate schema, length, content identity, profile/configuration, media identity/extent and payload digest before import. | closed |
| T-04-04 | Denial of service | Save replacement | medium | mitigate | Bound save reads; restrict the random scratch root and storage directory to owner-only `0700`; verify pre-rename cleanup, previous-record preservation and fresh-process recovery. | closed |
| T-04-05 | Tampering | Relocated package/evidence | medium | mitigate | Deny checkout/build paths in the downstream process and bind reports to installed artifacts and executable digests. | closed |
| T-04-06 | Tampering | Result validator | medium | mitigate | Reject missing, failed, skipped, duplicate and identity-mismatched evidence through production-validator controls. | closed |
| T-04-07 | Repudiation | Compatibility evidence | low | mitigate | Bind final reports and named test rows to the exact committed source and tracked source fingerprint. | closed |
| T-04-08 | Tampering | Support documentation | low | mitigate | Compare support claims with generated fixture metadata, consumer results and explicit support limits. | closed |
| T-04-SC | Tampering | Dependency inputs | low | mitigate | Retain and verify the existing GabbaBoy version/source pin; do not introduce package or dependency changes. | closed |

T-04-SC appears in multiple plan threat tables and is counted once as a unique threat.

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-14 | 9 unique | 9 | 0 | `gsd-security-auditor`; orchestrator recorded result |

### Audit Evidence

- Verdict: **SECURED**, ASVS L1, `block_on: high`, `threats_open: 0`; no unregistered flags were found.
- Audited implementation snapshot: LibFuturo commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2`, fingerprint `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76`.
- T-04-04 runtime probe observed mode `0700` for both newly created save-test directories; four focused source save/recovery tests passed.
- The exact-source MBC5 preflight, canonical check (`64/64` CTests and `77/77` required rows), and sequential API 8 regression (`17/17`) passed after the fix.
- Code review of the two changed CMake files completed with no findings.

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risks are documented; none were accepted.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-14.
