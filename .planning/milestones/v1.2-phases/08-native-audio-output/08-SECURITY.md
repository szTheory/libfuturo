---
phase: "08"
slug: "native-audio-output"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-03"
---

# Phase 08 — Security

> Per-phase security record for native audio ownership, callbacks, evidence, and close behavior.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|-----------|-------------|---------------|
| Core PCM to host pool | Validated core samples are copied into bounded host-owned audio slots. | Generated PCM; transient only |
| AVFAudio completion to pool accounting | Asynchronous callbacks retire generation-tagged slot tokens. | Slot index, generation, sequence, counters |
| Session close to core/audio lifetime | Close drains a reserved core call and audio completions before releasing state. | Lifecycle state and completion counts |
| Relocated host to verification evidence | Runtime output is reduced to bounded status and artifact identity fields. | Formats, counts, status, hashes |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-08-01 | Tampering | Pool slot and generation accounting | high | mitigate | Checked slot/token transitions, generation identity, lock-free atomic retirement, and duplicate/stale/reordered/concurrent tests. | closed |
| T-08-02 | Denial of Service | PCM pool allocation and exhaustion | medium | mitigate | Five preallocated slots, 801-frame bound, checked packet sizes, and nonblocking drop-newest accounting. | closed |
| T-08-03 | Tampering | Completion callback versus close/reopen | high | mitigate | Close the atomic schedule-admission gate and drain in-flight submission leases; stop player and engine on the control path; retain callback state through quiescence, then release once. | closed |
| T-08-04 | Information Disclosure | PCM and relocated evidence | medium | mitigate | Keep generated PCM transient; emit bounded formats/counts/status and sanitize local paths in evidence. | closed |
| T-08-09 | Denial of Service | Trusted in-process `lf_advance` during close | medium | accept | No cancellation or wall-clock deadline exists; close may wait for a core call to return. This accepted limitation is documented and not represented as bounded shutdown. | closed |
| T-08-SC | Tampering | Package installation | high | mitigate | Add no package dependency; use the existing relocated core libraries and Apple system AVFAudio framework. | closed |
| T-08-05 | Tampering | Completion tokens and generation isolation | high | mitigate | Validate exact slot/generation/sequence tokens and reject duplicate, stale, reordered, or concurrent invalid retirement. | closed |
| T-08-06 | Denial of Service | Fixed audio pool | medium | mitigate | Enforce slot/frame limits and count whole-packet drops without allocation or owner blocking. | closed |
| T-08-07 | Tampering | Audio-active close and callback storage | high | mitigate | Verify lease-drained disarm, owner-call drain, separate stop postconditions, callback quiescence, and one-time destruction/release. | closed |
| T-08-08 | Information Disclosure | Audio tests and host guide | low | mitigate | Keep PCM/content/private paths out of output; document system-path evidence without claiming speaker audibility. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above the configured high threshold count toward `threats_open`.*

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-08-09 | T-08-09 | The trusted in-process core API has no cancellation or deadline. Close waits for a reserved call to return; a hung call can therefore delay shutdown. | Phase 08 accepted scope | 2026-11-03 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-03 | 10 | 10 | 0 | gsd-security-auditor |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-03

## Security Audit 2026-11-03

| Metric | Count |
|---|---|
| Threats found | 0 |
| Closed | 0 |
| Open | 0 |
