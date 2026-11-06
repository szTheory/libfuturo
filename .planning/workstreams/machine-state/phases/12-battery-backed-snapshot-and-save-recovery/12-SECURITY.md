---
phase: "12"
slug: "battery-backed-snapshot-and-save-recovery"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-05"
---

# Phase 12 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Consumer to native snapshot adapter | Caller-owned extents cross into an in-process trusted core; failures do not provide crash isolation. | Snapshot envelope and native state bytes |
| Guest media to host selected save | Host staging, readback, atomic replacement, and acknowledgment determine which bytes are durable. | Battery-backed media bytes and save revision identity |
| Child process/report to required-result aggregator | Missing or misleading output must not become a passing qualification result. | Exact route identities, child outcomes, markers, and hashes |
| Installed package to relocated consumer | Qualification must use moved artifacts without source or build fallback. | Installed archives, executable, and generated fixture |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-12-01 | Tampering | Snapshot envelope and restore | high | mitigate | Exact framing, bounds, identity preflight, and native-before-publication behavior are covered by source and installed battery tests. | closed |
| T-12-02 | Tampering | Host save replacement | high | mitigate | Prefix-write failure preserves the prior file and acknowledgment; successful replacement is reopened and verified. | closed |
| T-12-03 | Repudiation | Guest media generation | medium | mitigate | Changed and identical restore effects are asserted separately from copied payload and host acknowledgment. | closed |
| T-12-04 | Tampering | Battery snapshot refusal | high | mitigate | Refusal cases compare literal continuation, full media/generation, selected save, and acknowledgment. | closed |
| T-12-05 | Tampering | Unqualified battery snapshot route | high | mitigate | Exact generated fixture and pinned build ID are required before snapshot access; alternate MMC1/MMC3 routes return `LF_UNSUPPORTED` before mutation. | closed |
| T-12-06 | Repudiation | Independent battery oracle | medium | mitigate | Wrong-oracle controls fail at the intended consumer assertions, not during setup. | closed |
| T-12-07 | Repudiation | Public contract and profile | medium | mitigate | Contract traceability connects generation, readback-before-acknowledgment, and same-session limits to consumer evidence. | closed |
| T-12-08 | Information disclosure | Fixture and oracle documentation | low | mitigate | Documentation tracks project-authored sources and literals; no raw save, commercial ROM, or private output is tracked. | closed |
| T-12-09 | Spoofing | Installed battery result | high | mitigate | Source/core/profile/configuration/fixture identity, moved archive/executable hashes, and isolation evidence are required. | closed |
| T-12-10 | Repudiation | Required-result validator | high | mitigate | Missing, duplicate, mismatched, false, failed, skipped, and cancelled evidence controls reject qualification. | closed |
| T-12-11 | Denial of service | Installed battery children | medium | mitigate | The isolated runner and CTest children have bounds, timeouts, attributable cleanup, and explicit failure/cancellation outcomes. | closed |
| T-12-SC | Tampering | Dependency and scope controls | high | mitigate | Existing pinned dependencies and the in-process trust model are retained; external operations and stopped campaigns remain untouched. | closed |

The canonical evidence and implementation references are recorded in [12-04-SUMMARY.md](12-04-SUMMARY.md), [12-VALIDATION.md](12-VALIDATION.md), and [the required-result identity](../../../../../build/check/verification-identity.txt).

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-05 | 12 | 12 | 0 | Codex (ASVS 1, plan-authored threat register) |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-05
