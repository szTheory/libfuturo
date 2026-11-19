---
phase: "01"
slug: "product-a78-playback-app"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-13"
register_authored_at_plan_time: true
---

# Phase 01 — Security

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Caller file to native host | User-selected local A78 file is read into the trusted in-process core. | Private path and caller-owned bytes |
| Product target to test driver | Test-only seams and launch controls must not enter the product bundle. | Build definitions, selectors, arguments, fixture resources |
| Installed package to relocated host | The consumer must resolve only the selected installed dependencies after relocation. | Package paths, linked artifacts, generated diagnostic |
| Host callbacks to native process | Asynchronous frames, audio, picker results, and shutdown must remain bounded and tied to the current session. | Session identity, generation, attempt, callback resources |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-01-01 | Tampering | Relocated package/source graph | high | mitigate | Relocation removes the original staging path and checks package resolution from the moved prefix. | closed |
| T-01-02 | Information Disclosure | Product entry, picker, diagnostics | high | mitigate | Product-only argument handling, basename-only display, and sanitized external evidence prevent path/content leakage. | closed |
| T-01-03 | Denial of Service | Product launch supervisor | medium | mitigate | Bounded launch/window observation and exact process/window cleanup. | closed |
| T-01-04 | Tampering | Installed package selection | high | mitigate | CMake resolves the installed LibFuturo package without default-path fallback and checks required core targets. | closed |
| T-01-05 | Information Disclosure | Product bundle resources | high | mitigate | Explicit notice allowlist; bundle checks reject missing notices, unexpected content, and diagnostic fixtures. | closed |
| T-01-06 | Denial of Service | Native audio path | medium | mitigate | Fixed-capacity audio buffers; shutdown quiesces callbacks and reconciles ownership. | closed |
| T-01-07 | Tampering | Bounded content reader and picker completion | high | mitigate | Descriptor-based regular-file reads enforce size and identity checks and close resources on failure. | closed |
| T-01-08 | Information Disclosure | Error UI, arguments, diagnostics | high | mitigate | Generic reader errors, basename-only UI, forbidden-argument probes, and leak-marker checks. | closed |
| T-01-09 | Elevation of Privilege | Product/test control surface | high | mitigate | Test definitions and headers remain test-target-only; calibrated checks inspect the actual product binary and compile records. | closed |
| T-01-10 | Denial of Service | Picker/session callbacks | medium | mitigate | Stale picker results and frame/scheduler callbacks are rejected using session, generation, and attempt identity. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*  
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-13 | 10 | 10 | 0 | GSD security auditor |

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risks are documented; none were accepted.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-13

The audit covers the plan-authored mitigation register at ASVS level 1. It does not expand the selected local macOS arm64 scope or claim crash containment for a trusted in-process core.

## Security Audit 2026-11-16

| Metric | Count |
|---|---|
| Threats found | 0 |
| Closed | 10 |
| Open | 0 |
