---
phase: "06"
slug: "multi-profile-browser-consumer"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-12"
---

# Phase 06 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Installed package to consumer | Foreign or stale metadata and archives must not misidentify selected core/profile support. | Package identity, ordered profile pairs, colocated archive paths |
| Browser selection/content to C | Untrusted selector values and content extents reach an in-process guest. | Profile/configuration selectors, content bytes and sizes, frame/audio buffers |
| Raw reports to stored evidence | User content and save identifiers must not enter sanitized qualification artifacts. | Browser observations and projected evidence fields |
| Host lifecycle to persistence | Async work from an earlier profile/session must not mutate or acknowledge the current session. | Digests, save identities, restore results, callbacks and deletion requests |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-06-01 | Tampering | Package config/fingerprint | high | mitigate | Bind ordered profile/configuration pairs and exact core source into package identity; validate colocated archives and installed consumer identity (`CMakeLists.txt:72–116`, `cmake/libfuturoWebConfig.cmake.in:23–79,98–110`, `tests/web-consumer/CMakeLists.txt:26–44`). | closed |
| T-06-02 | Elevation of privilege | C selected-profile and media bridge | high | mitigate | Validate descriptors/capabilities before guest operations; enforce active input/output bounds and refuse unsupported media before public calls (`tests/web-consumer/consumer.c:138–231,430–474,488–502,530–540,584–652`). | closed |
| T-06-04 | Tampering | Browser profile rendering, timing and audio | high | mitigate | Validate host metadata and derive raster, palette, rational cadence and audio bounds from the active descriptor; compare the rendered palette against an independent oracle (`tests/web-consumer/consumer-host.js:280–354,980–996,1131–1171`; `tests/browser/battery-save-contract.test.mjs:743–813`). | closed |
| T-06-05 | Information disclosure | Browser save and persistence gates | high | mitigate | Gate digest, restore, identity, persistence, deletion and frame-media paths; negative controls assert forbidden entries remain unreachable (`tests/web-consumer/consumer-host.js:387–398,419–452,502–508,545–554,1232–1259`; `tests/browser/battery-save-contract.test.mjs:743–827`). | closed |
| T-06-06 | Tampering | Async profile/session lifecycle | high | mitigate | Invalidate session generation before cleanup/reselection and verify it after async boundaries; bind save callbacks to their initiating store and identity (`tests/web-consumer/consumer-host.js:624–676,398,446,459–473,509–539,563,780,825,1428–1434`; `tests/browser/battery-save-contract.test.mjs:1040–1164`). | closed |
| T-06-07 | Denial of service | Browser scheduling and audio queue | medium | mitigate | Drop overdue scheduling work, cap queued audio, and clear timing/audio state on profile change (`tests/web-consumer/consumer-host.js:990–995,1116–1120,1169–1171,637–645,672`). | closed |
| T-06-08 | Tampering | PAL palette provenance and licensing | medium | mitigate | Pin palette fixture provenance and digest, check notice delivery, and include complete MIT/BSD terms (`tests/browser/fixtures/muhtari-pal-v0.12.0-palette.json:3–6`, `tests/browser/profile-contract.test.mjs:42–67`, `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md:12–84`, `tests/web-consumer/CMakeLists.txt:129–130`). | closed |
| T-06-09 | Tampering | Browser observations and qualification evidence | high | mitigate | Derive PAL observations from actual output, hash artifact responses, validate source/artifact identity and negative mutation controls (`tests/browser/cdp.mjs:745–758,1022–1038,1214–1254,4722–4727,4900–4908`; `tests/browser/qualification.mjs:644–688,1003–1072`; `tests/browser/qualification.test.mjs:705–800`). | closed |
| T-06-10 | Information disclosure | Qualification report projection | high | mitigate | Project only reviewed metadata/counts/outcomes, validate permitted fields and artifact hashes, and scan for privacy sentinels (`tests/browser/cdp.mjs:1214–1254,3417–3446`; `tests/browser/qualification.mjs:813–843,866–879,927–953`; `tests/browser/qualification.test.mjs:114–162,175–212`). | closed |
| T-06-11 | Tampering | Save refusal, preservation and deletion lifecycle | high | mitigate | Preserve refused rows, require confirmed deletion, and retain pause/save/refusal/preservation/deletion regressions; exact-source qualification covers the lifecycle (`tests/web-consumer/consumer-host.js:474–476,552–563`; `tests/browser/qualification.mjs:1307–1309`; `tests/browser/battery-save-contract.test.mjs:683,1129,1346,1443,1813`). | closed |
| T-06-SC | Tampering | Third-party supply chain | high | mitigate | Add no npm/pip/cargo installs; retain pinned SDK/browser and Muhtari source identities, with no dependency-manifest or workflow change (`scripts/check-browser-package.sh:18–24`, `cmake/MuhtariProbe.cmake:3–29`). | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open.*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party).* 

## Accepted Risks Log

No accepted risks.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-11-12 | 11 | 11 | 0 | gsd-security-auditor (ASVS L1, source `d181005c536f2b466fed19e896f815be236242dc`, tree `15a76a34fb0413c0bfadad308c3f28de610fd885`) |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-12

## Evidence Boundary

The auditor reviewed the exact source and tree above against the completed Phase 6 implementation. The preserved qualification aggregate identifies the same source/tree, passed all eight scenarios on the first attempt, and records zero PAL media/IndexedDB operations. No tests were rerun by the auditor. Hosted qualification remains pending the existing exact-source/ref gate.
