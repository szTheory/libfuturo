# Phase 15: Code Review Disposition

**Disposed:** 2026-12-09
**Source review:** `15-REVIEW.md` (status: issues_found)
**Additional source:** `15-UI-REVIEW.md` (UI contract deviations UI-1..UI-3)
**Result:** 18 of 18 findings fixed, 0 not fixed.

Every fix was committed atomically. Verification ran in the main checkout
(`build/macos-player-nes`) after the final change.

| Finding | Severity | Outcome | Commit | Notes |
|---------|----------|---------|--------|-------|
| CR-01 | Critical | fixed | `9741e71` | Mask 64-hex digests before the machine-identifier/mac/ipv4 scan; contract test uses content and frame digests carrying a 12-digit run. |
| CR-02 | Critical | fixed | `31028e5` | Finalize above the `_closeReady` early return; new `close-finalize` native journey closes the window (not `NSApp terminate:`) and asserts a complete bundle with no INCOMPLETE. |
| WR-01 | Warning | fixed | `92859a2` | Adapter mirrors the Phase 14 replay mapping (audio frame == advance id, host callback ids, invalidation uses frame.sequence, advance-completed keeps the ordinal, per-frame frame-output). Verifier asserts the audio/callback invariants. |
| WR-02 | Warning | fixed | `a046425` | `maximumAudioFooterWidth` now measures muted+recording. |
| WR-03 | Warning | fixed | `36e305b` | Finalize and clear the observer before `_session = nil` on `PlaybackStopped`. |
| WR-04 | Warning | fixed | `e3db16d` | Dispatched stop finalize is bound to the captured writer instance and skips if the current writer differs. |
| WR-05 | Warning | fixed | `c7d724d` | Real frame open/write failures set `_active = NO` and close the events descriptor; the app abandons an interrupted write failure instead of passing the invalid `recording` status. Unit case fails a frame write through the injector and asserts inactivity. |
| WR-06 | Warning | fixed | `e3a5dff` | Existing components at or under the app-owned root must be real directories; symlinks are rejected. Test-override roots are unaffected. |
| WR-07 | Warning | fixed | `f37edef` | Writer state is read/cleared under `@synchronized` and retained locally across appends/captures; `LFHost.h` documents that input-received may arrive on the caller's thread. Deviation: chose the synchronized-access alternative; documented the actual delivery contract rather than claiming all callbacks are on the owner queue. |
| IN-01 | Info | fixed | `e7c1385` | Removed `_diagnosticsLastStatus`, `_diagnosticsTestBundleVerified`, `_diagnosticsTestEventsBefore`, and `LFHostDiagnostics._finalized`. |
| IN-02 | Info | fixed | `f593a4c` | Every `verify_bundle` invocation passes `--content-sentinel "$(basename "$FIXTURE")"`. |
| UI-1 | Warning (UI) | fixed | `dbcc3f3` | `summary.txt` wraps logical lines at 80 columns; verifier reproduces the algorithm; Python and native tests assert no physical line exceeds 80. |
| UI-2 | Warning (UI) | fixed | `0dbd655` | `● Diagnostics: Recording` is inserted before the trailing `Audio: On\|Muted`; battery-warning (no Audio suffix) still appends. Native journey asserts the segment precedes Audio. |
| UI-3 | Warning (UI) | fixed | `e5308da` | Reveal precedes the clean/limit announcement, which posts only on reveal success; a second failure alert is queued and presented after the current sheet dismisses. |
| EXTRA-01 (coordinator) | User-reported | fixed | `0f27d03` | Under `LF_MACOS_HOST_TESTING`, reveal invokes the recorder and returns success without calling `activateFileViewerSelectingURLs:`; product behavior unchanged. Success journey asserts a reveal was recorded. `run-native-diagnostics.sh` removes only its run-owned scratch root on success. |

## Verification

- `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` — 50 tests OK.
- `cmake --build build/macos-player-nes --target installed_macos_host libfuturo_player native_smoke_supervisor --parallel 2` — clean.
- `cmake --build build/macos-player-nes --target sign_libfuturo_player --parallel 2` — required to refresh the product bundle signature after the relink (stale-signature failures were packaging, not source).
- `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics|product_bundle_boundary|product_bundle_boundary_controls)$'` — 3/3 passed.
- `./scripts/check-macos-player.sh --docs` — `product_documentation: result=pass`.
- `host_diagnostics` — passed (included in local verification of WR-05/UI-1).

## Remaining limitations

- No finding was left unfixed.
- CR-02's close path is covered by the new `close-finalize` journey. The
  reveal-failure *failure* branch is now driven by the `reveal-failure` native
  journey: test mode forces the failure through a test-only injector, asserts
  the single-button `Diagnostics saved` alert is presented and not silently
  dropped, and exercises the queued-after-write-failure ordering by dismissing
  the first sheet and asserting the queued alert presents. Test mode still
  suppresses the real `activateFileViewerSelectingURLs:` call, so the shipped
  product path is proven statically by `check-product-boundary.py` (positive
  selector + reveal-method disassembly assertion), not by launching Finder.
- The footer no-clip item is now a geometry assertion
  (`diagnosticsFooterLabelFitsForTest`) in the `success` journey, including the
  muted-while-recording state and an unchanged minimum content width. Rendered
  pixel appearance and an actual Finder window opening remain genuinely human
  checks.
- WR-06's symlink rejection applies only to the app-owned Application Support subtree; test-override roots intentionally bypass it so runs under `/var` (a symlink on macOS) still work.

## Cross-phase integration fixes (Phase 14 contract)

A post-execution integration check compared Phase 14's replay contract
(`tests/installed-macos-host/replay_evidence.py`, producer at
`src/macos-host/LFHostApplication.m:3324-3364`) with the Phase 15 diagnostics
adapter and verifier. Four warnings were fixed; all source + verifier + native
assertions landed together.

| Finding | Severity | Outcome | Fix |
|---------|----------|---------|-----|
| W1 | Warning | fixed | The diagnostics capture allocates one host-callback id for the render-started/render-completed pair, passes it to the app-frame write, and uses one timestamp for the app frame and its render-completed event. The verifier now requires a non-null callback on render events, a positive app-frame callback, and an exact app-frame ↔ render-completed tuple match. The success journey asserts the same link natively. |
| W2 | Warning | fixed | The start path reports `_session.diagnosticsProfileIdentity` (profile_id · core_id · build_id, nil components omitted) instead of a fixed NES string. A session-level test proves the formatter uses real profile fields and is not pinned to NES; the verifier accepts a manifest naming a different profile; the success journey asserts `manifest.profile` equals the session identity. |
| W3 | Warning | fixed | The presentation handler no longer emits a duplicate `frame-output`; each completed advance carries exactly one, matching Phase 14. The verifier rejects duplicate lifecycle/frame-output events for the same advance. |
| W4 | Warning | fixed | The adapter samples `monotonic_ns` inside the same critical section that assigns `event_seq` and appends there, so sequence, file and time order stay non-decreasing. The verifier rejects out-of-order `monotonic_ns`. |

Residual limitation: a non-NES product route (A78/DMG/PAL) cannot be launched
from this experimental-NES build, so W2's derivation is proven by the
session-level formatter test plus the verifier's different-profile case rather
than a live non-NES capture. The `native_diagnostics` success journey still
asserts the derived NES identity end to end.

## Tracked tech debt

- The diagnostics adapter duplicates Phase 14's PNG encode, SHA-256 and event
  vocabulary implementations. Future direction: extract one shared bounded
  evidence helper used by both the replay and diagnostics producers, keeping the
  schemas separate.
