---
phase: "01"
slug: "executable-synthetic-session"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-01"
---

# Phase 01 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Native host ↔ SDK/core | The selected core is trusted in-process code; the C host supplies handles and bounded input/output records. | Input records, video/audio buffers, instance ownership |
| SDK/core → host memory | Output capacity and arithmetic are checked; outputs are caller-owned and no host output pointer is retained. | Bounded video/audio bytes and copied in-memory media |
| Public dependency → local build | The selected upstream source is pinned to a public commit and its license is retained; no package manager install is used. | Pinned source and build inputs |
| Reviewed checkout → public repository | Only the approved source-only tree was published, without local planning, credentials, or imported history. | Public source, license, and user-facing documentation |
| Maintainer account → hosted runner | Authenticated owner, destination, account controls, public visibility, and the one-run authorization were checked before activation. | Manual workflow dispatch and bounded CI usage |
| Hosted result → acceptance | The result is accepted only when run identity, branch, commit, runner, executed steps, and required test outcomes match the reviewed source. | Workflow status and test logs |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-01-01 | Tampering | `lf_advance` records and extents | high | mitigate | Exact record sizes, checked arithmetic, and capacity preflight are exercised by public consumer and boundary tests; see `01-VALIDATION.md`. | closed |
| T-01-02 | Information disclosure | Output/media lifetimes | high | mitigate | Outputs are caller-owned and media bytes copied; session and lifecycle tests cover ownership and lifetime. | closed |
| T-01-03 | Denial of service | Trusted in-process core | low | accept | Accepted D-04 trust model: valid-call errors do not provide crash containment; untrusted loading and concurrency are not claimed. | closed |
| T-01-SC | Tampering | Dependency/source/action acquisition | high | mitigate | Exact public Nesturbator commit and license are checked; immutable official checkout action is used; no package-manager install or unreviewed registry dependency was introduced. This shared threat is repeated across plan registers and listed once here. | closed |
| T-01-04 | Tampering | FetchContent source | high | mitigate | The build verifies the public origin and exact full commit, inspects the license, and rejects moving or sibling overrides. | closed |
| T-01-05 | Denial of service | Embedded upstream build | high | mitigate | Only the intended static library and lifecycle probe are built, with bounded source acquisition/configure/build steps. | closed |
| T-01-06 | Information disclosure | Future save-span seam | medium | mitigate | The seam documentation describes invalidation and host-copy requirements; this phase exposes no core-owned persistent-save pointer. | closed |
| T-01-07 | Tampering | `lf_advance` output arithmetic | high | mitigate | Boundary checks cover exact/short extents, overflow, stride/sample limits, canaries, state preservation, and no-progress behavior. | closed |
| T-01-08 | Denial of service | Partial creation/destruction | high | mitigate | A fail-second test allocator checks cleanup and ownership; the canonical suite completed without sanitizer diagnostics. | closed |
| T-01-09 | Repudiation | Oracle control verdict | medium | mitigate | The canonical check requires normal success and the named expected-mismatch result; crash, timeout, or setup failure is not accepted as the control. | closed |
| T-01-10 | Elevation of privilege | Actions checkout/job | high | mitigate | The workflow uses read-only contents permission, an immutable official checkout action, `persist-credentials: false`, and no secrets or write/release job. | closed |
| T-01-11 | Denial of service | Hosted cost/activation | high | mitigate | The workflow is manual-only and activation-gated; actual account controls were checked and only the approved bounded public run was dispatched. | closed |
| T-01-12 | Repudiation | Local/CI evidence | medium | mitigate | Local and CI use the canonical command; workflow checks enforce required test names and negative controls; runner/toolchain and hosted status are recorded. | closed |
| T-01-13 | Information disclosure | Public repository upload | high | mitigate | The exact source-only package and license were reviewed and approved; privacy scans passed; no prior repository history or internal planning was uploaded. | closed |
| T-01-14 | Elevation of privilege | GitHub destination/activation | high | mitigate | Authenticated owner and repository absence were verified before creation; activation followed public visibility/source verification and the explicit one-run approval. | closed |
| T-01-15 | Repudiation | Hosted acceptance result | high | mitigate | The single result is bound to `workflow_dispatch`, `main`, reviewed commit `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`, macOS arm64, and all five executed required tests. | closed |

*Status: open · closed · open below the high threshold (non-blocking).*  
*Only open threats at or above the configured high threshold count toward `threats_open`.*

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---|---|---|---|---|
| AR-01 | T-01-03 | A trusted in-process core can crash or corrupt its host; isolation and crash containment are deferred and are not implied by error handling. | Maintainer, D-04 | 2026-10-31 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-01 | 16 unique threats | 16 | 0 | GSD phase executor, ASVS level 1 |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer).
- [x] Accepted risks documented in Accepted Risks Log.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-01

## Security Audit 2026-11-01

| Metric | Count |
|---|---|
| Threats found | 0 |
| Closed | 16 |
| Open | 0 |

## Current-source recheck — 2026-11-01

The plan-authored register remains closed at ASVS level 1. Current source still validates output bounds before mutation, preserves caller ownership, verifies the dependency before adding it, and guards the manual-only workflow. The refreshed code review strengthened trigger scanning against escaped/merge syntax and clarified disjoint output spans. The fresh canonical route passed its calibrated controls, lifecycle/boundary checks, and all required route results (`evidence/refresh-check.log`). Historical hosted/publication evidence and the accepted in-process trust risk retain their original scope; no authority was renewed.

## Current-source recheck — 2026-11-01

The exact-source route at `e23ed6f7b078fc1b0bb104390b115bea78bfd4bb` passed
all 20 CTests and both required installed-consumer checks on the selected local
macOS arm64 profile. The records in
`../02-real-core-session-and-defined-failures/evidence/verify-2026-11-01/`
include the Phase 1 boundary and negative-control checks. The added per-load
media-generation baseline rejects a decreasing core counter before any caller
buffer is copied. No new trust boundary or accepted risk was introduced;
`threats_open` remains zero. Hosted, hardware, and other-target status remains
unchanged.

## Security Audit 2026-11-02

| Metric | Count |
|---|---|
| Threats found | 15 |
| Closed | 15 |
| Open | 0 |
