---
phase: 03-a78-console-select
slug: a78-console-select
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-19"
---

# Phase 03 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Build configuration to pinned core | CMake selects the released Muhtari source used by the probe, SDK and host. | Core identity, source revision and generated build inputs |
| SDK consumer to API 7 adapter | An installed caller submits logical input to the profile-aware public API. | Input masks, profile/configuration IDs and guest input state |
| Installed consumer to evidence validator | A relocated consumer reports generated guest observations through bounded child output. | Exit status, marker text, artifact identities and evidence report |
| AppKit menu to serialized session | Main-thread validation and action dispatch can overlap pause, stop or session replacement. | One pending Select pulse and session readiness |
| Test seam to product binary | Test-only injection exists in the installed host test target. | Test inputs and generated fixture data |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-03-01 | Spoofing | `check_muhtari_select_probe` | medium | mitigate | Existing CMake source-origin, API and exact-pin checks gate the direct probe; both negative controls require ordinary interval-specific mismatch diagnostics. See `03-SELECT-GATE.md`. | closed |
| T-03-02 | Tampering | Generated fixture and comparator | medium | mitigate | Fixture content is project-generated; expected pixels are independent literals; complete bounded frames are compared and wrong assertion/release controls fail. | closed |
| T-03-03 | Tampering | `lf_muhtari_set_input` | medium | mitigate | Profile/configuration-aware masks reject unsupported bits before pending input changes; consumer and profile tests verify valid input survives refusal. | closed |
| T-03-04 | Spoofing | Installed consumer result | medium | mitigate | The moved consumer's exact Select marker is bound to the installed executable and validated artifacts; required-result controls reject missing Select evidence. | closed |
| T-03-05 | Tampering | Menu dispatch and serialized session | medium | mitigate | Readiness and capability are rechecked when queueing under session synchronization; the pending flag is consumed only after successful guest progress. Native and session checks cover pause, coalescing, non-progress and replacement. | closed |
| T-03-06 | Denial of service | Stop/drain and test hooks | medium | mitigate | One pending flag is cleared on terminal stop or replacement; the test seam is confined to test targets and bounded process cleanup checks pass. | closed |
| T-03-07 | Tampering | Existing API 8 NTSC/PAL input | medium | mitigate | API 8 NTSC and PAL omit Select, refuse it on loaded instances and preserve prior valid input. | closed |
| T-03-08 | Spoofing | SDK profile guidance | low | mitigate | Documentation and executable example masks are checked against the public SDK contract and selected profile behavior. | closed |
| T-03-SC | Tampering | Existing build dependencies | low | mitigate | Existing released dependency pins and package checks are reused; no production dependency was added. This shared threat appears in multiple plan threat models and is recorded once. | closed |

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-19 | 9 | 9 | 0 | Codex (ASVS L1 evidence check) |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-19

The plan-authored register contained no threats at or above the configured `high` blocking threshold. With ASVS level 1, the workflow's short-circuit rule was followed; current phase verification and passing canonical, focused consumer, and native host evidence support these closure statuses.
