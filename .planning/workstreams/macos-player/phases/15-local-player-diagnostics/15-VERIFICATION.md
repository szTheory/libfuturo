---
phase: 15-local-player-diagnostics
verified: 2026-12-10T00:31:36Z
status: human_needed
score: 13/13 must-have truths verified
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
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/diagnostics_evidence.py
  - tests/installed-macos-host/run-native-diagnostics.sh
  - tests/installed-macos-host/test_diagnostics_evidence.py
covered_digest: "v4:sha256:8097cfb35c04b2d9ee9fb6a38b48ce6de238bea9d9690d588a93648e854904ee"
behavior_unverified: 0
overrides_applied: 0
human_verification:
  - test: "In the installed player, start a capture with content loaded and observe the Game menu and footer at start, while recording, after Stop, and with audio muted while recording."
    expected: "The Game menu shows Start Diagnostics when idle and Stop Diagnostics while recording; the footer reads `● Diagnostics: Recording` only while active, placed before the trailing `Audio: On|Muted` suffix, with no clipping at the minimum window size; the battery-save warning still shows the indicator when present."
    why_human: "The native journey asserts menu enablement and footer strings, but rendered pixel layout/wrapping and visual appearance are not captured (15-UI-REVIEW recorded no screenshots; native AppKit has no browser/Playwright route)."
  - test: "Start a capture, then close the main window with the red close button (not Cmd-Q) and inspect the revealed bundle."
    expected: "The capture finalizes to status `complete`, INCOMPLETE and events.jsonl are gone, and Finder opens the bundle."
    why_human: "The `close-finalize` journey proves finalize-before-`_closeReady`, but under LF_MACOS_HOST_TESTING revealDiagnosticsBundleURL: returns success without calling activateFileViewerSelectingURLs:, so the real Finder reveal path is not exercised automatically."
  - test: "Force a reveal failure (or inspect the code path) and confirm the reveal-failure alert is presented after an active sheet dismisses."
    expected: "The `Diagnostics saved` reveal-failure alert appears with a single Dismiss Error button and is not silently dropped behind an existing write-failure alert."
    why_human: "Test mode always reports reveal success by design, so the reveal-failure branch is code-reviewed only (documented limitation in 15-REVIEW-DISPOSITION.md)."
---

# Phase 15: Local Player Diagnostics Verification Report

**Phase Goal:** A user can collect a bounded report from their own playback in the installed macOS player, inspect it locally before deciding to share it, and recover the available evidence if the player exits unexpectedly.
**Verified:** 2026-12-10T00:31:36Z
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A bounded capture produces a private 0700 bundle directory with 0600 files, a one-JSON-object-per-line sidecar, an atomic finalize that leaves no INCOMPLETE marker, and a status-recording manifest that survives an interrupt. | ✓ VERIFIED | `LFHostDiagnostics.m:527-590` (mkdir 0700, O_EXCL/O_NOFOLLOW 0600, `events.jsonl`, recording manifest + INCOMPLETE, atomic `lf_diag_write_atomic`); `ctest -R '^host_diagnostics$'` passes; `native_diagnostics` interrupt mode asserts recording status + INCOMPLETE + events.jsonl + no summary/events.json. |
| 2 | Ordinary playback records nothing and allocates nothing, while the observer seam is compiled into the shipped product and stays off until an observer is installed and active. | ✓ VERIFIED | `LFHostSession.m:23-44` observer macro only fires when `_diagnosticsObserver != nil`; `LFHostApplication.m` installs the observer only at capture start and clears it on finalize. Product compile record carries `LF_HOST_DIAGNOSTICS` (`check-product-boundary.py:520`), asserted by `product_bundle_boundary`. |
| 3 | The product ships the frame PNG and SHA-256 capture path with no LF_MACOS_HOST_TESTING macro, so the capture capability is available without test-only seams. | ✓ VERIFIED | `product_bundle_boundary` compile-record check rejects every test definition in the product records and requires `LF_HOST_DIAGNOSTICS` on `LFHostDiagnostics.m` (`check-product-boundary.py:516-523`); `ctest -R '^product_bundle_boundary$'` passes. |
| 4 | A toggling Start/Stop Diagnostics item sits in the Game menu after Pause, off by default, disabled until a session is Ready, and enabled only while able to start or stop. | ✓ VERIFIED | `LFHostApplication.m:3222-3226` adds the item after Pause under `LF_HOST_DIAGNOSTICS`; `validateMenuItem:` retitles at `:3963-3971`; `canStartDiagnostics`/`canStopDiagnostics` at `:3948-3956`. Native success/start-failure journeys assert enablement. |
| 5 | While recording, the footer status label appends the recording segment with the reserved width and the battery-save warning still shows the indicator; the menu retitles, and stop/finalize/reveal is announced. | ✓ VERIFIED | `LFHostApplication.m:2697-2702` inserts `● Diagnostics: Recording` before the trailing `Audio:` suffix; `:2823-2835` appends for the battery warning; `maximumAudioFooterWidth` measures muted+recording (`:2773-2777`); native success journey asserts ordering and width. |
| 6 | Start, write, and reveal failures surface the exact approved alerts with a single Dismiss Error button, and every stop path (user, limit, open-new-content, quit) finalizes and reveals without leaving a normal quit marked incomplete. | ✓ VERIFIED | `LFHostApplication.m:5044-5103` finalize → reveal → announce; exact alert templates in `presentDiagnosticsAlert:` with one `Dismiss Error`; `applicationShouldTerminate:` finalizes above the `_closeReady` early return (`:8664-8693`, CR-02 fix). `native_diagnostics` covers success/limit/write-failure/interrupt/start-failure/quit-finalize/close-finalize/open-while-recording and asserts no INCOMPLETE on clean paths. |
| 7 | A supervised native journey exercises success, limit, write-failure, interrupt, and start-failure outcomes through the installed test host. | ✓ VERIFIED | `run-native-diagnostics.sh:314-355` runs success, limit, write-failure, interrupt, start-failure, quit-finalize, close-finalize, open-while-recording; `ctest -R '^native_diagnostics$'` passes in 8.72 s. |
| 8 | A bundle a user could open in Finder is accepted or rejected by one verifier against the manifest schema, the fixed summary-template lines, the versioned event/frame shape, bounds, private modes, and the complete-vs-incomplete distinction. | ✓ VERIFIED | `diagnostics_evidence.py` `verify_bundle`; `python3 -B test_diagnostics_evidence.py` runs 50 tests OK; `ctest -R '^diagnostics_evidence_contract$'` passes. |
| 9 | Any bundle that leaks a content filename or path, home path, credential, unrelated machine identifier, or raw ROM/save bytes is rejected, and a 64-hex digest is the only accepted user-content identity. | ✓ VERIFIED | Digest masking before identifier scan at `diagnostics_evidence.py:568-572` (CR-01 fix), contract test `test_sha256_digit_run_is_not_a_machine_identifier`; privacy scanner rejects each category. |
| 10 | Automated contract checks reject each bound violation, a malformed or foreign entry, and a privacy sentinel, and tell an incomplete capture apart from a completed one. | ✓ VERIFIED | 50-test suite includes per-image/event/bundle byte bounds, unknown event/status, symlinked entry, missing manifest, summary order, raw sentinel, and complete-vs-interrupted cases. |
| 11 | The shipped product binary contains the diagnostics controls and approved copy, rejects the test arguments, compiles LFHostDiagnostics.m with LF_HOST_DIAGNOSTICS and no test macro. | ✓ VERIFIED | `check-product-boundary.py:369-430` requires copy/selectors, rejects `--test-diagnostics` and all `FORBIDDEN_ARGUMENTS` as byte strings, and validates the compile record; product parser is inside `#if defined(LF_MACOS_HOST_TESTING)` (`LFHostApplication.m:9375`). Tests `product_bundle_boundary` + `_controls` pass. |
| 12 | The product binary links neither a system screen-capture framework nor a network/socket surface. | ✓ VERIFIED | `CAPTURE_SYMBOL_MARKERS` (ScreenCaptureKit, CGDisplayStream, AVCaptureScreenInput) and `NETWORK_SYMBOL_MARKERS` (nw_listener, CFNetwork, NSURLSession, `_socket`, …) asserted absent (`check-product-boundary.py:79-97,200-225`); `product_bundle_boundary` passes. |
| 13 | Maintainer documentation states the off-by-default control, the local bundle path, the reused bounds, the SHA-256 generic content identity, and the no-upload/no-screen-capture/no-background-capture guarantees. | ✓ VERIFIED | `docs/native-macos-host.md:364-392`; docs gate `./scripts/check-macos-player.sh --docs` returned `product_documentation: result=pass`. |

**Score:** 13/13 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/macos-host/LFHostDiagnostics.h` | Stop-reason enum, writer API, production-visible bounds | ✓ VERIFIED | 97 lines; full writer interface, test-only seam under `LF_MACOS_HOST_TESTING`. |
| `src/macos-host/LFHostDiagnostics.m` | Bounded private writer, JSONL sidecar, frame/PNG writes, atomic finalize, INCOMPLETE, per-file/session caps | ✓ VERIFIED | 1000+ lines; incremental single-line `write()` per event (`:808`), fsync atomic writes, 0700/0600, bounds. |
| `src/macos-host/LFHost.h` | Production observer typedef/enum/setter | ✓ VERIFIED | `LFHostDiagnosticsObserver` at `:68` and `setDiagnosticsObserver:` under `LF_HOST_DIAGNOSTICS` (`:134-142`). |
| `src/macos-host/LFHostSession.m` | Widened observer macro + content digest | ✓ VERIFIED | Dual-slot macro (`:23-44`), content digest retained at open (`:177`, `:1922`). |
| `src/macos-host/LFHostApplication.m` | Menu toggle, footer, alerts, reveal, lifecycle finalize, `--test-diagnostics`, frame wiring | ✓ VERIFIED | All regions present and wired; test route only under `LF_MACOS_HOST_TESTING`. |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Headless end-to-end writer test | ✓ VERIFIED | `host_diagnostics` CTest passes. |
| `tests/installed-macos-host/diagnostics_evidence.py` | Verifier, bounds, redaction scanner | ✓ VERIFIED | 30 KB verifier; digest masking fix at `:568-572`. |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Regression contract | ✓ VERIFIED | 50 tests OK. |
| `tests/installed-macos-host/run-native-diagnostics.sh` | Supervisor journeys | ✓ VERIFIED | 8 modes, all asserted. |
| `tests/installed-macos-host/check-product-boundary.py` | Positive/negative product assertions | ✓ VERIFIED | Copy/method/compile/linkage assertions + calibrations. |
| `docs/native-macos-host.md` | Local diagnostics section | ✓ VERIFIED | Lines 364-392, docs gate green. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `LFHostSession.m` | `LFHost.h` | `setDiagnosticsObserver:` invoked by `LF_HOST_SESSION_OBSERVE` | ✓ WIRED | Macro at `:23-44`; setter at `:471-480`. |
| `LFHostDiagnostics.m` | `CMakeLists.txt` | `LF_HOST_DIAGNOSTICS` compile definition | ✓ WIRED | Product compile record asserted; boundary test green. |
| `LFHostApplication.m` | `LFHostDiagnostics.m` | `toggleDiagnostics:` drives writer | ✓ WIRED | `:4732`, `:5044`; app never writes bundle files directly. |
| `LFHostApplication.m` | `LFHostSession.m` | observer installed at capture start | ✓ WIRED | `setDiagnosticsObserver:` on start, `nil` on finalize. |
| `run-native-diagnostics.sh` | `LFHostApplication.m` | `--test-diagnostics` route + result sentinel | ✓ WIRED | `:314-355`; result sentinel `lf_write_diagnostics_test_result`. |
| `diagnostics_evidence.py` | `LFHostDiagnostics.m` | shared record shape/manifest/summary/bounds | ✓ WIRED | Verifier mirrors writer; 50 tests green. |
| `check-product-boundary.py` | `docs/native-macos-host.md` | docs gate required text | ✓ WIRED | `--docs` passes. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `LFHostDiagnostics.m` events | `event` dict | App adapter maps real `LFHostSessionEvent` callbacks | Yes | ✓ FLOWING |
| `LFHostDiagnostics.m` frames | `rgba` | Presented frame `displaySurface.rgbaBytes` / `captureProductionViewForFrame` | Yes | ✓ FLOWING |
| `manifest.json` content | `_contentDigest`/`_contentByteLength` | Retained at session open from the selected content | Yes | ✓ FLOWING |
| `diagnostics_evidence.py` verify | bundle files | Reads on-disk bundle emitted by writer | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Bundle verifier contract | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | Ran 50 tests, OK | ✓ PASS |
| Native installed-player journeys | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$'` | 1/1 passed (8.72 s) | ✓ PASS |
| Product boundary + controls | `ctest -R '^(product_bundle_boundary\|product_bundle_boundary_controls)$'` | 2/2 passed | ✓ PASS |
| Diagnostics evidence CTest | `ctest -R '^diagnostics_evidence_contract$'` | passed | ✓ PASS |
| Headless writer | `ctest -R '^host_diagnostics$'` | passed | ✓ PASS |
| Docs gate | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probes exist for this phase; not applicable.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| DIAG-01 | 15-01, 15-02, 15-03, 15-04 | Explicit start/stop bounded local session; inspectable bundle with summary, versioned events, identity, failure details, selected evidence | ✓ SATISFIED | Menu toggle, writer, verifier, docs, boundary, native journeys. |
| DIAG-02 | 15-01, 15-02, 15-03 | Incremental events survive abnormal exit; best-effort incomplete evidence | ✓ SATISFIED | JSONL sidecar written per event, INCOMPLETE marker, interrupt/write-failure journeys. |
| PRIV-01 | 15-01, 15-02, 15-03, 15-04 | Excludes ROM/save bytes, raw paths, credentials, unrelated identifiers; digest identity; local until shared | ✓ SATISFIED | Verifier redaction scanner + CR-01 fix; product no capture/network linkage; docs. |

No ORPHANED requirements: all requirement IDs mapped to Phase 15 in `REQUIREMENTS.md` appear in plan `requirements` fields.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| — | — | No unreferenced `TBD`/`FIXME`/`XXX` debt markers in covered files | — | The only `XXXXXX` matches are `mktemp` templates. |
| `.planning/workstreams/macos-player/ROADMAP.md` | 87-100 | Phase 15 shows "3/4 plans executed" and 15-04 unchecked | ℹ️ Info | Stale bookkeeping: 15-04-SUMMARY.md is `status: complete` and its commits (`ac7da3a..636ad76`) exist. Bookkeeping only; no code gap. |

### Human Verification Required

1. **Installed-player visual state (start/recording/stop, muted+recording)**
   - Test: Start a capture with content loaded; observe the Game menu and footer at start, while recording, after Stop, and with audio muted while recording.
   - Expected: `Start Diagnostics` idle / `Stop Diagnostics` recording; `● Diagnostics: Recording` only while active, before the trailing `Audio: On|Muted` suffix, no clipping at minimum width; battery-save warning keeps its indicator.
   - Why human: The UI review captured no screenshots; native AppKit has no browser route, and pixel layout/wrapping is not asserted automatically.

2. **Real Finder reveal on normal window close**
   - Test: Start a capture, close the window with the red close button, inspect the revealed bundle.
   - Expected: status `complete`, no INCOMPLETE/events.jsonl, Finder opens the bundle.
   - Why human: `close-finalize` proves finalize ordering, but test mode returns reveal success without calling `activateFileViewerSelectingURLs:`.

3. **Reveal-failure alert branch**
   - Test: Force a reveal failure or inspect the queued-alert path.
   - Expected: The reveal-failure alert appears with one Dismiss Error button and is not dropped behind an existing alert.
   - Why human: Test mode always reports reveal success by design; the branch is code-reviewed only.

### Gaps Summary

No goal-blocking gaps. All four plans' must-have truths are present and wired in source, the code-review critical/warning fixes are independently confirmed in code (CR-01 digest masking at `diagnostics_evidence.py:568-572`; CR-02 finalize above `_closeReady` at `LFHostApplication.m:8664-8693`; WR-01 event mapping at `LFHostApplication.m:4850-4990`; EXTRA-01 reveal suppression under `LF_MACOS_HOST_TESTING` at `LFHostApplication.m:5284-5297`), and every required automated check re-ran green. The remaining items are human-only visual/Finder verification, so the phase is `human_needed`, not `gaps_found`.

---

_Verified: 2026-12-10T00:31:36Z_
_Verifier: Claude (gsd-verifier)_
