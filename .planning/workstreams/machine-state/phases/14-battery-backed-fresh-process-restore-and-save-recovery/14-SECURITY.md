---
phase: "14"
slug: "battery-backed-fresh-process-restore-and-save-recovery"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-07"
---

# Phase 14 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Public host API to selected core | The host links the selected trusted core in-process. Snapshot and save buffers cross the public API; identity, extent, capability, and failure behavior are checked by the contract and consumer tests. | Generated test content, machine snapshots, save payloads, status codes |
| Build and installed-consumer qualification | The source and relocated installed consumers are separate routes. The validator binds reports to the source revision, runtime identity, package/archive/executable hashes, and exact route. | Generated fixture identities, checkpoint digests, package hashes, lifecycle and refusal reports |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-14-01 | Tampering | Snapshot restore | high | mitigate | Stable identity and bounded extent checks; refusal cases assert continuation, media, and generation preservation in source and installed consumer checks. | closed |
| T-14-02 | Denial of service | Checkpoint reader and child supervisor | high | mitigate | Bounded snapshot extents, child timeouts, cancellation handling, and process-tree cleanup; supervisor controls cover failure paths. | closed |
| T-14-03 | Tampering | Selected-save acknowledgment | high | mitigate | Preserve selected R3 through restore and pre-rename failure; commit R2 only after exact reopen/readback. See `tests/nesturbator_fresh_process_supervisor.sh` and installed consumer route. | closed |
| T-14-04 | Repudiation | A/B lifecycle | medium | mitigate | Require A close and zero exit before B; B imports R3 before advancement and records ordered lifecycle events. | closed |
| T-14-05 | Spoofing | Installed package resolution | high | mitigate | Relocate the install, hide source/build/staging paths, reject ambient packages, and record package, archive, executable, and runtime identities. | closed |
| T-14-06 | Tampering | Installed checkpoint and save custody | high | mitigate | Installed route independently checks identity, full media, save custody, pre-rename failure preservation, and readback before acknowledgment. | closed |
| T-14-07 | Repudiation | Installed negative controls | medium | mitigate | Require a normal pass plus exact expected assertion failures; setup, timeout, and cleanup failures do not count as successful controls. | closed |
| T-14-08 | Spoofing | Required consumer rows and artifacts | high | mitigate | `scripts/check.sh` requires separate source and installed battery rows; validator pairs them with the current source and installed identities. | closed |
| T-14-09 | Tampering | Report parsing | high | mitigate | Validator rejects missing, duplicate, or mismatched fields; mutation controls exercise identity, event, route, digest, and artifact failures. | closed |
| T-14-10 | Repudiation | Lifecycle, save, and oracle evidence | medium | mitigate | Ordered events, exact save readback/ack boundary, full refusal vector, and independent progress/video/audio/media literals are required. | closed |
| T-14-11 | Denial of service | Canonical child stages | medium | mitigate | Stage deadlines propagate cancellation and nonzero status and require cleanup evidence; `scripts/check.sh` and process-tree controls enforce this. | closed |
| T-14-12 | Tampering | Contract and save guidance | high | mitigate | `cmake/CheckContract.cmake` links the public contract and documentation to source and installed routes, evidence rows, and literal oracles. | closed |
| T-14-13 | Repudiation | Final qualification evidence | high | mitigate | `14-EVIDENCE.md` records the final canonical run, source revision, actual source/installed identities, hashes, and required results. | closed |
| T-14-14 | Information disclosure | Saved fixtures and evidence | medium | mitigate | Phase 14 keeps generated checkpoint/save/ROM payloads out of tracked phase evidence; reports retain identities and digests only. The generated fixture is created in temporary/build output. | closed |
| T-14-SC | Tampering | Package acquisition | high | mitigate | No dependency or package installation was added; existing pinned public build inputs are retained. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*  
*Severity: critical > high > medium > low — only open threats at or above `workflow.security_block_on` count toward `threats_open`.*

## Accepted Risks Log

No phase-specific accepted risks. The existing linked-core trust boundary and the limits of the orderly same-build restart qualification remain as stated in the project architecture and phase contract; this phase does not claim process isolation, crash recovery, power-loss durability, or portability beyond the recorded target.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-07 | 15 | 15 | 0 | GSD orchestrator, ASVS L1 plan-authored register review |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-07
