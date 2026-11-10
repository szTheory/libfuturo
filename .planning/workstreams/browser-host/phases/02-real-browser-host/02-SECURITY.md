---
phase: "02"
slug: "real-browser-host"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-10"
---

# Phase 02 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|-----------|-------------|---------------|
| Browser file input to host controller | One user-selected file is size-checked and validated before the host reads or copies its contents. | Local file bytes and browser-provided name; only generic status and sanitized test evidence leave the file-handling path. |
| JavaScript host to Wasm/public consumer | The controller calls the public LibFuturo consumer through bounded buffers and serialized operations. | Bounded content, input, frame, audio, and session state. |
| Browser events to session controller | Visibility, page lifecycle, keyboard, animation-frame, and audio events can race scheduled work. | Event state and bounded guest/audio operations. |
| CDP runner to pinned browser | The local test runner supplies generated fixtures and records allowlisted results from the pinned browser. | Generated test content and sanitized reports; no user content or local paths. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-02-01 | Tampering | File validation and public load | high | mitigate | Check profile and size before reading/copying; rely on public `lf_load` for malformed content; assert refusals leave progress unchanged. | closed |
| T-02-02 | Information Disclosure | File and browser evidence surfaces | high | mitigate | Use generic errors and test for filename/path leakage across requests, console, storage, status, and reports. Final UI route reports `privacy_clean: true`; screenshots are clipped to controls and omit the native file-picker name. | closed |
| T-02-03 | Denial of Service | Browser and Wasm memory | medium | mitigate | Enforce the 1,048,704-byte limit before reads and Wasm copies; use a fixed-size C bridge buffer and verify oversized input performs no read/copy/load/progress. | closed |
| T-02-04 | Tampering | Key state and session controller | medium | mitigate | Restrict input to supported focused keys, ignore repeats, and clear held input on focus loss and interruption. | closed |
| T-02-05 | Denial of Service | Animation frame and core serialization | high | mitigate | Use rational frame deadlines, one bounded advance per due callback, serialization, and no catch-up queue. | closed |
| T-02-06 | Denial of Service | Web Audio scheduling | medium | mitigate | Require a running 48 kHz context, cap queued PCM at four frames/3,204 samples, and stop/disconnect stale sources on interruption. | closed |
| T-02-07 | Tampering | Stale callbacks and teardown | high | mitigate | Invalidate the callback generation before cleanup, guard callbacks before bridge calls, and verify one destroy with no later calls from a stale callback. | closed |
| T-02-08 | Denial of Service | Hidden and restored session | medium | mitigate | Pause on actual hidden/pagehide events, clear input and queued audio, and require explicit resume after visibility returns. | closed |
| T-02-09 | Information Disclosure | UI status and error copy | low | mitigate | Use approved generic status/error text and verify file names, paths, hashes, and internal errors are not exposed. | closed |
| T-02-SC | Tampering | Package installation (plans 01–03) | high | mitigate | No npm, pip, or cargo dependencies were introduced; the pinned browser runtime package list contains OS/browser libraries only. | closed |

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-10 | 12 declarations (10 unique IDs) | 12 | 0 | gsd-security-auditor |

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risks are documented; none were accepted.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-10
