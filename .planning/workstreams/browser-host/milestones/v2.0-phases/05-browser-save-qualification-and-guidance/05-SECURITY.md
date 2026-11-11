---
phase: "05"
slug: "browser-save-qualification-and-guidance"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-11-11"
---

# Phase 05 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Browser JavaScript → relocated C consumer | Browser host actions invoke public-consumer operations over CDP. | User-selected media identity and sanitized operation results |
| IndexedDB → browser consumer | Stored media and identity metadata are read before restore and guest advancement. | Same-origin local media bytes and save metadata |
| Same-origin page A → page B | Independent pages observe and contend on a shared IndexedDB identity. | Selected save identity and revision state |
| Browser child → qualification aggregate | Scenario evidence is bound to source, package, browser, and run identity. | Allowlisted result fields, source identity, and timings |
| Consumer → documentation | Public guidance is limited to behavior demonstrated by the accepted route. | Qualified scope and known storage limits |
| Linux workflow → qualification result | The existing job consumes the strict aggregate but does not establish repository protection settings. | Browser reports and workflow status |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-05-01 | Tampering | Restore ordering in `host-saves` | medium | mitigate | Assert matching media import before guest advancement with an independent fixture continuation oracle. | closed |
| T-05-02 | Information Disclosure | Browser scenario evidence | medium | mitigate | Keep media bytes and selected-session digest in page memory; emit only allowlisted sanitized evidence. | closed |
| T-05-03 | Tampering | IndexedDB abort/stale-writer controls | medium | mitigate | Verify abort rollback and in-transaction stale-revision conflict using native browser storage. | closed |
| T-05-04 | Information Disclosure | Browser diagnostic/report surfaces | medium | mitigate | Inject privacy sentinels and reject their appearance outside permitted local identity metadata. | closed |
| T-05-05 | Tampering | Strict aggregate validator | medium | mitigate | Mutate result status, ordering, identity, retry, and timing fields; require validation failure. | closed |
| T-05-06 | Information Disclosure | Consumer save guidance | low | mitigate | Document local identity/storage semantics without promising same-origin privacy or exposing private identity values. | closed |
| T-05-07 | Repudiation | Browser CI evidence | low | mitigate | Record current source identity and timing for the exact canonical route; distinguish workflow execution from administrative enforcement. | closed |
| T-05-SC (Plan 05-01) | Tampering | Dependency installation | low | accept | Plan adds no package installation or dependency. | closed |
| T-05-SC (Plan 05-02) | Tampering | Dependency installation | low | accept | Plan adds no package installation or dependency. | closed |
| T-05-SC (Plan 05-03) | Tampering | Dependency installation | low | accept | Plan adds no package installation or dependency. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-05-01 | T-05-SC (Plan 05-01) | No dependency installation or new dependency is in scope; the plan preserves the existing dependency surface. | Phase plan; verified by security audit | 2026-11-11 |
| AR-05-02 | T-05-SC (Plan 05-02) | No dependency installation or new dependency is in scope; the plan preserves the existing dependency surface. | Phase plan; verified by security audit | 2026-11-11 |
| AR-05-03 | T-05-SC (Plan 05-03) | No dependency installation or new dependency is in scope; the plan preserves the existing dependency surface. | Phase plan; verified by security audit | 2026-11-11 |

*Accepted risks do not resurface in future audit runs.*

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-11 | 10 | 10 | 0 | GSD security auditor; orchestrator recorded accepted risks |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-11
