---
phase: "10"
slug: "fresh-process-restore-and-independent-save-revisions"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-17"
---

# Phase 10 — Security

> Security disposition for the bounded local source-consumer route. The selected native core is trusted in-process code; this phase does not add crash containment or authenticate snapshot provenance.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Consumer process and generated fixture | Public LibFuturo API, pinned GabbaBoy core and test supervisor run in one local process tree. | Generated ROM, caller-owned snapshot/save files, process result markers and identities. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-10-01 | Tampering | Snapshot/save readers | High | Mitigate | Regular-file and exact-extent checks, 1 MiB snapshot cap, identity-bound validation, refusal controls and restore before positive advancement; covered by the final source suite. | closed |
| T-10-02 | Tampering | R2 save replacement | High | Mitigate | Preserve byte-exact R3 and acknowledgment through restore and injected pre-rename failure; reopen and compare explicit R2 before acknowledgment. | closed |
| T-10-03 | Spoofing | Child result evidence | Medium | Mitigate | Require ordinary exits, distinct numeric PIDs, matching fixture/build identity and exact role markers; canonical PIDs are in focused JUnit. | closed |
| T-10-04 | Denial of service | Consumer subprocesses | Medium | Mitigate | Bound fixture/hash and child-role timeouts, CTest timeout and supervisor cleanup; final gate completed without timeout. | closed |
| T-10-05 | Information disclosure | Scratch artifacts | Low | Accept | Generated lawful fixtures and save/snapshot bytes only; no commercial ROM/BIOS bytes or raw generated binaries are tracked; scratch stays under the local build tree. | closed |
| T-10-06 | Spoofing | Negative oracle controls | High | Mitigate | Four wrong expectations fail ordinarily at real comparison points with class-specific diagnostics and no success marker; exact focused oracle-control test passed. | closed |
| T-10-07 | Repudiation | Qualification evidence | High | Mitigate | Exact test membership, target map, JUnit membership, zero skips and unchanged fingerprint bind the final source/default-off/API 8/focused routes. | closed |
| T-10-08 | Denial of service | Gate and negative controls | Medium | Mitigate | Sequential bounded negative roles, bounded full stages and process-tree cleanup; every final stage completed. | closed |
| T-10-09 | Tampering | Negative test inputs | Medium | Mitigate | Isolated producer scratch per class; each case changes only its expected value at the actual comparison. | closed |
| T-10-10 | Repudiation | Final qualification | High | Mitigate | Final gate is bound to fingerprint `447f3082cf39b9e88d4e469db7dd23c67f9032af652b8f2a86c7fb491df958f2`, source commit, target, compiler, SDK, core revision and retained inventories/JUnit/logs. | closed |
| T-10-11 | Spoofing | Scope and durability claims | Medium | Mitigate | Record exact generated topology and process-local acknowledgment; explicitly exclude crash/power-loss recovery, installed route and Playstead runtime integration. | closed |
| T-10-SC | Tampering | Dependency installation | High | Mitigate | No package-manager installation or new dependency was used; any future installation remains subject to the project legitimacy review. | closed |

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| R-10-01 | T-10-05 | Local generated scratch contains non-commercial fixture and snapshot/save data; it is not committed. | Project maintainer decision recorded in Plan 10-01 | 2026-11-17 |

## Security Audit Trail

The final full source-consumer gate passed on the fingerprint above. Main source tests passed 50/50, default-off 1/1, API 8 9/9 and focused fresh-process 10/10, with zero skips. The exact current-source regression set includes all 50 tests from the preceding Phase 9 source route and all four prior focused snapshot tests.

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risks are documented.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-17

## Security Audit 2026-11-17

| Metric | Count |
|---|---|
| Threats found | 12 |
| Closed | 12 |
| Open | 0 |
