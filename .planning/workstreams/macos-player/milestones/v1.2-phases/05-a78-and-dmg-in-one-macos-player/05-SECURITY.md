---
phase: "05"
slug: a78-and-dmg-in-one-macos-player
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-20"
---

# Phase 5 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Picker to session owner | Caller supplies an untrusted path and content bytes. | File names, ROM headers, public profile and result metadata |
| Installed package to native app | App imports pinned static libraries and metadata from the selected prefix. | Package configuration and archive bytes |
| Guest output to native presentation/audio | Guest-derived geometry, shades, PCM, and buffer extents enter AppKit/AVFAudio. | Frame and audio result tuples |
| Native window and session lifecycle | AppKit focus, close, quit, and full-screen events can arrive while input/audio work is active. | Window and session state |
| Test evidence to release boundary | Test-only fixtures and instrumentation must not enter the fixture-free product. | Bundle resources, executable switches, and result records |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-05-01 | T | Content routing and profile metadata | high | mitigate | Validate the public profile and full result tuples before native media submission. | closed |
| T-05-02 | D | DMG STOP and close | medium | mitigate | Keep natural zero-work waits distinct from fatal errors; schedule with the rational timer and serialize stop/drain. | closed |
| T-05-03 | I | Product and fixture boundary | medium | mitigate | Keep generated content and test switches out of the fixture-free product and preserve the explicit resource allowlist. | closed |
| T-05-04 | T | DMG palette conversion | high | mitigate | Validate selected profile dimensions, checked extents, and every four-shade index before publishing an immutable RGBA surface. | closed |
| T-05-05 | D | Stale held input | medium | mitigate | Clear input on key-up, focus loss, session teardown, window close, and app termination. | closed |
| T-05-06 | T | PCM metadata and buffer bounds | high | mitigate | Require exact format/channels, scalar capacity and divisibility, complete frames, and native frame capacity. | closed |
| T-05-07 | D | Callback and shutdown liveness | medium | mitigate | Keep the bounded pool, owner-side lease/disarm, callback-only retirement, and stop/drain checks. | closed |
| T-05-08 | I | Ready and error feedback | medium | mitigate | Preserve basename-only titles, approved error copy, native accessibility announcement, dismissal, and retry in the fixture-free product. | closed |
| T-05-09 | D | Full-screen and close lifecycle | medium | mitigate | Preserve session identity across full-screen and drain the owner on normal close and quit. | closed |
| T-05-10 | R | Installed app evidence | high | mitigate | Bind exact source, package, fixture, product/harness binaries, ordered test inventory, JUnit, and run log. | closed |
| T-05-11 | T | LFHostSession result acceptance | high | mitigate | Require the route-specific stop reason and exact sampled input before audio or frame side effects; validate the no-work halt tuple independently. | closed |
| T-05-12 | I | Failed-open feedback | medium | mitigate | Verify the approved copy, accessibility announcement, dismissal, and retry implementation in the fixture-free product and native journey. | closed |
| T-05-13 | D | Stale held input | medium | mitigate | Verify production close/termination call input observer teardown and clear held input. | closed |
| T-05-14 | D | Ordered window close and app quit | medium | mitigate | Verify compiled delegates join the serialized drain and test close/quit while owner work is pending. | closed |
| T-05-15 | D | Replacement retirement during window close and app quit | medium | mitigate | Retain and drain the retiring owner before close/quit completes; prevent a late replacement open. | closed |
| T-05-16 | I | Product host test state | medium | mitigate | Exclude Objective-C test properties, accessors, ivars, and progress markers from the signed product; calibrate independent contamination controls. | closed |
| T-05-17 | T | DMG completed results and STOP waits | high | mitigate | Reject isolated invalid stop-reason and sampled-input mutations before native output at the installed SDK boundary. | closed |
| T-05-SC | T | Pinned native build inputs | high | mitigate | Reuse the qualified exact upstream pin, installed-package checks, system AVFAudio, and notice allowlist; add no package-manager installs. | closed |

*Status: open · closed · open — all registered threats are closed.*
*Severity: critical > high > medium > low — only open threats at or above the configured high threshold count toward `threats_open`.*  
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-20 | 18 | 17 | 1 | GSD security auditor, ASVS L1 |
| 2026-11-20 | 18 | 18 | 0 | GSD security auditor, ASVS L1 — final evidence bound in [integration report](05-INTEGRATION.md) |

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted-risk state is recorded; none were accepted.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Closure evidence:** The final canonical macOS arm64 build and 24-test serial suite passed on the same effective source inputs. The effective-source fingerprint, installed archive/config hashes, five generated fixture hashes, product and harness executable/signature identities, supervisors, ordered inventory, current JUnit, and run log are bound in [05-INTEGRATION.md](05-INTEGRATION.md). The current JUnit, inventory, and 28.57-second CTest log agree on all 24 tests in order with zero failures or skips. The installed app's executable and signature match the product-only bundle. Native supervisors verified app termination.

**Current verdict:** SECURED — all 18 registered threats are closed; no accepted risks or unregistered threat flags remain.
