---
phase: "13"
slug: "battery-free-fresh-process-snapshot-restore"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-06"
---

# Phase 13 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Host checkpoint storage to public API | Checkpoint bytes and extents are host-owned and may be malformed or corrupted before restore. | Snapshot bytes and size |
| LibFuturo adapter to linked Nesturbator core | The exact pinned core is trusted in-process; the boundary does not provide sandboxing or crash isolation. | Validated native snapshot payload and machine state |
| Process supervisor and result parser to child processes and relocated artifacts | Child statuses, lifecycle events, reports, and executable identities require validation before qualification. | Exit statuses, events, checkpoint digest, runtime and artifact identities |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-13-01 | Tampering | Envelope preflight and native restore | high | mitigate | `src/nesturbator_adapter.c` checks version, bounds, and stable identity before native restore and commits continuation only after native success; snapshot refusal tests preserve literal continuation. | closed |
| T-13-02 | Tampering | Content/build identity | medium | mitigate | Owned SHA-256 and known-answer coverage bind exact content bytes and deterministic build identity; both fresh-process reports record the exact content digest and same-length content control. | closed |
| T-13-03 | Repudiation | A/B lifecycle evidence | medium | mitigate | `tests/nesturbator_fresh_process_supervisor.sh` validates close, exact bytes, ordered child statuses, timeouts, cancellation, and prevents B after A failure. | closed |
| T-13-04 | Tampering | Relocated package path and consumer | medium | mitigate | The installed consumer runs from the relocated prefix and the required-result validator binds the moved libraries, core, package metadata, and fresh-process executable hashes. | closed |
| T-13-05 | Denial of Service | A/B process supervisor | medium | mitigate | Child execution is bounded; timeout and cancellation controls run in `nesturbator_fresh_process_supervisor_controls`, and the supervisor records status before starting a later child. | closed |
| T-13-06 | Tampering | Stable identity and content digest | high | mitigate | Source refusal coverage confirms digest mismatch is rejected before native entry; the installed consumer checks public refusal and unchanged literal continuation without attributing a private guard. | closed |
| T-13-07 | Tampering | Native payload restore | high | mitigate | A full-size corrupted native payload is rejected by the pinned loader and the receiver's literal continuation remains unchanged in the source and installed reports. | closed |
| T-13-08 | Repudiation | Process and artifact report | high | mitigate | Source and installed evidence requires ordered child statuses, checkpoint close and digest, exact runtime identity, target, and hashes for artifacts actually exercised. | closed |
| T-13-09 | Tampering | Required-result validation | high | mitigate | `cmake/ValidateRequiredResults.cmake` has controls for omissions, mismatch, wrong oracle, bad hash, timeout/cancellation, and reordered lifecycle; the canonical gate requires both routes. | closed |
| T-13-10 | Information Disclosure | Contract/profile guarantees | low | mitigate | The public contract and profile identify the exact target and trusted in-process boundary, distinguish integrity from authentication, and state the evidence limits; the Plan 13 review found no documentation issues. | closed |
| T-13-SC | Tampering | Dependency and scope controls | high | mitigate | The phase added no package-manager install, sibling-repository operation, or external action and kept the exact local target and trust model. The canonical evidence records the selected source and dependency identities. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above the high threshold count toward `threats_open`.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-06 | 11 | 11 | 0 | GSD execute-phase evidence audit (ASVS L1) |

The shared `T-13-SC` scope-control entry appears in multiple plans and is recorded once above.

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-06
