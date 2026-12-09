---
phase: "02"
slug: "companion-packaging-and-installed-qualification"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-19"
---

# Phase 2 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Product configuration → built app identity | Target/profile selection determines PAL versus API 7 product identity. | Build settings and bundle metadata |
| Build/test inputs → distributable bundle | Test fixtures and generated outputs must not become bundled game content. | Notices, generated diagnostics, bundle resources |
| Product behavior → user claim | Published capability statements must match the implemented PAL support. | Product documentation and help text |
| Cached install → moved prefix | Relocation staging must not mutate the source package or rely on its original paths. | Installed CMake metadata, headers, archives |
| CMake package lookup → product link | The consumer must link only the moved package, without ambient fallback. | Package configs, include paths, imported archives |
| App supervisor → launched process | Smoke checks must bound launch and terminate the exact app instance. | Process identity and exit status |
| GitHub event/ref → checked-out source | Workflow evidence must identify the source, ref, and workflow that ran. | Runner-provided SHA, ref, workflow ref |
| Test failure → workflow result | Qualification failures must propagate as a failed job. | Test exit status |
| CI token → repository actions | The native job must have only read access and no release authority. | Repository token permissions |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-02-01 | Spoofing | PAL/API 7 bundle identity | medium | mitigate | Separate target identity and bundle-boundary checks verify API/profile identity for both products. | closed |
| T-02-02 | Information disclosure | PAL bundle inventory | high | mitigate | Boundary checks require all notices and reject fixture/game payloads and test-only contamination with negative controls. | closed |
| T-02-03 | Tampering | User-facing support claims | medium | mitigate | PAL and API 7 documentation contract checks validate supported controls and capability statements. | closed |
| T-02-04 | Tampering | Moved package staging | high | mitigate | Relocation uses a unique ignored build-tree path, preserves the cached source prefix, and validates resolved package locations. | closed |
| T-02-05 | Spoofing | CMake package lookup | high | mitigate | The moved consumer disables registry/environment fallbacks, asserts imported archive/include paths under the moved prefix, and rejects original-prefix references. | closed |
| T-02-06 | Information disclosure | Fixture and product bundle | medium | mitigate | Fixtures remain generated in ignored scratch; bundle inventory is checked for content-free output; successful scratch is removed. | closed |
| T-02-07 | Denial of service | Native smoke supervisor | medium | mitigate | Launch and termination checks are bounded and verify termination of the exact app instance. | closed |
| T-02-08 | Spoofing | Tested source/ref/workflow identity | high | mitigate | Workflow requires and logs runner SHA/ref/workflow-ref values, preserves pinned checkout and read-only permissions, and hosted dispatch remains deferred pending identity mapping. | closed |
| T-02-09 | Tampering | Native qualification workflow | high | mitigate | Exact workflow contract plus mutation tests reject removed/masked PAL checks, incorrect source identity, and permission drift. | closed |
| T-02-10 | Repudiation | API 8 and PAL test results | medium | mitigate | Workflow and local evidence distinguish canonical API 8 checks from cached-package PAL checks and record their source identity limits. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward `threats_open`.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Accepted Risks Log

No accepted risks.

The canonical API 8 source qualification and hosted workflow were not run. Their absence is recorded as a deferred qualification gate in `02-VALIDATION.md`; local moved-package checks do not establish canonical source identity. This phase adds no release authority, sandbox, or claim of process isolation.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-19 | 10 | 10 | 0 | OpenGSD phase security gate |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-19. Mitigations are present at the configured ASVS level 1 depth; no high or critical open threat remains.
