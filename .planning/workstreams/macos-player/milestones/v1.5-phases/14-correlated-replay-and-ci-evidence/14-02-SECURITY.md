---
phase: "14"
slug: correlated-replay-and-ci-evidence
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-08"
---

# Phase 14 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Replay scratch to local retained bundle | Failure data is copied from one generated replay into a private local diagnostic directory. | Validated report, selected PNG frames, and compact redacted logs; no ROM or save bytes. |
| Native workflow to artifact storage | GitHub Actions receives only the exact validated replay diagnostics directory after that replay step fails. | Bounded allowlisted diagnostic files; artifact expires after three days. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-14-03 | Tampering | Failure bundle and replay status | high | mitigate | `replay_evidence.py` revalidates report schema, run identity, selected frame digests, exact entry allowlist, and status before publication. Atomic no-replace publication prevents overwriting an existing bundle. Unit and integration controls confirm wrong checkpoints remain failed. | closed |
| T-14-04 | Information Disclosure | Native CI artifact | high | mitigate | Bundle validation permits only the report, report-selected frames, and sanitized bounded logs. The workflow uploads the exact replay-step diagnostics output only when both the workflow and replay step fail; upload uses the existing pinned action with three-day retention. | closed |
| T-14-05 | Denial of Service | Event, frame, and log collector | medium | mitigate | The contract caps replay duration at 15 seconds, events at 2,048, frame pairs at three, image dimensions at 1,024 pixels, each image at 2 MiB, each diagnostic log at 128 KiB, and the total evidence bundle at 16 MiB. Incomplete captures over the duration bound are trimmed to the in-limit event prefix, and only frame records linked to retained frame events are published. | closed |
| T-14-SC | Tampering | Dependency acquisition | high | mitigate | No package or logging dependency was added. The standard-library workflow checker validates the existing upload action SHA; the workflow preflight runs the checker before native setup. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

## Accepted Risks Log

No accepted risks.

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-08 | 4 | 4 | 0 | Codex, ASVS Level 1 |
| 2026-12-08 | 4 | 4 | 0 | Claude Code, revalidated after duration-overrun trim and advance-lifecycle review fixes |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-08
