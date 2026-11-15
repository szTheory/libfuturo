---
phase: "05"
slug: "cgb-profile-current-baseline-requalification"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-15"
---

# Phase 05 — Security

> Threat review for the CGB profile and its current-source/relocated-installed qualification.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Host consumer to in-process adapter | Consumer-controlled content, profile/configuration identifiers, and output spans enter native code. | ROM bytes, IDs, caller-owned video/audio buffers |
| Adapter to core and caller buffers | The adapter validates selected profile metadata and extents before core mutation or publishing output. | Cartridge metadata, frame data, audio samples |
| Relocated consumer to checkout/build | The downstream process must run from staged artifacts without reading or writing the live checkout/build tree. | Filesystem access by the process and its children |
| Report producer to canonical validator | Route evidence is untrusted until the expected fields, identities, and required rows validate. | Source and installed route reports |
| Optional package configuration | GabbaBoy remains opt-in and default-off. | Build option and selected profile |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-05-01 | Tampering | ROM selection and replacement | high | mitigate | `src/gabbaboy_adapter.c` validates configuration, size, and probed ROM metadata before loading; source refusal tests cover rejected replacement preservation. | closed |
| T-05-02 | Tampering | RGB24/audio spans and arithmetic | high | mitigate | `checked_video_extent` and run validation reject undersized strides, overflow, and insufficient capacities before advancing the core; CGB boundary tests cover rejection. | closed |
| T-05-03 | Information Disclosure | Relocated installed consumer reads | medium | mitigate | Per-process sandbox denies checkout/build reads; the successful MBC5 preflight records both denials. | closed |
| T-05-04 | Tampering | Relocated installed consumer writes | high | mitigate | The same sandbox denies checkout/build writes; the installed route runs under that profile and validates isolation evidence. | closed |
| T-05-05 | Elevation of Privilege | Optional GabbaBoy package/configuration | medium | mitigate | `LIBFUTURO_ENABLE_GABBABOY` defaults to `OFF`; the current canonical route verifies the opt-in and compatibility controls. | closed |
| T-05-06 | Repudiation | Support record and qualification evidence | medium | mitigate | The canonical validator checks exact source/package/report identities and rejects missing, failed, or mismatched route evidence. | closed |
| T-05-07 | Repudiation | Plan 05-04 qualification record | medium | mitigate | Plan 05-04 and Plan 05-05 keep their preflight/canonical outcomes, identities, commands, and failures/pass in separate qualification records. | closed |
| T-05-08 | Information Disclosure | Relocated consumer sandbox | high | mitigate | The canonical route was gated on the host-permitted preflight's exact sandbox-launch and checkout/build-denial marker. | closed |
| T-05-09 | Tampering | Canonical source report writer | medium | mitigate | `scripts/check.sh` writes the MBC5 marker with a newline; `tests/gabbaboy_result_controls.cmake` asserts the exact producer spelling before qualification. | closed |
| T-05-10 | Information Disclosure | Relocated installed consumer | high | mitigate | The successful preflight proves checkout/build read denial before the single canonical route; the sandbox profile also denies writes. | closed |
| T-05-11 | Repudiation | Public support record qualification link | medium | mitigate | The passing qualification record is tracked in `HEAD`; `cmake/CheckContract.cmake` requires the expected file and complete Markdown destination. | closed |
| T-05-SC | Tampering | Package-manager installation | high | mitigate | No npm/pip/cargo package installation or dependency change was introduced; the phase reused the existing pinned core source. | closed |

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-15 | 12 | 12 | 0 | Phase verification, ASVS L1 evidence review |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-15 — declared mitigations are present in the implementation and the route evidence; scope remains generated fixtures, the pinned software model, and local macOS arm64.

## Security Audit 2026-11-15

| Metric | Count |
|---|---|
| Threats found | 12 |
| Closed | 12 |
| Open | 0 |
