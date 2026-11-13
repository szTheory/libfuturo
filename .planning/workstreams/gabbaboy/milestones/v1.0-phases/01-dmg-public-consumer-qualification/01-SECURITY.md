---
phase: 01-dmg-public-consumer-qualification
status: verified
threats_open: 0
asvs_level: 1
block_on: high
created: "2026-11-12"
---

# Phase 1 — Security

> Per-phase security contract: declared threat mitigations, accepted risks, and audit result.

## Trust boundaries

| Boundary | Description | Data crossing |
|---|---|---|
| Public source to local static build | Only exact verified GabbaBoy source is acquired and compiled into the trusted host process. | Dependency origin, revision, source tree and compiler inputs |
| Generated ROM to emulator | Guest bytes and finite work remain bounded; the trusted native core is not process-isolated. | ROM content, logical input, frame budget, pixels and PCM |
| Installed package to independent consumer | Host package search and imported targets may otherwise substitute artifacts. | Package configuration, archive paths, notices and public API |
| Child evidence to canonical acceptance | Logs alone cannot prove an exact successful consumer route. | Reports, inventories, JUnit, child status and artifact hashes |
| Qualification records to published claims | Unrun targets or stale binaries must not become implied support. | Source identity, route reports, fixtures, documentation and test status |

## Threat register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-01-01 | Tampering | GabbaBoy source acquisition | High | Mitigate | Reject overrides and verify canonical origin, full revision and clean source before configure. | Closed |
| T-01-02 | Denial of service | Feasibility probe | Medium | Mitigate | Finite iteration bounds, 30-second CTest timeout and bounded process cleanup. | Closed |
| T-01-03 | Spoofing | Fixture and oracle | Medium | Mitigate | Separate derivation and literal oracle; wrong-output mutations cannot pass. | Closed |
| T-01-04 | Tampering | DMG adapter | High | Mitigate | Validate profile/content and stage output until successful completion. | Closed |
| T-01-05 | Information disclosure | Stereo output copy | High | Mitigate | Initialize staging, bound native counts, checked arithmetic and copy only initialized channel values. | Closed |
| T-01-06 | Elevation of privilege | Capability dispatch | Medium | Mitigate | Expose only supported capabilities; refuse unsupported media, snapshot, hardware and concurrency operations. | Closed |
| T-01-07 | Tampering | Input admission | Medium | Mitigate | Bound events, order presses before STOP_WAKE, and queue atomically after preflight. | Closed |
| T-01-08 | Information disclosure | Output extents | High | Mitigate | Check stride, extent, conversion and native counts; preserve row and tail guards. | Closed |
| T-01-09 | Denial of service | Frame work and STOP | Medium | Mitigate | Limit work to one frame, bound queued events/debt, and return resumable STOP without retry loops. | Closed |
| T-01-10 | Tampering | Failed content replacement | High | Mitigate | Validate configuration/content before mutation and compare continuation after rejected replacement. | Closed |
| T-01-11 | Spoofing | Installed package resolution | High | Mitigate | Include colocated package configuration and validate metadata and every imported archive location. | Closed |
| T-01-12 | Repudiation | Relocation report | Medium | Mitigate | Bind source, fixture and artifact hashes to child status and route identity. | Closed |
| T-01-13 | Tampering | Default package | Medium | Mitigate | Fresh default-off install and public disabled consumer prove optional source and artifacts absent. | Closed |
| T-01-14 | Spoofing | Required-result validation | High | Mitigate | Cross-check route identity/status, CTest inventory, JUnit, child outcomes and actual artifacts; require both routes. | Closed |
| T-01-15 | Tampering | Evidence references | High | Mitigate | Require unique schema keys, safe contained relative paths, regular files and actual hashes. | Closed |
| T-01-16 | Repudiation | Canonical execution | Medium | Mitigate | Capture declared build-input identity before work and reject drift before accepting results. | Closed |
| T-01-17 | Repudiation | Qualification record | Medium | Mitigate | Preserve exact commands, statuses, source identity and retained evidence hashes. | Closed |
| T-01-18 | Spoofing | Profile documentation | Medium | Mitigate | Tie claims to measured source/installed evidence and state excluded capabilities and targets. | Closed |
| T-01-SC | Tampering | Dependency acquisition | High | Mitigate | Keep the exact public Git pin and required notices; add no package-manager dependency. | Closed |

## Accepted risks

No accepted risks. The trusted core runs in-process and is not crash-isolated; this is an explicit project trust boundary, not a mitigation claim.

## Security audit trail

| Audit date | Threats total | Closed | Open | Run by |
|---|---:|---:|---:|---|
| 2026-11-12 | 19 | 19 | 0 | GSD security auditor, ASVS L1 |

The auditor verified declared mitigations against implementation and consumer tests. It found no unregistered threat flags. No tests were rerun as part of this review.

## Sign-off

- [x] All threats have a disposition.
- [x] Accepted risks are documented; none were accepted.
- [x] `threats_open: 0`.
- [x] `status: verified`.

**Approval:** Verified 2026-11-12.
