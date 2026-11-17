---
phase: "09"
slug: "qualified-dmg-mbc1-snapshot-contract"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-16"
---

# Phase 09 — Security

> Threat mitigation check for the selected in-process DMG MBC1 snapshot route.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Host spans to public snapshot API | Caller-owned pointers and arbitrary snapshot bytes enter trusted linked native code. | Snapshot input/output spans and capacities |
| LibFuturo wrapper to pinned native codec | Wrapper identity and continuation must validate before native mutation; the native decoder validates its complete body before application. | Validated envelope, opaque native payload, continuation fields |
| Test subprocess to acceptance harness | Test failures count only when their exit class, diagnostic, membership, and identity match the intended control. | Process status, CTest inventory, JUnit and source fingerprint |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-09-01 | Tampering | GabbaBoy snapshot wrapper | high | mitigate | Enforce canonical header, exact identity and bounds, then validate the whole-envelope checksum before native restore; see `src/gabbaboy_adapter.c` snapshot validation and checksum paths. | closed |
| T-09-02 | Tampering | Native/adapter commit boundary | high | mitigate | Validate continuation on a scratch core, load transactionally, and publish continuation only after native acceptance; see `src/gabbaboy_adapter.c` candidate restore and final commit paths. | closed |
| T-09-03 | Information disclosure | Caller capture span | medium | mitigate | Serialize explicit fields with reserved zeros and write exactly the declared extent; do not serialize C structs or pointers. See `snapshot_write_identity`, the explicit header writes, and `lf_gabbaboy_capture_snapshot` in `src/gabbaboy_adapter.c`. | closed |
| T-09-04 | Tampering | Wrapper/native refusal boundary | high | mitigate | Checksum-repaired identity and native-domain refusal vectors assert exact public statuses and preserve receiver state, continuation, outputs, media, and generation; see `tests/installed-consumer/gabbaboy_session.c` and the focused CTest inventory. | closed |
| T-09-05 | Denial of service | Snapshot extent preflight | high | mitigate | Reject over-limit input before reading its body and check encoded sizes/conversions before access; see `LF_GABBABOY_MAX_SNAPSHOT_BYTES` and `lf_gabbaboy_restore_snapshot` in `src/gabbaboy_adapter.c`. | closed |
| T-09-06 | Repudiation | Negative-control harness | medium | mitigate | Require the ordinary expected exit and exact diagnostic after reaching the intended phase; see `cmake/ExpectGabbaBoySnapshotFailure.cmake` and `gabbaboy_source_snapshot_oracle_controls`. | closed |
| T-09-07 | Tampering | Source-only gate | high | mitigate | Bind builds and results to a source fingerprint, generated test inventory, exact CTest/JUnit membership, and zero-skip checks; see `scripts/check-gabbaboy-snapshot.sh`. | closed |
| T-09-08 | Repudiation | Qualification record | medium | mitigate | Record source, build and fixture identities, pass/fail/unrun status, and the deferred Phase 10/11 boundaries in `09-QUALIFICATION.md`. | closed |
| T-09-09 | Denial of service | Local subprocesses | medium | mitigate | Use bounded stages, per-test timeouts, first-failure reporting, and existing process-tree cleanup; see `scripts/check-gabbaboy-snapshot.sh` and `scripts/process-tree-cleanup.sh`. | closed |
| T-09-SC | Tampering | Package-manager installs | high | accept | The phase adds no package-manager installs or dependencies and reuses pinned GabbaBoy plus repository-owned checksum/test helpers. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-09-01 | T-09-SC | No new package-manager dependency is introduced; the plan explicitly accepts this bounded dependency and provenance risk. | Phase plan, within maintainer-approved scope | 2026-11-16 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-16 | 10 | 10 | 0 | Phase verification |

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risk is documented in the Accepted Risks Log.
- [x] `threats_open: 0` confirmed; no blocking threats remain.
- [x] `status: verified` set in frontmatter.

**Approval:** Verified 2026-11-16.
