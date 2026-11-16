---
phase: "06"
slug: "cgb-mbc5-battery-save-and-restart"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-15"
---

# Phase 06 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Candidate content to adapter | Header, execution mode, and mapper topology are untrusted before load. | Generated ROM fixture and declared topology |
| Host buffer/record to guest media | Caller ownership and restore ordering must survive malformed data. | Complete save envelope, media identity, extent, generation |
| Temporary save to selected record | Failed replacement must retain the previous complete host record. | Temporary file, durable record, acknowledgment |
| Checkout to relocated package | Installed execution must not resolve checkout/build artifacts. | Installed archive, headers, consumer binaries |
| Logs/reports to accepted qualification | Claims must bind to exact retained artifacts and normal child results. | Source identity, installed package identity, CTest and process evidence |
| Tested artifacts to public support claims | Historical or stale results must not qualify new persistence behavior. | Fingerprint-bound reports and bounded local claim |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-06-01 | Tampering | Adapter replacement/load | high | mitigate | Exact native CGB predicate and candidate metadata are checked before replacement; fixture header/checksum validation is independent. See src/gabbaboy_adapter.c:186,387 and tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c:6. | closed |
| T-06-02 | Spoofing | Media identity/import | high | mitigate | CGB MBC5 has a distinct identity; import validates identity and extent; the complete record profile/configuration/media fields are checked before import. See src/gabbaboy_adapter.c:420,529 and tests/installed-consumer/gabbaboy_session.c:3654. | closed |
| T-06-03 | Tampering | Media/save restore | high | mitigate | Independent full-span oracle, import-before-advance ordering, and distinct writer/restorer process checks. See tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h:17, tests/installed-consumer/gabbaboy_session.c:4078, and cmake/ExpectGabbaBoySaveRestart.cmake:312. | closed |
| T-06-04 | Tampering | Refused replacement | high | mitigate | Refusal cases preserve active guest, outputs, media, and continuation state. See tests/installed-consumer/gabbaboy_session.c:2448,2486,2586,2611. | closed |
| T-06-05 | Tampering | Host save envelope | high | mitigate | Bounded read and complete envelope validation precede import; hostile mutation matrix requires zero imports and preserves prior record/ack. See tests/installed-consumer/gabbaboy_session.c:3695,3897,4273,4380. | closed |
| T-06-06 | Denial of service | Save replacement/recovery | medium | mitigate | Failed prefix write removes its stage and preserves the previous envelope/ack; a fresh process verifies recovery. See tests/installed-consumer/gabbaboy_session.c:3800,4185 and cmake/ExpectGabbaBoySaveRestart.cmake:353. | closed |
| T-06-07 | Repudiation | Oracle and process evidence | medium | mitigate | Negative oracle and helper failures require ordinary failure results; process and JUnit acceptance checks reject abnormal execution. See cmake/ExpectGabbaBoySaveRestart.cmake:156,178 and cmake/ValidateGabbaBoyResults.cmake:979,1077. | closed |
| T-06-08 | Elevation of privilege | Relocated consumer isolation | high | mitigate | Per-process read/write deny probes run the installed consumer without checkout/build access; final report and parent-access control passed. See tests/installed-consumer/relocate-gabbaboy.sh:143,170,558; build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report; build/check/verification-identity.txt:15. | closed |
| T-06-09 | Spoofing | Source/package identity | high | mitigate | Validator checks exact commit, fingerprint, core, target, artifact digests, and paired identities. See cmake/ValidateGabbaBoyResults.cmake:713,842,969,1140,1179. | closed |
| T-06-10 | Repudiation | Required evidence inventory | high | mitigate | Required source/installed inventories, JUnit registration, attributed markers, process identities, and hostile report controls are enforced. See cmake/ValidateGabbaBoyResults.cmake:593,655,1077 and tests/gabbaboy_result_controls.cmake:1183. | closed |
| T-06-11 | Spoofing | Qualification/support record | high | mitigate | Support scope is limited to generated local macOS arm64 fixtures; exact current source/installed reports and hashes are recorded in 06-QUALIFICATION.md. | closed |
| T-06-12 | Tampering | Source fingerprint binding | high | mitigate | Build inputs are hashed; canonical and relocation routes capture and recheck identity. The independently recomputed fingerprint matches both final reports. See scripts/source-worktree-fingerprint.sh:58, scripts/check.sh:39,865 and tests/installed-consumer/relocate-gabbaboy.sh:113,450. | closed |
| T-06-13 | Denial of service | Qualification route | medium | mitigate | Cheap object preflight precedes the linked journey; native stages have time bounds and process-tree cleanup; CGB tests have bounded timeouts. See scripts/check-gabbaboy-cgb-mbc5-preflight.sh:82, scripts/check.sh:106, cmake/ExpectGabbaBoySaveRestart.cmake:292, and CMakeLists.txt:977. | closed |
| T-06-SC | Tampering | Pinned package source | high | mitigate | Public origin, exact revision, version, source cleanliness, and installed source identity remain pinned; no package or pin was added. See cmake/GabbaBoyProbe.cmake:3,7,47 and tests/installed-consumer/relocate-gabbaboy.sh:106. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above the workflow block threshold count toward threats_open.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-15 | 14 | 14 | 0 | gsd-security-auditor, ASVS Level 1 |

## Security Audit

**Verdict:** SECURED  
**Threats:** 14/14 closed; threats_open: 0  
**Unregistered flags:** None.

The read-only audit verified each declared Phase 06 mitigation against implementation and final evidence. The current source and installed reports, canonical process facts, required-results inventory, and API 8 reports match fingerprint sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932.

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] threats_open: 0 confirmed
- [x] status: verified set in frontmatter

**Approval:** verified 2026-11-15
