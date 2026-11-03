---
phase: "05"
slug: "installed-muhtari-session"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity
threats_open: 0
asvs_level: 1
created: "2026-11-02"
updated: "2026-11-02"
---

# Phase 05 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Public source to local build and package | The selected Muhtari source and its exported dependency must match the declared public pin and installed artifacts. | Source identity, package configuration, headers, static archives, notices |
| Host caller to trusted core adapter | Caller content, logical input, and output extents are validated before native work or writes. | Content bytes, input masks, frame requests, caller-owned buffers |
| Core output to installed consumer | Public results and installed artifact identity must match independent expectations. | Metadata, INDEX8 bytes, PCM, progress and result records |
| Example path to host process | The example reads a caller-selected file in the ordinary host process and applies the profile content limit; it is not a sandbox. | Caller-selected path and bounded content bytes |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-05-01 | Tampering | Profile/format metadata | medium | mitigate | Exact public metadata assertions, unchanged raw INDEX8 values, and regression assertions for existing formats. | closed |
| T-05-02 | Tampering | Candidate load/session state | high | mitigate | Adapter clears loaded state only after successful native load; refusal continuation is compared through the public consumer. | closed |
| T-05-03 | Tampering | Native output buffers/input mapping | high | mitigate | Checked extents, bounded scratch, mask validation, explicit port mapping, preflight before input submission, independent output checks and canaries. | closed |
| T-05-04 | Tampering | Source/export/package resolution | high | mitigate | Exact origin/revision/clean-source validation, default-off option, colocated package config, relocation and override controls. | closed |
| T-05-05 | Denial of service | Trusted in-process Muhtari core | high | transfer | The host trusts the linked core; documentation discloses that a core failure can affect its host and claims no containment. Qualification is limited to the executed local fixture and artifacts. | closed |
| T-05-SC | Tampering | Public source dependency | high | mitigate | Exact public dependency origin and revision checks are repeated for the relocated consumer; installed headers, config, archive and notices are identified. | closed |
| T-05-06 | Tampering | Refused replacement load | high | mitigate | Public refusal statuses, preserved prior result, and three independent continuation comparisons cover rejected replacement loads. | closed |
| T-05-07 | Tampering | Output/work/input thresholds | high | mitigate | Valid neighbors, exact rejected boundaries, unchanged buffers, continuation checks, cumulative limit control and production seam exclusion. | closed |
| T-05-08 | Repudiation | Oracle and required result proof | high | mitigate | Ordinary comparator negative control, exact expected failure validation, and required child/stage/hash and incomplete-report controls. | closed |
| T-05-09 | Tampering | Optional package/source selection | high | mitigate | Fresh default-off installed consumer, artifact absence checks, unavailable-profile result and intended source-override rejection. | closed |
| T-05-10 | Repudiation | Example and compatibility claims | medium | mitigate | Owned fixture provenance and digest, example metadata assertions, contract traceability, and explicit qualification limits. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above the configured threshold count toward `threats_open`.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Unregistered Summary Flag

Plan 05-03 reported `host-file-read` for `examples/muhtari/main.c`. The auditor confirmed the example opens only the caller-selected path and checks the advertised profile content limit before allocating and reading. This is ordinary host-process access, not sandboxing; the example and profile documentation disclose that boundary. It is recorded here for traceability and is not an additional accepted risk or a containment claim.

## Accepted Risks Log

No accepted risks. The trusted in-process core is recorded as a transferred responsibility, with host impact disclosed.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-02 | 11 | 11 | 0 | gsd-security-auditor (ASVS L1) |

The audit inspected the phase plans, summaries, source, package controls and installed-consumer tests. The existing canonical local run reported 28/28 CTests and 31/31 required results passing; the audit did not rerun them.

## Sign-Off

- [x] All threats have a disposition (mitigate / transfer)
- [x] Accepted risks documented; none were accepted
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-02

## Security Audit 2026-11-02

| Metric | Count |
|---|---|
| Threats found | 11 |
| Closed | 11 |
| Open | 0 |

This post-fix recheck confirmed both preloaded core targets are rejected by their own colocated archive checks. The canonical evidence was run `libfuturo-relocate.uWLLkb` (28/28 CTests and 31/31 required results); the audit did not rerun tests. The recorded scope remains local macOS 26.6.2 arm64.
