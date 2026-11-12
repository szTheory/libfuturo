---
phase: "07"
slug: "pal-browser-qualification-and-guidance"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-12"
---

# Phase 7 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Consumer identity → scenario report | Runtime-selected profile/configuration evidence is validated against the installed consumer's declared set. | Public profile/configuration IDs and safe boolean observations. |
| IndexedDB row → host restore and user choice | A historical save is validated against its exact old identity, refused by the current build, and preserved until explicit user choice. | Private save bytes and selected-content identity stay in page memory; only sanitized observations leave the browser. |
| Browser execution → qualification record | The route binds the clean source and served artifacts to the pinned browser and generated fixture. | Source/build hashes and reviewed result fields; no content digest, filename, save payload, or raw bytes. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-07-01 | Spoofing | Runtime-selected profile evidence | high | mitigate | Record the initial active profile/configuration and every selector transition across documents at the public consumer boundary; require the exact single-profile sequence and mutation-test away-and-back drift. See `tests/browser/cdp.mjs` and `tests/browser/qualification.mjs`. | closed |
| T-07-02 | Information disclosure | Qualification projection | medium | mitigate | Project only reviewed profile-pair fields and booleans; mutation tests reject private or widened report fields. See `tests/browser/qualification.mjs` and `tests/browser/qualification.test.mjs`. | closed |
| T-07-03 | Tampering | Historical save refusal | high | mitigate | Prove the row is valid under its historical identity, differs only in exact build identity, and is refused before native import or replacement while the complete row remains in page memory. See `tests/browser/cdp.mjs` and `tests/web-consumer/consumer-host.js`. | closed |
| T-07-04 | Tampering | No-save and selected deletion transitions | high | mitigate | Require trusted positive no-save play without import, replacement, or acknowledgment; confirm revision-aware deletion of only the selected row; restore the new current-build save before advancing. See `tests/browser/cdp.mjs` and `tests/web-consumer/battery-saves.js`. | closed |
| T-07-05 | Information disclosure | Save compatibility diagnostics | high | mitigate | Keep row comparisons private and report only required safe observations; scan reports, requests, URLs, logs, and telemetry for private sentinels. See `tests/browser/cdp.mjs` and `tests/browser/qualification.mjs`. | closed |
| T-07-06 | Spoofing | Source and served-artifact binding | high | mitigate | Run the canonical route from clean exact committed source, validate source/build/fixture/browser identity, and require source-bound hashes for all four served assets (battery helper, host controller, consumer JavaScript and Wasm) in every child and aggregate report. See `scripts/check-browser-package.sh`, `tests/browser/cdp.mjs` and `tests/browser/qualification.mjs`. | closed |
| T-07-07 | Repudiation | Guidance and evidence | medium | mitigate | Source-bound documentation mutations cover exact compatibility choices and evidence limits; final evidence identifies the tested source and keeps hosted status pending. See `tests/browser/browser-docs-contract.test.mjs` and `evidence/07-final-route.md`. | closed |
| T-07-08 | Information disclosure | Persisted qualification evidence | high | mitigate | Require privacy observations and persist only sanitized outcomes and artifact references; keep raw identities and payload out of tracked evidence. See `tests/browser/qualification.mjs` and `evidence/07-final-route.md`. | closed |
| T-07-SC | Tampering | Dependency and CI surface | high | mitigate | Reuse the pinned toolchain/browser and existing single Linux job; no dependency, workflow, or pin changes were made. See `scripts/check-browser-package.sh` and `.github/workflows/browser.yml`. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above the configured threshold count toward `threats_open`.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-12 | 9 | 9 | 0 | gsd-security-auditor; orchestrator recorded the result |
| 2026-11-12 | 3 | 3 | 0 | gsd-security-auditor; targeted post-fix audit |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-12
