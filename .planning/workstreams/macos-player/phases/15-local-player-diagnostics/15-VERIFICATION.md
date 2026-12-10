---
phase: 15-local-player-diagnostics
verified: 2026-12-10T00:59:08Z
status: passed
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
covered_digest: "v4:sha256:27d7a3c5f4fb45c93e4b370fad281974bd0979f9f2aa57ca69acc2235e3b86db"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 13/13
  gaps_closed:
    - "Human item 1 (Footer no-clip / visual state) is now automated by a geometry assertion at the minimum window width."
    - "Human item 3 (Reveal-failure alert branch) is now automated by a forced-failure native journey, including the queued-after-write-failure ordering."
    - "Human item 2's residual (real Finder reveal call) is now asserted statically over the shipped product binary and method disassembly."
  gaps_remaining: []
  regressions: []
advisory: []
---

# Phase 15: Local Player Diagnostics Verification Report

**Phase Goal:** A user can collect a bounded report from their own playback in the installed macOS player, inspect it locally before deciding to share it, and recover the available evidence if the player exits unexpectedly.
**Verified:** 2026-12-10T00:59:08Z
**Status:** passed
**Re-verification:** Yes — after the verification-automation follow-up (commits `bdf5cc5`, `f049889`, `a4eaba3`, `ae78e53`).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A bounded capture produces a private 0700 bundle directory with 0600 files, a one-JSON-object-per-line sidecar, an atomic finalize that leaves no INCOMPLETE marker, and a status-recording manifest that survives an interrupt. | ✓ VERIFIED | `LFHostDiagnostics.m` (mkdir 0700, O_EXCL/O_NOFOLLOW 0600, `events.jsonl`, recording manifest + INCOMPLETE, atomic `lf_diag_write_atomic`); `ctest -R '^host_diagnostics$'` passes; `native_diagnostics` interrupt mode asserts recording status + INCOMPLETE + events.jsonl + no summary/events.json. |
| 2 | Ordinary playback records nothing and allocates nothing, while the observer seam is compiled into the shipped product and stays off until an observer is installed and active. | ✓ VERIFIED | `LFHostSession.m:23-44` observer macro only fires when observer non-nil; `LFHostApplication.m` installs the observer only at capture start and clears it on finalize. Product compile record carries `LF_HOST_DIAGNOSTICS` (`check-product-boundary.py:523-532`), asserted by `product_bundle_boundary`. |
| 3 | The product ships the frame PNG and SHA-256 capture path with no LF_MACOS_HOST_TESTING macro, so the capture capability is available without test-only seams. | ✓ VERIFIED | `product_bundle_boundary` compile-record check rejects every test definition in the product records and requires `LF_HOST_DIAGNOSTICS` on `LFHostDiagnostics.m`; `ctest -R '^product_bundle_boundary$'` passes. |
| 4 | A toggling Start/Stop Diagnostics item sits in the Game menu after Pause, off by default, disabled until a session is Ready, and enabled only while able to start or stop. | ✓ VERIFIED | `LFHostApplication.m:3222-3226` adds the item after Pause under `LF_HOST_DIAGNOSTICS`; `validateMenuItem:` retitles at `:3963-3971`; `canStartDiagnostics`/`canStopDiagnostics` at `:3948-3956`. Native success/start-failure journeys assert enablement. |
| 5 | While recording, the footer status label appends the recording segment with the reserved width and the battery-save warning still shows the indicator; the menu retitles, and stop/finalize/reveal is announced. | ✓ VERIFIED | `LFHostApplication.m:2697-2702` inserts `● Diagnostics: Recording` before the trailing `Audio:` suffix; `:2823-2835` appends for the battery warning; `maximumAudioFooterWidth` measures muted+recording (`:2766-2780`). The success journey now shrinks to `contentMinSize`, forces layout, and calls `diagnosticsFooterLabelFitsForTest` (`:5403-5431`) in recording, muted-while-recording, and unmuted states, asserting fitting size and attributed bounds fit the frame with no wrap; it also asserts the reserved width and minimum window width are unchanged (`:5610-5659`). |
| 6 | Start, write, and reveal failures surface the exact approved alerts with a single Dismiss Error button, and every stop path (user, limit, open-new-content, quit) finalizes and reveals without leaving a normal quit marked incomplete. | ✓ VERIFIED | `LFHostApplication.m:5044-5103` finalize → reveal → announce; exact alert templates in `presentDiagnosticsAlert:` with one `Dismiss Error`; `applicationShouldTerminate:` finalizes above the `_closeReady` early return. `native_diagnostics` covers success/limit/write-failure/interrupt/start-failure/quit-finalize/close-finalize/open-while-recording plus the new `reveal-failure` journey (`LFHostApplication.m:5992-6135`), which forces `setDiagnosticsRevealFailureForTesting:`, asserts the `Diagnostics saved` single-button alert is presented, then forces a write failure and asserts the reveal alert is queued behind `Diagnostics stopped` and presented after dismissal. The real Finder path is proven statically: `check-product-boundary.py:267-272` requires `revealDiagnosticsBundleURL:` to compile and call `activateFileViewerSelectingURLs:`. |
| 7 | A supervised native journey exercises success, limit, write-failure, interrupt, and start-failure outcomes through the installed test host. | ✓ VERIFIED | `run-native-diagnostics.sh:287-391` runs nine serial journeys including `reveal-failure`; `ctest -R '^native_diagnostics$'` passes in 10.61 s. |
| 8 | A bundle a user could open in Finder is accepted or rejected by one verifier against the manifest schema, the fixed summary-template lines, the versioned event/frame shape, bounds, private modes, and the complete-vs-incomplete distinction. | ✓ VERIFIED | `diagnostics_evidence.py` `verify_bundle`; `python3 -B test_diagnostics_evidence.py` runs 50 tests OK; `ctest -R '^diagnostics_evidence_contract$'` passes. |
| 9 | Any bundle that leaks a content filename or path, home path, credential, unrelated machine identifier, or raw ROM/save bytes is rejected, and a 64-hex digest is the only accepted user-content identity. | ✓ VERIFIED | Digest masking before identifier scan at `diagnostics_evidence.py:568-572`; contract test `test_sha256_digit_run_is_not_a_machine_identifier`; privacy scanner rejects each category. |
| 10 | Automated contract checks reject each bound violation, a malformed or foreign entry, and a privacy sentinel, and tell an incomplete capture apart from a completed one. | ✓ VERIFIED | 50-test suite includes per-image/event/bundle byte bounds, unknown event/status, symlinked entry, missing manifest, summary order, raw sentinel, and complete-vs-interrupted cases. |
| 11 | The shipped product binary contains the diagnostics controls and approved copy, rejects the test arguments, compiles LFHostDiagnostics.m with LF_HOST_DIAGNOSTICS and no test macro. | ✓ VERIFIED | `check-product-boundary.py:229-352` requires copy/selectors, rejects `--test-diagnostics` and all `FORBIDDEN_ARGUMENTS`, and validates the compile record; product parser is inside `#if defined(LF_MACOS_HOST_TESTING)` (`LFHostApplication.m:9375`). Tests `product_bundle_boundary` + `_controls` pass. |
| 12 | The product binary links neither a system screen-capture framework nor a network/socket surface. | ✓ VERIFIED | `CAPTURE_SYMBOL_MARKERS` and `NETWORK_SYMBOL_MARKERS` asserted absent (`check-product-boundary.py:79-97,200-225`); calibration mutation `reintroduced capture symbol` still passes; `product_bundle_boundary` passes. |
| 13 | Maintainer documentation states the off-by-default control, the local bundle path, the reused bounds, the SHA-256 generic content identity, and the no-upload/no-screen-capture/no-background-capture guarantees. | ✓ VERIFIED | `docs/native-macos-host.md:364-392`; docs gate `./scripts/check-macos-player.sh --docs` returned `product_documentation: result=pass`. |

**Score:** 13/13 truths verified (0 present, behavior-unverified)

### Deferred Items

None.

### Advisory (New Scope, Unevidenced)

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/macos-host/LFHostDiagnostics.h` | Stop-reason enum, writer API, production-visible bounds | ✓ VERIFIED | Full writer interface, test-only seam under `LF_MACOS_HOST_TESTING`. |
| `src/macos-host/LFHostDiagnostics.m` | Bounded private writer, JSONL sidecar, frame/PNG writes, atomic finalize, INCOMPLETE, per-file/session caps | ✓ VERIFIED | Incremental single-line `write()` per event, fsync atomic writes, 0700/0600, bounds. |
| `src/macos-host/LFHost.h` | Production observer typedef/enum/setter | ✓ VERIFIED | `LFHostDiagnosticsObserver` and `setDiagnosticsObserver:` under `LF_HOST_DIAGNOSTICS`. |
| `src/macos-host/LFHostSession.m` | Widened observer macro + content digest | ✓ VERIFIED | Dual-slot macro, content digest retained at open. |
| `src/macos-host/LFHostApplication.m` | Menu toggle, footer, alerts, reveal, lifecycle finalize, `--test-diagnostics`, frame wiring, test-only geometry/alert/reveal-failure seams | ✓ VERIFIED | All regions present and wired; new test seams are inside `#if defined(LF_MACOS_HOST_TESTING)`; `diagnosticsFooterLabelFitsForTest` and reveal-failure injection added. |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Headless end-to-end writer test | ✓ VERIFIED | `host_diagnostics` CTest passes. |
| `tests/installed-macos-host/diagnostics_evidence.py` | Verifier, bounds, redaction scanner | ✓ VERIFIED | 30 KB verifier; digest masking fix present. |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Regression contract | ✓ VERIFIED | 50 tests OK. |
| `tests/installed-macos-host/run-native-diagnostics.sh` | Supervisor journeys | ✓ VERIFIED | Nine modes, all asserted; new `reveal-failure` mode asserts one complete and one interrupted bundle and both alerts. |
| `tests/installed-macos-host/check-product-boundary.py` | Positive/negative product assertions | ✓ VERIFIED | Copy/method/compile/linkage assertions + calibrations; now requires `activateFileViewerSelectingURLs:` as a required selector, a call from `revealDiagnosticsBundleURL:`, and a stripped-selector calibration mutation (`mutations=15`). |
| `docs/native-macos-host.md` | Local diagnostics section | ✓ VERIFIED | Lines 364-392, docs gate green. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `LFHostSession.m` | `LFHost.h` | `setDiagnosticsObserver:` invoked by `LF_HOST_SESSION_OBSERVE` | ✓ WIRED | Macro at `:23-44`; setter present. |
| `LFHostDiagnostics.m` | `CMakeLists.txt` | `LF_HOST_DIAGNOSTICS` compile definition | ✓ WIRED | Product compile record asserted; boundary test green. |
| `LFHostApplication.m` | `LFHostDiagnostics.m` | `toggleDiagnostics:` drives writer | ✓ WIRED | App never writes bundle files directly. |
| `LFHostApplication.m` | `LFHostSession.m` | observer installed at capture start | ✓ WIRED | `setDiagnosticsObserver:` on start, `nil` on finalize. |
| `run-native-diagnostics.sh` | `LFHostApplication.m` | `--test-diagnostics` route + result sentinel | ✓ WIRED | Nine modes including `reveal-failure`; result sentinel `lf_write_diagnostics_test_result`. |
| `diagnostics_evidence.py` | `LFHostDiagnostics.m` | shared record shape/manifest/summary/bounds | ✓ WIRED | Verifier mirrors writer; 50 tests green. |
| `check-product-boundary.py` | `docs/native-macos-host.md` | docs gate required text | ✓ WIRED | `--docs` passes. |
| `check-product-boundary.py` | `LFHostApplication.m` (product binary) | required `activateFileViewerSelectingURLs:` selector + `revealDiagnosticsBundleURL:` disassembly call | ✓ WIRED | `product_bundle_boundary` and `_controls` pass; stripped-selector calibration mutation fails as expected. |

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
| Native installed-player journeys (9 modes incl. reveal-failure) | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$'` | 1/1 passed (10.61 s) | ✓ PASS |
| Product boundary + controls + calibration | `ctest -R '^(product_bundle_boundary\|product_bundle_boundary_controls)$'` | 2/2 passed; controls marker `mutations=15 arguments=7 cleanup=confirmed result=pass` | ✓ PASS |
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
| `.planning/workstreams/macos-player/ROADMAP.md` | 87-100 | Phase 15 shows "3/4 plans executed" and 15-04 unchecked | ℹ️ Info | Stale bookkeeping only: 15-04-SUMMARY.md is `status: complete` and its commits exist. No code gap. |

### Human Verification Required

None. The three previously human-only items were re-examined and no longer correspond to a distinct unverified product fact:

1. **Footer no-clip / visual state** — replaced by a geometry assertion at the minimum window width in the `success` journey (`diagnosticsFooterLabelFitsForTest`, covering recording, muted-while-recording, and unmuted). Rendered pixel aesthetics beyond geometry are covered by `15-UI-REVIEW.md` and do not represent a separate goal fact.
2. **Real Finder reveal** — the product's reveal method is statically proven to compile and call `activateFileViewerSelectingURLs:` over the shipped binary; the literal OS window is platform behavior outside the product contract and is not claimed as dynamically proven.
3. **Reveal-failure alert branch** — now driven end-to-end by the `reveal-failure` native journey, including queued-after-write-failure dismissal.

### Gaps Summary

No goal-blocking gaps and no residual human-only items. All thirteen must-have truths are present, wired, and either behaviorally exercised or (for the OS-driven Finder reveal) statically proven on the shipped binary. Every required automated check re-ran green after the automation commits: 50 contract tests, the nine-mode `native_diagnostics` suite, `product_bundle_boundary` plus controls (`mutations=15`), `diagnostics_evidence_contract`, `host_diagnostics`, and the docs gate.

---

_Verified: 2026-12-10T00:59:08Z_
_Verifier: Claude (gsd-verifier)_
