---
phase: "15"
slug: "muhtari-api-8-battery-backed-fresh-process-snapshot-proof"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-09"
---

# Phase 15 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Verified upstream source to linked core | Only the selected, pinned source builds into the host process. The linked core remains trusted in-process code. | Source identity, executable code, guest machine state |
| Package discovery to imported targets | Build-tree, installed-prefix, and ambient package metadata may not substitute for the selected package. | Package metadata, CMake config paths, archive paths |
| Caller snapshot bytes to native restore | Snapshot extents and metadata are untrusted input. Identity and bounds are preflighted before the native loader is called. | Opaque snapshot header and native state |
| Host save/checkpoint files to a fresh process | The host owns paths, staging, readback, commit decisions, and acknowledgments. Test payloads remain in private scratch. | Generated fixture state, checkpoint bytes, selected save bytes |
| Test processes to local evidence | Supervisors bound child work and clean attributable processes; durable evidence contains sanitized metadata only. | Test events, artifact identities, CTest results |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-15-01 | Tampering | `MuhtariProbe.cmake` | high | mitigate | Exact upstream origin/commit, clean-tree and override checks, API/version validation; API 8 source route passed. | closed |
| T-15-02 | Spoofing | Installed package resolution | high | mitigate | Selector/package controls check selected metadata and prefix-contained config/archive paths, including foreign-target rejection. | closed |
| T-15-03 | Repudiation | Focused check wrapper | medium | mitigate | Focused runs are labeled sampling; full qualification requires nonempty CTest and validated source/installed results. | closed |
| T-15-04 | Tampering | Snapshot preflight | high | mitigate | Version-2 header SHA-256 covers all metadata, including instance ID and load epoch; bounded fields, exact extents, build/content/config identity are checked before native load. | closed |
| T-15-05 | Denial of service | Snapshot allocation/size | high | mitigate | Live native size is queried, conversions and maximum extent are checked, and encoded extents are rejected before copy/load. | closed |
| T-15-06 | Tampering | Restore continuation | high | mitigate | Public frame/input/halt continuation is validated; native state is validated before adapter continuation is published; refusal controls verify state preservation. | closed |
| T-15-07 | Information disclosure | Fixture and snapshot diagnostics | medium | mitigate | Generated fixtures are identified by digest; persistent records exclude snapshot/save bytes and private paths. | closed |
| T-15-08 | Spoofing | SHA/CRC interpretation | low | accept | Public docs state that identity and corruption checks do not authenticate snapshots; exact-build and trusted in-process limits remain explicit. | closed |
| T-15-09 | Tampering | Host save transaction | high | mitigate | Same-directory staging, partial-write cleanup, full reopened readback, and acknowledgment only after verified commit. | closed |
| T-15-10 | Tampering | Native semantic refusal | high | mitigate | Valid-checksum semantic-invalid state is rejected; media, generation, continuation, selected save, and acknowledgment preservation are checked. | closed |
| T-15-11 | Repudiation | A/B lifecycle | high | mitigate | Source and moved-installed routes require ordered close, destroy, exit, import, restore, custody, and readback evidence. | closed |
| T-15-12 | Denial of service | Child lifecycle | medium | mitigate | Bounded supervisors, signal handling, process-group cleanup, and failure controls; the final local process-tree test passed. | closed |
| T-15-13 | Information disclosure | Child logs/report | medium | mitigate | Private scratch is cleaned and retained records contain sanitized event metadata only. | closed |
| T-15-14 | Spoofing | Moved package resolution | high | mitigate | Relocated consumers verify package metadata and archive/config paths with ambient resolution poisoned and source/build fallback unavailable. | closed |
| T-15-15 | Repudiation | Required-result validator | high | mitigate | Unique current source/installed reports, ordered facts, and artifact hashes are bound to CTest status. | closed |
| T-15-16 | Tampering | Report path/artifact resolution | high | mitigate | Root-bounded relative paths, traversal rejection, unique run IDs, and route-swap controls are exercised. | closed |
| T-15-17 | Information disclosure | Retained evidence | medium | mitigate | Public artifacts and sanitized metadata are retained; raw checkpoint/save payloads remain in temporary scratch. | closed |
| T-15-18 | Denial of service | Relocation stage | medium | mitigate | Bounded stages, cleanup traps, fixture permission restoration, and attributable process cleanup pass on local macOS arm64. | closed |
| T-15-19 | Spoofing | Public identity/support claims | medium | mitigate | Profile, build, options, pending/completed boundary, and capability/operation distinction match both current route reports and public documentation. | closed |
| T-15-20 | Repudiation | Final validation sign-off | high | mitigate | Final API 8 and canonical API 7 commands passed after the last relevant change; standard-depth code review is clean. | closed |
| T-15-21 | Information disclosure | Tracked evidence | medium | mitigate | Evidence uses repository-relative public artifact references and sanitized metadata, with no raw saves or private paths. | closed |
| T-15-SC | Tampering | Third-party package installs | high | mitigate | No new package was introduced; implementation uses existing CMake/CTest/shell and project-owned SHA-256. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward `threats_open`.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-15-01 | T-15-08 | Snapshot SHA-256 and native CRC detect accidental corruption and identity mismatches but are not authentication; selected cores remain trusted in-process code without crash isolation. This matches the approved initial trust model. | Phase 15 plan-time disposition | 2026-11-09 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-09 | 22 | 22 | 0 | GSD orchestrator, ASVS L1 plan-authored register review |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-09
