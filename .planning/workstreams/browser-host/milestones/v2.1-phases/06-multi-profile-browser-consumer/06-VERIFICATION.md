---
phase: 06-multi-profile-browser-consumer
verified: 2026-11-12T09:40:51Z
status: passed
score: 5/5 must-haves verified
re_verification:
  previous_status: passed
  previous_score: 5/5
  gaps_closed: []
  gaps_remaining: []
  regressions: []
covered_files:
  - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-01-PLAN.md
  - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-01-SUMMARY.md
  - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-02-PLAN.md
  - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-02-SUMMARY.md
  - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-03-PLAN.md
  - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-03-SUMMARY.md
  - CMakeLists.txt
  - cmake/MuhtariProbe.cmake
  - cmake/libfuturoWebConfig.cmake.in
  - docs/browser-host.md
  - scripts/check-browser-package.sh
  - tests/browser/battery-save-contract.test.mjs
  - tests/browser/browser-docs-contract.test.mjs
  - tests/browser/cdp.mjs
  - tests/browser/fixtures/muhtari-pal-v0.12.0-palette.json
  - tests/browser/profile-contract.test.mjs
  - tests/browser/qualification-fixtures.mjs
  - tests/browser/qualification.mjs
  - tests/browser/qualification.test.mjs
  - tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md
  - tests/web-consumer/CMakeLists.txt
  - tests/web-consumer/battery-saves.js
  - tests/web-consumer/consumer-host.js
  - tests/web-consumer/consumer.c
  - tests/web-consumer/consumer.html
  - tests/web-package/CMakeLists.txt
covered_digest: "v4:sha256:6e38d1a763633b07b6d0ab31e1f7f58814cc73a0870cc75819d8a8d196c0ec3e"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 6: Multi-Profile Browser Consumer — Verification

**Phase Goal:** A browser user can explicitly select NTSC or PAL through one relocated public consumer and receive the selected profile's correct display, timing, audio and save availability without stale session state.

**Verified:** 2026-11-12T09:40:51Z
**Status:** passed  
**Re-verification:** Yes — Phase 7 changed shared browser files after this report was created. The five Phase 6 truths were rechecked against current source and the exact-source Phase 7 route; no behavior gap or regression was found.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The relocated package binds the exact ordered Muhtari 0.12.0/API 8 NTSC and PAL pairs, and the installed public C consumer queries and creates the selected descriptor. | ✓ VERIFIED | `CMakeLists.txt` pairs and fingerprints both profiles; `consumer.c` calls `lf_get_profile`/`lf_get_capability` and refuses crossed pairs before content. The final `host-tracer` consumer report identifies Muhtari 0.12.0/API 8 and both pairs; package export, cross-runtime identity and consumer link passed. |
| 2 | The page offers an accessible native NTSC-default selector; selected public metadata is validated before file reads/guest work, and switching profiles clears stale guest/session/output state. | ✓ VERIFIED | `consumer.html` associates the visible “Emulation profile” label with a native select and sets NTSC selected. `consumer-host.js` validates all host-used descriptor fields, invalidates generations/callbacks, destroys the old guest, clears save/audio/content state, resets dimensions and image data, then requires fresh content. The profile/lifecycle contracts include invalid metadata before file properties, an unresolved read on switch, stale async restore/audio work and fresh-content cases. The reviewed exact-source `host-tracer` and `host-content` reports at `d181005` confirm NTSC→PAL→NTSC selection, crossed-pair refusal before load, stale callback rejection, settled content load, and fresh content after switching. |
| 3 | PAL renders the complete release-pinned 320×292 raster, follows 3,546,894/71,051 scheduling, and produces bounded 48 kHz mono S16 fixture audio, while preserving NTSC rendering. | ✓ VERIFIED | The actual relocated-consumer `host-tracer` report has 93,440 raw PAL pixels, last row/pixel checks, independent raw/canvas palette oracles, six sample counts `[960, 962, 961, 962, 961, 962]`, 962 maximum, rational scheduler and no-catch-up checks, bounded audio queue and offered input behavior. It also proves returned NTSC 320×242 raw/canvas output. The release-pinned fixture/notice carries the palette source and required MIT/BSD terms. |
| 4 | PAL exposes an unavailable-save explanation, prevents media and IndexedDB operations, and does not add browser machine-snapshot operations. | ✓ VERIFIED | Actual PAL browser report records unavailable/disabled save UI and zero JS media identity/copy, C media copy/import, and IndexedDB open/transaction/object-store calls. `consumer.c` gates media calls on the selected public capability; PAL descriptor requires no media or snapshot capability. `battery-save-contract.test.mjs` confirms core snapshot capability does not add `LibFuturoHost.snapshot` or restore methods. |
| 5 | The same package retains NTSC input/video/audio/lifecycle and persistence behavior on Muhtari 0.12.0. | ✓ VERIFIED | The exact-source Phase 7 route at `d181005` includes passing `host-tracer`, `host-lifecycle`, and `host-saves` reports. These retain NTSC output/input/audio and lifecycle behavior; persistence evidence includes committed write plus fresh readback, restore before advancement, continuation, stale-writer refusal, abort rollback, refusal, explicit deletion and privacy checks. |

**Score:** 5/5 truths verified (0 present, behavior-unverified)

## Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `CMakeLists.txt`, `cmake/libfuturoWebConfig.cmake.in` | Profile set is part of package/build identity and colocated selected core identity is enforced | ✓ VERIFIED | Ordered pairs are fingerprint inputs; installed config validates relocated archives and core source/API/version. |
| `tests/web-consumer/consumer.c` | Public profile queries, active bounds and PAL capability refusal | ✓ VERIFIED | Substantive C bridge; targeted artifact verifier passed; actual relocated consumer produced required identity and behavior evidence. |
| `tests/web-consumer/consumer.html`, `consumer-host.js` | Native selector and metadata-driven rendering, audio, cadence and persistence | ✓ VERIFIED | Source flows from selected public descriptor into host state; pinned-browser reports exercise selectors, render, audio, input, storage and lifecycle. |
| `tests/browser/cdp.mjs`, `qualification.mjs`, `qualification.test.mjs` | Actual browser observation, strict report projection and negative controls | ✓ VERIFIED | PAL observations and profile identity flow into a strict aggregate; single-field identity/output mutations are rejected. |
| Palette fixture and relocated notice | Independent released PAL oracle and attribution/license terms | ✓ VERIFIED | Fixture binds source commit, file digest and all 256 RGB entries; relocated notice validation passed in `host-tracer`. |
| `scripts/check-browser-package.sh` and package consumer CMake | Relocated installed consumer and pinned Chrome route | ✓ VERIFIED | All four focused routes passed package build/relocation and consumer link checks; no duplicate workflow or dependency was added. |

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Package profile declarations | Installed C consumer | CMake exports both profile pairs and consumer queries them through public API | ✓ WIRED | Package report contains exact ordered pairs; C consumer reports both query results and crossed-pair refusal. |
| Installed C consumer | Browser host | Emscripten exports the selected public descriptor and bounded operations; host reads its metadata | ✓ WIRED | Final relocated consumer compiles and links; browser runtime exposes the expected bridge; host route drives profile-selected output. |
| Browser host | CDP scenario and strict qualification | Actual selector/control events, canvas/audio/storage observations, sanitized result checks | ✓ WIRED | `host-tracer` and current-source lifecycle/save/content reports pass with 4 served artifact hashes and no console/network/protocol errors. |
| Palette fixture | Browser rendered pixels and notice | Independent table oracle, exact RGB comparison and relocated attribution checks | ✓ WIRED | Full PAL canvas oracle and release notice checks pass in the browser report. |

The generic `verify.key-links` probe returned false because these links cross CMake, C/JS runtime, DOM and CDP boundaries rather than appearing as literal source-path references. The links above were traced manually through source and confirmed by the installed-consumer/browser reports; this is a probe limitation, not a missing connection.

## Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| CMake web target | Ordered profile/configuration identity | Explicit v2.1 pair lists included in build identity | Yes; relocated package report declares exact Muhtari source and both pairs | ✓ FLOWING |
| Public C consumer | Selected profile metadata | `lf_get_profile` and capability queries for the chosen pair | Yes; installed C/Wasm consumer reports real descriptors | ✓ FLOWING |
| Browser host | Raster, timing, audio, input and capability behavior | Validated selected public descriptor plus actual core output | Yes; pinned Chrome scenario observes full palette-mapped raster, scheduling, PCM and input | ✓ FLOWING |
| Strict report | Acceptance fields | Sanitized CDP observations bound to consumer/build, browser and served artifacts | Yes; mutation controls reject missing/mismatched fields and browser reports pass | ✓ FLOWING |

## Behavioral Spot-Checks

Existing agent-run evidence was inspected; no additional test or browser route was launched for this verification.

| Behavior | Preserved command/report | Result | Status |
|---|---|---|---|
| PAL full raster, timing, audio, input and zero storage at the relocated consumer | `host-tracer` report `build/browser-host-worktree/host-tracer-20261112T050419Z-20768/browser-report.json` | `browser-pass`; strict PAL and NTSC observations pass | ✓ PASS |
| Pause followed by successful save acknowledgment and exact readback | `build/browser-host-worktree/host-saves-20261112T052651Z-31776/browser-report.json` | `browser-pass` on final source tree; 303/303 contract group passed in route log | ✓ PASS |
| NTSC stop/restart and stale-callback lifecycle | `build/browser-host-worktree/host-lifecycle-20261112T052945Z-48444/browser-report.json` | `browser-pass` on final source tree | ✓ PASS |
| Valid content load settles before Start and executes on the final host source | `build/browser-host-worktree/host-content-20261112T053310Z-67522/browser-report.json` | `browser-pass`; valid content scenario passes | ✓ PASS |
| Reviewed exact-source package and browser regression | `build/browser-package/phase07-d181005/final-evidence/browser-qualification.json` | Strict aggregate validator passed all eight scenarios on attempt one; 361/361 contracts passed in 13.85 seconds | ✓ PASS |

Disconfirmation: the Phase 6 VM contract group alone would be insufficient to prove installed Wasm/browser behavior because it uses a controlled bridge. The actual relocated-consumer reports are present and passing, so those unit contracts are supporting evidence rather than the sole acceptance oracle. The focused PAL tracer report is from `381f782` before the later save-only acknowledgment fix; the affected NTSC save behavior is independently covered by `host-saves` on final source. The old-build compatibility journey is not covered here and is explicitly Phase 7 work.

## Probe Execution

Not applicable: Phase 6 declares no probe scripts and is not a migration/tooling phase.

## Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| BUILD-04 | 06-01, 06-03 | Relocated Muhtari v0.12.0/API 8 package declares and fingerprints the exact ordered NTSC/PAL pair set | ✓ SATISFIED | Package/config checks plus actual installed consumer and cross-report identity. |
| HOST-06 | 06-01, 06-02, 06-03 | Explicit native selector, public validation before guest work, and stale-session cleanup | ✓ SATISFIED | HTML/C host wiring, contract regressions, and pinned-browser transition/content evidence. |
| HOST-07 | 06-02, 06-03 | PAL raster, palette, rational cadence, bounded audio/input with NTSC retained | ✓ SATISFIED | Actual pinned-browser PAL oracle and NTSC return report; independent released palette fixture. |
| HOST-08 | 06-01, 06-02, 06-03 | PAL save/media unavailable, no IndexedDB/media work, browser snapshots unsupported | ✓ SATISFIED | Real PAL zero-operation report, C capability guards, and browser snapshot absence contract. |

No Phase 6 requirement is orphaned. HOST-09, VERIFY-04 and DOC-03 belong to Phase 7 and remain pending there. Hosted execution also remains pending the exact authorized source/ref/workflow mapping; it is not claimed as a Phase 6 local success.

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | No unresolved `TBD`, `FIXME` or `XXX` debt marker found in phase-touched implementation/test files; no substantive stub detected | — | — |

## Human Verification Required

None. Required behavior is covered by agent-run contract, relocated-consumer and pinned-browser evidence. No subjective visual-quality or broader compatibility claim is included in the Phase 6 criteria.

## Gaps Summary

None for Phase 6. All five roadmap truths and the four assigned requirements have current scoped evidence. The exact-source Phase 7 canonical route at `d181005` also covers the cross-phase NTSC/PAL, lifecycle, and persistence behavior. Hosted CI remains unrun because no exact authorized source/ref/workflow binding exists; branch-protection enforcement remains unverified.

---

_Re-verified: 2026-11-12T09:40:51Z_
_Original verifier: gsd-verifier; current-source refresh: orchestrator cross-check against the Phase 7 verifier and exact-source aggregate._
