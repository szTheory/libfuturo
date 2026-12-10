---
phase: "13"
slug: "deterministic-nes-replay"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-08"
---

# Phase 13 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Scenario input to replay coordinator | A supplied descriptor is read before any native replay work and converted to one bounded canonical scenario snapshot. | Profile ID, generated fixture identity, bounded guest advances, button masks, and fixture-owned expected output facts. No content path or ROM bytes. |
| Relocated consumer to package verifier | Primitive arguments and one allowlisted JSON result cross between the moved-prefix executable and verifier. | Fresh run ID, scenario and fixture digests, profile/build identity, and observed checkpoint facts. Checkout/build paths remain denied. |
| Native app to replay report | The installed test app emits replay observations and shutdown evidence for one private run context. | Fresh run ID, scenario digest, profile/build, selected checkpoint facts, executable digest, and confirmed termination. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-13-01 | Spoofing | App evidence | high | mitigate | Require a fresh app run ID, canonical scenario digest, exact profile/build, test-app executable digest, observed checkpoints, and confirmed supervisor termination before report pass. Verified by `replay_evidence.py`, `LFHostApplication.m`, the native smoke supervisor, and repeated integration runs. | closed |
| T-13-02 | Tampering | Report creation | medium | mitigate | Validate report destinations, reject symlinks and duplicate JSON keys, bound report reads, and publish with exclusive creation. Covered by report contract tests. | closed |
| T-13-03 | Information disclosure | Local replay report | medium | mitigate | Project only allowlisted generated-fixture observations. Do not include ROM/save bytes, caller paths, or arbitrary native logs in reports; keep temporary evidence private and remove successful-run scratch. | closed |
| T-13-04 | Tampering | Scenario descriptor and both launch paths | high | mitigate | Reject unknown fields, duplicate keys, unsupported profile/fixture, noninteger or out-of-range fields, then bind both boundary contexts to one canonical scenario digest and separate run IDs. The app independently validates JSON number types. | closed |
| T-13-05 | Denial of service | Definition and checkpoint processing | medium | mitigate | Cap scenario input at 16 KiB, steps at 1–16, advances at 1–120, and consumer arguments at fixed bounds; reject oversized numbers and malformed checkpoint containers before conversion or launch. | closed |
| T-13-06 | Spoofing | Relocated result | high | mitigate | Preserve package receipt and profile verification, moved-prefix path denials, explicit replay-stage success, actual consumer observations, and app skip on consumer failure. Wrong-output integration proves failure at the mismatched checkpoint. | closed |
| T-13-SC | Tampering | Dependencies | low | accept | Phase 13 installs no new dependency. Existing exact provider release archive and receipt qualification remains required. This shared low-risk disposition is recorded by both plan threat models. | closed |

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-13-SC | T-13-SC | No dependency was added; the existing exact release and receipt checks remain the supply-chain control for this phase. | Phase 13 approved plan | 2026-12-08 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-08 | 7 | 7 | 0 | Codex |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-08

## Security Audit 2026-12-09

| Metric | Count |
|---|---|
| Threats found | 7 |
| Closed | 7 |
| Open | 0 |
