---
phase: "04"
slug: gabbaboy-dmg-consumer-qualification
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-19"
---

# Phase 04 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Public origins to local build | CMake acquires the pinned upstream source and links trusted core archives into the test consumer. | Source revision, archive bytes, and build configuration |
| Moved package to independent consumer | A downstream consumer builds and runs with checkout, source build, and original stage reads denied. | Installed SDK package and generated DMG fixture |
| Generated evidence to phase status | Reports and artifacts can be stale, mismatched, substituted, or missing. | Source identity, fixture, package, binaries, test results, and hashes |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-04-01 | T | Source and fixture identities | high | mitigate | The qualification records the pinned origin/revision, LibFuturo commit and effective fingerprint, plus an independent fixture header/digest check. The final revalidation retained the same source fingerprint. See `04-QUALIFICATION.md` and `evidence/qualification-manifest.json`. | closed |
| T-04-02 | E | SDK resolution and downstream paths | high | mitigate | The relocated consumer disables registry fallback, resolves the moved package, and records successful outside reads plus denied child reads for checkout, build, and original stage. See the retained installed-route report referenced by the manifest. | closed |
| T-04-03 | R/T | Consumer results and artifact custody | high | mitigate | The manifest checks unique safe artifact paths and SHA-256 values; focused negative controls reject wrong or missing evidence. The retained installed result includes exact inventory, JUnit, process facts, package artifacts, and consumer binary hashes. | closed |
| T-04-04 | D | Native build or test interruption | medium | mitigate | The first interrupted relocation attempt and diagnostics were retained. The same source and fixture were used for the bounded retry; process exit, timeout state, inventories, logs, and JUnit were captured before the gate passed. | closed |
| T-04-SC | T | Additional package managers | low | accept | The plan adds no npm, pip, Cargo, or other package-manager install; it uses the declared CMake/Git inputs and installed toolchain only. This low-severity plan disposition is retained as an accepted risk. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-04-SC | T-04-SC | No additional package manager is introduced by this phase; its declared CMake/Git acquisition path remains in scope. | Phase plan disposition | 2026-11-19 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-19 | 5 | 5 | 0 | GSD secure-phase, ASVS L1 evidence review |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-19
