---
phase: 03-dmg-battery-save-consumer-proof
status: verified
threats_open: 0
asvs_level: 1
block_on: high
created: "2026-11-14"
---

# Phase 03 — Security

> Per-phase security contract: declared threat mitigations, accepted risks, and audit result.

## Trust Boundaries

| Boundary | Description | Data crossing |
|---|---|---|
| Public media API to selected core | Cartridge bytes and caller-owned battery data cross the LibFuturo adapter into the trusted in-process core. | ROM content, media identity, media extent, guest state |
| Test host to save filesystem | The host validates a versioned envelope, stages a replacement, and acknowledges only verified durable bytes. | Save envelope, content/profile identity, media generation, filesystem state |
| Source and installed consumer to qualification evidence | The route must execute the intended source/package artifacts and bind outcomes to their identities. | Build identity, fixture digest, process status, test inventory, reports and logs |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-03-01 | Tampering | Battery cartridge replacement | High | Mitigate | Probe and validate the candidate header before load; compare loaded continuation after rejected replacements. | Closed |
| T-03-02 | Information disclosure | Public media copy | High | Mitigate | Copy the exact 8,192-byte span through staging and verify ownership and caller-buffer guards. | Closed |
| T-03-03 | Denial of service | Core execution | Medium | Mitigate | Bound the source and installed battery checks and stop on divergent guest behavior. | Closed |
| T-03-04 | Spoofing | Media import identity | High | Mitigate | Validate media identity, extent, loaded state, and pre-advance import ordering. | Closed |
| T-03-05 | Tampering | Save envelope and staged writer | High | Mitigate | Bound and validate records, stage in the same directory, and verify recovery after an injected pre-rename failure. | Closed |
| T-03-06 | Repudiation | Durable save acknowledgment | Medium | Mitigate | Publish acknowledgment only after reopening, verifying, and decoding the renamed bytes. | Closed |
| T-03-07 | Spoofing | Relocated installed package | High | Mitigate | Check pinned source/build identity, relocated artifacts, and ambient package isolation. | Closed |
| T-03-08 | Tampering | Battery evidence validator | High | Mitigate | Require unique fields, route-local hashes, paired identities, and semantic substitution controls. | Closed |
| T-03-09 | Denial of service | Child orchestration | Medium | Mitigate | Keep child processes bounded, check exact exits, and clean up only attributable process trees. | Closed |
| T-03-10 | Repudiation | Qualification records | Medium | Mitigate | Record current source identity, route artifacts, exact outcomes, and unsupported or unrun scope. | Closed |
| T-03-11 | Tampering | Required-result validation | High | Mitigate | Require route-specific test markers and validate paired source/installed evidence. | Closed |
| T-03-12 | Denial of service | Native host checks | Medium | Mitigate | Use bounded background checks and attributable cleanup; never change live checkout/build permissions. | Closed |
| T-03-13 | Tampering | Battery refusal assertion and success marker | High | Mitigate | Inject helper and matrix failures through the actual CLI; require nonzero exit and no success marker in source and installed routes. | Closed |
| T-03-14 | Repudiation | Review and qualification records | Medium | Mitigate | Refresh review and qualification from the new route artifacts and retain explicit evidence limits. | Closed |
| T-03-SC | Tampering | Package-manager installs | High | Accept | No npm, pip, or cargo installation and no package-manager dependency change is selected for this phase. | Closed — accepted risk |

*Status: closed · open — below high threshold (non-blocking) · open*

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---|---|---|---|---|
| AR-03-01 | T-03-SC | The approved phase uses the existing pinned core source and adds no npm, pip, or cargo installation or dependency. Reassess if a future scope adds one. | Existing Phase 03 plan disposition (`accept`) | 2026-11-14 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-14 (pre-WR-02 re-audit) | 15 | 15 | 0 | GSD security auditor, ASVS L1; accepted risk recorded from Phase 03 plan |
| 2026-11-14 (final-source re-audit) | 15 | 15 | 0 | GSD security auditor, ASVS L1; source/installed evidence bound to final fingerprint |

The final auditor verified the 14 mitigations against the implementation, paired source/installed evidence at the final fingerprint, and current qualification/review consistency. The package-manager risk remains accepted under the phase plan and is documented above; no such installation or dependency change is part of this phase. The auditor did not rerun tests; route evidence is retained in [03-QUALIFICATION.md](03-QUALIFICATION.md).

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risks are documented in the Accepted Risks Log.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** Verified 2026-11-14.
