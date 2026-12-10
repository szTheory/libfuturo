---
phase: 15-local-player-diagnostics
verified: 2026-12-10T01:33:21Z
status: passed
score: 14/14 must-have truths verified
covered_files:
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-01-PLAN.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-02-PLAN.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-03-PLAN.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-04-PLAN.md
  - .planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-04-SUMMARY.md
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/CMakeLists.txt
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostDiagnostics.h
  - src/macos-host/LFHostDiagnostics.m
  - src/macos-host/LFHostSession.m
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostDiagnosticsTests.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/diagnostics_evidence.py
  - tests/installed-macos-host/run-native-diagnostics.sh
  - tests/installed-macos-host/test_diagnostics_evidence.py
covered_digest: "v4:sha256:6a3d3757d7a3a219de4798ed3d58d43c1f4084baf02893695353ef73eba2b3d3"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 13/13
  gaps_closed: []
  gaps_remaining: []
  regressions: []
advisory: []
---

# Phase 15: Local Player Diagnostics Verification Report

**Phase Goal:** A user can collect a bounded report from their own playback in the installed macOS player, inspect it locally before deciding to share it, and recover the available evidence if the player exits unexpectedly.
**Verified:** 2026-12-10T01:33:21Z
**Status:** passed
**Re-verification:** Yes — after the Phase 14 replay-contract integration fixes in `6efa9ea` (W1-W5).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A bounded capture produces a private 0700 bundle directory with 0600 files, a one-JSON-object-per-line sidecar, an atomic finalize that leaves no INCOMPLETE marker, and a status-recording manifest that survives an interrupt. | ✓ VERIFIED | `LFHostDiagnostics.m` (mkdir 0700, O_EXCL/O_NOFOLLOW 0600, `events.jsonl`, recording manifest + INCOMPLETE, atomic `lf_diag_write_atomic`); `ctest -R '^host_diagnostics$'` passes; `native_diagnostics` interrupt mode asserts recording status + INCOMPLETE + events.jsonl + no summary/events.json. |
| 2 | Ordinary playback records nothing and allocates nothing, while the observer seam is compiled into the shipped product and stays off until an observer is installed and active. | ✓ VERIFIED | `LFHostSession.m:23-44` observer macro only fires when observer non-nil; `LFHostApplication.m` installs the observer only at capture start and clears it on finalize. Product compile record carries `LF_HOST_DIAGNOSTICS` (`check-product-boundary.py:523-532`), asserted by `product_bundle_boundary`. |
| 3 | The product ships the frame PNG and SHA-256 capture path with no LF_MACOS_HOST_TESTING macro, so the capture capability is available without test-only seams. | ✓ VERIFIED | `product_bundle_boundary` compile-record check rejects every test definition in the product records and requires `LF_HOST_DIAGNOSTICS` on `LFHostDiagnostics.m`; `ctest -R '^product_bundle_boundary$'` passes. |
| 4 | A toggling Start/Stop Diagnostics item sits in the Game menu after Pause, off by default, disabled until a session is Ready, and enabled only while able to start or stop. | ✓ VERIFIED | `LFHostApplication.m:3222-3226` adds the item after Pause under `LF_HOST_DIAGNOSTICS`; `validateMenuItem:` retitles at `:3963-3971`; `canStartDiagnostics`/`canStopDiagnostics` at `:3948-3956`. Native success/start-failure journeys assert enablement. |
| 5 | While recording, the footer status label appends the recording segment with the reserved width and the battery-save warning still shows the indicator; the menu retitles, and stop/finalize/reveal is announced. | ✓ VERIFIED | `LFHostApplication.m:2697-2702` inserts `● Diagnostics: Recording` before the trailing `Audio:` suffix; `:2823-2835` appends for the battery warning; `maximumAudioFooterWidth` measures muted+recording. The success journey shrinks to `contentMinSize`, forces layout, and calls `diagnosticsFooterLabelFitsForTest` in recording, muted-while-recording, and unmuted states, asserting fitting size and attributed bounds fit the frame with no wrap. |
| 6 | Start, write, and reveal failures surface the exact approved alerts with a single Dismiss Error button, and every stop path (user, limit, open-new-content, quit) finalizes and reveals without leaving a normal quit marked incomplete. | ✓ VERIFIED | `LFHostApplication.m:5044-5103` finalize → reveal → announce; exact alert templates in `presentDiagnosticsAlert:` with one `Dismiss Error`; `applicationShouldTerminate:` finalizes above the `_closeReady` early return. `native_diagnostics` covers success/limit/write-failure/interrupt/start-failure/quit-finalize/close-finalize/open-while-recording plus the `reveal-failure` journey, which forces a reveal failure, asserts the `Diagnostics saved` single-button alert, then forces a write failure and asserts the reveal alert is queued behind `Diagnostics stopped` and presented after dismissal. The real Finder path is proven statically: `check-product-boundary.py:267-272` requires `revealDiagnosticsBundleURL:` to compile and call `activateFileViewerSelectingURLs:`. |
| 7 | A supervised native journey exercises success, limit, write-failure, interrupt, and start-failure outcomes through the installed test host. | ✓ VERIFIED | `run-native-diagnostics.sh` runs nine serial modes (success, limit, write-failure, interrupt, start-failure, quit-finalize, close-finalize, open-while-recording, reveal-failure); `ctest -R '^native_diagnostics$'` passes in 10.84 s. |
| 8 | A bundle a user could open in Finder is accepted or rejected by one verifier against the manifest schema, the fixed summary-template lines, the versioned event/frame shape, bounds, private modes, and the complete-vs-incomplete distinction. | ✓ VERIFIED | `diagnostics_evidence.py` `verify_bundle`; `python3 -B test_diagnostics_evidence.py` runs 58 tests OK; `ctest -R '^diagnostics_evidence_contract$'` passes. |
| 9 | Any bundle that leaks a content filename or path, home path, credential, unrelated machine identifier, or raw ROM/save bytes is rejected, and a 64-hex digest is the only accepted user-content identity. | ✓ VERIFIED | Digest masking before identifier scan at `diagnostics_evidence.py:568-572`; contract test `test_sha256_digit_run_is_not_a_machine_identifier`; privacy scanner rejects each category. |
| 10 | Automated contract checks reject each bound violation, a malformed or foreign entry, and a privacy sentinel, and tell an incomplete capture apart from a completed one. | ✓ VERIFIED | 58-test suite includes per-image/event/bundle byte bounds, unknown event/status, symlinked entry, missing manifest, summary order, raw sentinel, complete-vs-interrupted cases. |
| 11 | The shipped product binary contains the diagnostics controls and approved copy, rejects the test arguments, compiles LFHostDiagnostics.m with LF_HOST_DIAGNOSTICS and no test macro. | ✓ VERIFIED | `check-product-boundary.py:229-352` requires copy/selectors, rejects `--test-diagnostics` and all `FORBIDDEN_ARGUMENTS`, and validates the compile record; product parser is inside `#if defined(LF_MACOS_HOST_TESTING)`. Tests `product_bundle_boundary` + `_controls` pass (`mutations=15 arguments=7 cleanup=confirmed result=pass`). |
| 12 | The product binary links neither a system screen-capture framework nor a network/socket surface. | ✓ VERIFIED | `CAPTURE_SYMBOL_MARKERS` and `NETWORK_SYMBOL_MARKERS` asserted absent (`check-product-boundary.py:79-97,200-225`); calibration mutation `reintroduced capture symbol` still passes; `product_bundle_boundary` passes. |
| 13 | Maintainer documentation states the off-by-default control, the local bundle path, the reused bounds, the SHA-256 generic content identity, and the no-upload/no-screen-capture/no-background-capture guarantees. | ✓ VERIFIED | `docs/native-macos-host.md:364-392`; docs gate `./scripts/check-macos-player.sh --docs` returned `product_documentation: result=pass`. |
| 14 | Captured events use the Phase 14 replay timing and frame correlations: render-started/render-completed share one positive host callback id and the app frame matches its render-completed event by (guest_advance_id, guest_frame_sequence, host_callback_id, monotonic_ns); each advance carries at most one frame-output/lifecycle event; event_seq and monotonic_ns are non-decreasing; and the manifest profile is derived from the opened `lf_profile`. | ✓ VERIFIED | Producer: `LFHostApplication.m:4885-4955` (one callback id, one clamped timestamp, event-then-frame inside one critical section) and `:4749-4811` (timestamp sampled and sequence assigned under one `@synchronized`, clamped non-decreasing, persisted in `_diagnosticsLastEventMonotonicNS`). Profile: `LFHostSession.m:297-317,498-505` formats `_profile` (filled by `lf_get_profile` at `:1847`); start path uses `_session.diagnosticsProfileIdentity` (`LFHostApplication.m:5302-5305`) and fails rather than inventing an identity. Verifier: `diagnostics_evidence.py` `event-render-identity`, `event-lifecycle-duplicate`, `event-sequence`, `event-time-order`, `frame-app-callback`, `frame-event-link`. Behavioral: the `success` native journey asserts `diagnosticsRenderEvidenceIsValidAtURL:` and manifest-profile equality (`LFHostApplication.m:5815-5841`) and the emitted bundle passes `verify_bundle`; `host_diagnostics` passes the session-level formatter test for a non-NES profile. |

**Score:** 14/14 truths verified (0 present, behavior-unverified)

### Deferred Items

None.

### Advisory (New Scope, Unevidenced)

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/macos-host/LFHostDiagnostics.h` | Stop-reason enum, writer API, production-visible bounds | ✓ VERIFIED | Full writer interface, test-only seam under `LF_MACOS_HOST_TESTING`. |
| `src/macos-host/LFHostDiagnostics.m` | Bounded private writer, JSONL sidecar, frame/PNG writes, atomic finalize, INCOMPLETE, per-file/session caps | ✓ VERIFIED | Incremental single-line `write()` per event, fsync atomic writes, 0700/0600, bounds. |
| `src/macos-host/LFHost.h` | Production observer typedef/enum/setter + profile identity accessor | ✓ VERIFIED | `LFHostDiagnosticsObserver`, `setDiagnosticsObserver:`, and `diagnosticsProfileIdentity` under `LF_HOST_DIAGNOSTICS`. |
| `src/macos-host/LFHostSession.m` | Widened observer macro + content digest + profile identity derivation | ✓ VERIFIED | Dual-slot macro; identity formatted from `_profile`, nil components omitted; testing accessor under `LF_HOST_SESSION_TESTING`. |
| `src/macos-host/LFHostApplication.m` | Menu toggle, footer, alerts, reveal, lifecycle finalize, `--test-diagnostics`, frame wiring, replay correlation, test-only seams | ✓ VERIFIED | All regions present and wired; render callback/timestamp linkage and profile derivation added; new assertions live inside the test-only success journey; product path unchanged by test hooks. |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Headless end-to-end writer test | ✓ VERIFIED | `host_diagnostics` CTest passes, including the profile-identity derivation case. |
| `tests/installed-macos-host/LFHostSessionTesting.h` | Test-only session accessors | ✓ VERIFIED | `diagnosticsProfileIdentityForProfileForTesting:` under `LF_HOST_DIAGNOSTICS`. |
| `tests/installed-macos-host/diagnostics_evidence.py` | Verifier, bounds, redaction scanner, replay-correlation checks | ✓ VERIFIED | Verifier mirrors Phase 14 links and order; 58 tests green. |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Regression contract | ✓ VERIFIED | 58 tests OK, including render identity, duplicate lifecycle, time order, frame link, foreign profile. |
| `tests/installed-macos-host/run-native-diagnostics.sh` | Supervisor journeys | ✓ VERIFIED | Nine modes, all asserted; success mode checks the manifest profile names the session profile. |
| `tests/installed-macos-host/check-product-boundary.py` | Positive/negative product assertions | ✓ VERIFIED | Copy/method/compile/linkage assertions + calibrations (`mutations=15`). |
| `docs/native-macos-host.md` | Local diagnostics section | ✓ VERIFIED | Lines 364-392, docs gate green. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `LFHostSession.m` | `LFHost.h` | `setDiagnosticsObserver:` invoked by `LF_HOST_SESSION_OBSERVE` | ✓ WIRED | Macro at `:23-44`; setter present. |
| `LFHostDiagnostics.m` | `CMakeLists.txt` | `LF_HOST_DIAGNOSTICS` compile definition | ✓ WIRED | Product compile record asserted; boundary test green. |
| `LFHostApplication.m` | `LFHostDiagnostics.m` | `toggleDiagnostics:` drives writer | ✓ WIRED | App never writes bundle files directly. |
| `LFHostApplication.m` | `LFHostSession.m` | observer installed at capture start; profile identity read from session | ✓ WIRED | `setDiagnosticsObserver:` on start, `nil` on finalize; `_session.diagnosticsProfileIdentity` at start. |
| `LFHostApplication.m` app frame | `render-completed` event | shared callback id + clamped monotonic timestamp | ✓ WIRED | Both written under one critical section; native and Python assertions enforce the tuple match. |
| `run-native-diagnostics.sh` | `LFHostApplication.m` | `--test-diagnostics` route + result sentinel | ✓ WIRED | Nine modes; result sentinel `lf_write_diagnostics_test_result`. |
| `diagnostics_evidence.py` | `LFHostDiagnostics.m` / `LFHostApplication.m` | shared record shape/manifest/summary/bounds/replay links | ✓ WIRED | Verifier mirrors producer; 58 tests green. |
| `check-product-boundary.py` | `docs/native-macos-host.md` | docs gate required text | ✓ WIRED | `--docs` passes. |
| `check-product-boundary.py` | `LFHostApplication.m` (product binary) | required `activateFileViewerSelectingURLs:` selector + reveal-method disassembly | ✓ WIRED | `product_bundle_boundary` and `_controls` pass. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `LFHostDiagnostics.m` events | `event` dict | App adapter maps real `LFHostSessionEvent` callbacks | Yes | ✓ FLOWING |
| `LFHostDiagnostics.m` frames | `rgba` | Presented frame `displaySurface.rgbaBytes` / `captureProductionViewForFrame` | Yes | ✓ FLOWING |
| `manifest.json` content | `_contentDigest`/`_contentByteLength` | Retained at session open from the selected content | Yes | ✓ FLOWING |
| `manifest.json` profile | `profileIdentity` | `_session.diagnosticsProfileIdentity` from the opened `lf_profile` | Yes | ✓ FLOWING |
| `diagnostics_evidence.py` verify | bundle files | Reads on-disk bundle emitted by writer | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Bundle verifier contract | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | Ran 58 tests, OK | ✓ PASS |
| Native installed-player journeys (9 modes incl. reveal-failure, close-finalize) | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$'` | 1/1 passed (10.84 s) | ✓ PASS |
| Product boundary + controls + calibration | `ctest -R '^(product_bundle_boundary\|product_bundle_boundary_controls)$'` | 2/2 passed | ✓ PASS |
| Diagnostics evidence CTest | `ctest -R '^diagnostics_evidence_contract$'` | passed | ✓ PASS |
| Phase 14 replay contract regression | `ctest -R '^replay_evidence_contract$'` | passed | ✓ PASS |
| Headless writer + profile derivation | `ctest -R '^host_diagnostics$'` | passed | ✓ PASS |
| Docs gate | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probes exist for this phase; not applicable.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| DIAG-01 | 15-01, 15-02, 15-03, 15-04 | Explicit start/stop bounded local session; inspectable bundle with summary, versioned events, identity, failure details, selected evidence | ✓ SATISFIED | Menu toggle, writer, verifier, docs, boundary, native journeys. |
| DIAG-02 | 15-01, 15-02, 15-03 | Incremental events survive abnormal exit; best-effort incomplete evidence | ✓ SATISFIED | JSONL sidecar written per event, INCOMPLETE marker, interrupt/write-failure journeys. |
| PRIV-01 | 15-01, 15-02, 15-03, 15-04 | Excludes ROM/save bytes, raw paths, credentials, unrelated identifiers; digest identity; local until shared | ✓ SATISFIED | Verifier redaction scanner; product no capture/network linkage; docs. |

No ORPHANED requirements: all requirement IDs mapped to Phase 15 in `REQUIREMENTS.md` appear in plan `requirements` fields.

### Prohibitions

| Requirement | Statement | Tier | Adjudication | Evidence |
|-------------|-----------|------|--------------|----------|
| PRIV-01 | MUST NOT link a system screen-capture framework, request screen-recording permission, or expose a network/socket/listener/upload surface. | judgment | ✓ VERIFIED (LLM judge, non-authoritative) | `require_absent_capture_network` + `reintroduced capture symbol` calibration; `product_bundle_boundary` passes. |
| DIAG-01 | MUST NOT build the product with `LF_MACOS_HOST_TESTING` or accept the diagnostics test selector/argument. | judgment | ✓ VERIFIED (LLM judge, non-authoritative) | `compile-boundary` + `binary-argument-control` checks and `reintroduced test macro` calibration; `product_bundle_boundary` passes. |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| — | — | No unreferenced `TBD`/`FIXME`/`XXX` debt markers in covered files | — | The only `XXXXXX` matches are `mktemp` templates. |
| — | — | Prior ROADMAP bookkeeping note (3/4 plans) is resolved | ℹ️ Info | `ROADMAP.md:87` now shows `4/4 plans complete`; no stale state remains. |

### Human Verification Required

None. The remaining OS-level facts are not phase-goal facts:

1. **Rendered footer pixels / actual Finder window** — the footer layout is asserted geometrically at the minimum window width (recording, muted-while-recording, unmuted) and its visual state was reviewed in `15-UI-REVIEW.md`; the Finder window itself is OS behavior outside the product contract. The product's reveal method is statically proven to compile and call `activateFileViewerSelectingURLs:` over the shipped binary.
2. **Live non-NES profile capture** — recorded limitation, not a goal gap for this build (see Gaps Summary).

### Gaps Summary

No goal-blocking gaps and no residual human-only items. All fourteen must-have truths are present, wired, and behaviorally exercised, including the Phase 14 replay-correlation truths added by the integration fixes.

**W2 limitation adjudication — accepted limitation, not a goal gap.** The shipped build under test is the experimental-NES route, so a live A78/DMG/PAL capture cannot be launched from this build. The phase goal is satisfied for "their own playback in the installed macOS player" — the NES build actually installed and exercised end to end. Within that build, the start path reads `_session.diagnosticsProfileIdentity`, derived from the `lf_profile` returned by `lf_get_profile` at open (`LFHostSession.m:1847,297-317,498-505`), and the native success journey asserts the manifest profile equals that session identity (`LFHostApplication.m:5815-5841`). The formatter's non-NES behavior is proven at the session level with a synthetic `muhtari-ntsc-v1` profile, including nil-component omission (`host_diagnostics`), and the verifier accepts a manifest naming a foreign profile (`test_manifest_with_different_profile_accepted`). Those tests substitute for the non-launchable route: they prove identity is derived from real profile fields and is neither hard-coded nor pinned to NES. The limitation is recorded in `15-REVIEW-DISPOSITION.md` under the cross-phase integration fixes.

**Integration-fix verification (W1-W5).** Independently confirmed in the working tree at `6efa9ea`:
- **W1:** render-started/render-completed carry one positive `host_callback_id`; the app frame records the same callback and the same clamped `monotonic_ns`; the verifier rejects a missing render callback and any app-frame/render-completed tuple mismatch (`frame-event-link`).
- **W2:** profile identity derives from the opened `lf_profile`; the hard-coded NES string is gone; start fails closed when no identity exists; verifier accepts a foreign profile.
- **W3:** the presentation handler no longer emits a second `frame-output`; only the advance-finished adapter emits it; the verifier rejects duplicate lifecycle/frame-output per advance.
- **W4:** `monotonic_ns` is sampled, clamped, sequenced, and appended inside one critical section; the verifier rejects non-increasing `event_seq` and decreasing `monotonic_ns`.
- **W5:** the duplicated PNG/SHA-256/event-vocabulary debt is recorded in `15-REVIEW-DISPOSITION.md` as tracked tech debt, not silently refactored.

The verifier change is strictly additive: every new check (`event-render-identity`, `event-lifecycle-duplicate`, `event-sequence`, `event-time-order`, `frame-app-callback`, `frame-event-link`) rejects bundles that previously passed, and no prior rejection was removed. All checks re-ran green after a fresh build: 58 contract tests, the nine-mode `native_diagnostics` suite (10.84 s), `product_bundle_boundary` plus controls, `diagnostics_evidence_contract`, `replay_evidence_contract`, `host_diagnostics`, and the docs gate.

---

_Verified: 2026-12-10T01:33:21Z_
_Verifier: Claude (gsd-verifier)_
