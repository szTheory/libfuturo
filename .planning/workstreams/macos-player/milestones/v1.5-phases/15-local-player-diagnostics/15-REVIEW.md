---
phase: 15-local-player-diagnostics
reviewed: 2026-12-09T23:46:06Z
depth: standard
files_reviewed: 14
files_reviewed_list:
  - src/macos-host/LFHostDiagnostics.h
  - src/macos-host/LFHostDiagnostics.m
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - src/macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostDiagnosticsTests.m
  - tests/installed-macos-host/diagnostics_evidence.py
  - tests/installed-macos-host/test_diagnostics_evidence.py
  - tests/installed-macos-host/run-native-diagnostics.sh
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/CMakeLists.txt
  - scripts/check-macos-player.sh
  - docs/native-macos-host.md
findings:
  critical: 2
  warning: 7
  info: 2
  total: 11
  necessity: 0
review_disposition: all_fixed
disposition_file: 15-REVIEW-DISPOSITION.md
status: issues_found
---

# Phase 15: Code Review Report

**Reviewed:** 2026-12-09T23:46:06Z
**Depth:** standard
**Files Reviewed:** 14
**Status:** issues_found

## Summary

Reviewed the Phase 15 local-player-diagnostics slice: the bounded writer (`LFHostDiagnostics`), the production observer seam and retained content digest in `LFHostSession`, the Game-menu/footer/alert/lifecycle wiring and `--test-diagnostics` driver in `LFHostApplication`, the bundle verifier and its contract test, the native journey script, the product-boundary additions, the doc/check-script additions, and the CMake registration.

The writer's privacy posture is generally sound: private directory checks, `O_NOFOLLOW`/`O_EXCL` writes, 0600 files, bounded event/frame/PNG/size limits, metadata-free PNG re-encoding, and no path/filename in the manifest. Two material defects were proven: (1) the verifier's machine-identifier regex falsely rejects any valid bundle whose SHA-256 digests contain a run of twelve decimal digits (measured ~2.7% per digest, roughly 5-18% per complete bundle), and (2) closing the window instead of using Cmd-Q bypasses diagnostics finalize because `applicationShouldTerminate:` returns `NSTerminateNow` on its `_closeReady` short-circuit before the finalize block, leaving an active capture `INCOMPLETE` despite the documented "normal quit" promise. Several lower-severity lifecycle, contract-fidelity, and width-reservation defects are also listed.

No `<structural_findings>` or external-reviewer evidence was supplied for this review.

## Narrative Findings (AI reviewer)

### Critical Issues

### CR-01: Verifier falsely rejects valid bundles whose SHA-256 contains a 12-digit run

**File:** `tests/installed-macos-host/diagnostics_evidence.py:104`
**Issue:** `_PRIVATE_IDENTIFIER` includes `(?<!\d)\d{12}(?!\d)`, and `_scan_text` (line 524) applies it to `manifest.json`, `summary.txt`, and `events.json`. Those documents necessarily contain 64-hex SHA-256 strings (content digest and every frame digest). A random 64-hex string contains a maximal 12-decimal-digit run about 2.7% of the time; with one content digest plus 2-6 frame digests, a complete bundle is falsely rejected as `privacy-machine-identifier` in roughly 5-18% of runs. An interrupted bundle is affected ~2.7% of the time via the content digest. Verified locally: `de.verify_bundle` on an otherwise valid fixture with digest `aaaa...aaaa123456789012` raises `ValueError: privacy-machine-identifier`, and a 20,000-digest sample measured a 2.67% false-reject rate. This is the evidence oracle for arbitrary user content, not just the fixed NES fixture, so legitimate captures are rejected as privacy leaks.
**Fix:** Strip/allowlist digest-shaped tokens before applying the identifier regex, e.g. in `_scan_text`:
```python
line_without_digests = _SHA256.sub("<digest>", line)
...
if _PRIVATE_IDENTIFIER.search(line_without_digests):
    raise ValueError("privacy-machine-identifier")
```
(apply the same masking before the MAC/IPv4 alternatives, or restrict those to non-digest contexts). Add a contract test whose content and frame digests contain a 12-digit run and assert the bundle verifies.

### CR-02: Window-close termination skips diagnostics finalize, leaving an active capture INCOMPLETE

**File:** `src/macos-host/LFHostApplication.m:8475`
**Issue:** `applicationShouldTerminate:` returns `NSTerminateNow` immediately when `_closeReady` is set, before the diagnostics finalize block at line 8481. In the normal red-button close path, `windowShouldClose:` starts the drain, `requestDrainWithCompletion:` sets `_closeReady = YES` (line 2396) and then invokes its completion that calls `performClose:`; the resulting termination therefore reaches `applicationShouldTerminate:` with `_closeReady == YES` and never finalizes the writer. The capture remains status `recording` with `INCOMPLETE` and `events.jsonl`, contradicting `docs/native-macos-host.md` ("a normal quit never leaves INCOMPLETE" per Plan 15-02) — only Cmd-Q (`terminate:` while `_closeReady` is NO) finalizes. The `quit-finalize` journey exercises `NSApp terminate:nil` directly, so it does not catch this path.
**Fix:** Move the diagnostics finalize above the `_closeReady` early return (it is idempotent because `finalizeDiagnosticsWithReason:` clears `_diagnosticsActive`), or finalize/abandon in `windowWillClose:`/`finishDrain` before `_closeReady` is set:
```objc
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
#if defined(LF_HOST_DIAGNOSTICS)
  if (_diagnosticsActive) { /* finalize as today, with reveal */ }
#endif
  if (_closeReady) { return NSTerminateNow; }
  ...
```
Add a journey that stops by closing the window (not `terminate:`) and asserts the bundle is complete with no `INCOMPLETE`.

### Warnings

### WR-01: Diagnostics adapter does not implement the pinned event derivation

**File:** `src/macos-host/LFHostApplication.m:4850`
**Issue:** Plans 15-01/15-02 pin the adapter's `guest_advance_id`/`guest_frame_sequence`/`host_callback_id` derivation to the Phase 14 replay mapping (implemented at `LFHostApplication.m:7320-7375`). The diagnostics adapter diverges: `audio-output`/`audio-submitted` pass `frame == nil`, so `guest_frame_sequence` is null instead of equal to `guest_advance_id` (line 4915); `audio-submitted` and `invalidation-scheduled` never set `host_callback_id` (always `nil`, line 4900/4915) so the field is always null; `invalidation-scheduled` uses the advance ordinal for `guest_advance_id` instead of `frame.sequence`; `advance-completed` uses `frame.sequence` for `guest_advance_id` while the replay report uses the advance ordinal; and the pinned second per-frame `frame-output` record is only emitted for selected checkpoints. `diagnostics_evidence.py` validates these fields only as nullable ints, so the divergence passes every test while producing evidence inconsistent with the Phase 14 contract.
**Fix:** Mirror the replay mapping (set `frameID = guestID` for audio events, add a `_diagnosticsHostCallbackSequence` counter for `audio-submitted`/`invalidation-scheduled`, set `guestID = frame.sequence` for `invalidation-scheduled`, keep the advance ordinal for `advance-completed`'s `guest_advance_id`), or update the pinned contract and verifier to the actual derivation. Add a verifier/unit assertion for at least `audio-output.guest_frame_sequence == guest_advance_id` and non-null `host_callback_id` for `audio-submitted`.

### WR-02: Footer width under-reserves the muted-while-recording case

**File:** `src/macos-host/LFHostApplication.m:2752`
**Issue:** `maximumAudioFooterWidth` measures `On` (not recording), `Muted` (not recording), and `On + "● Diagnostics: Recording"`, but never `Muted + "● Diagnostics: Recording"` — the widest combination. The recording segment is also appended to the muted footer (`updateAudioMuteControl`), so when the user mutes during a capture at the minimum window size the footer text exceeds the reserved minimum width and can clip the recording marker/audio suffix.
**Fix:** Add `_statusLabel.stringValue = [self audioFooterTextForMutedState:YES recording:YES]; const CGFloat mutedRecordingWidth = ceil(_statusLabel.fittingSize.width);` and include it in the `MAX(...)`.

### WR-03: Unexpected playback end leaves diagnostics recording with a nil session

**File:** `src/macos-host/LFHostApplication.m:4143`
**Issue:** On `LFHostSessionErrorPlaybackStopped`, `handlePlaybackEnd:` sets `_session = nil` (line 4161) without finalizing or clearing an active diagnostics capture. `_diagnosticsActive`/`_diagnosticsRecording` stay YES, the footer keeps showing `● Diagnostics: Recording`, the writer keeps its sidecar descriptor open, and no more events can arrive. Only a manual Stop or a later quit (Cmd-Q) finalizes it; the window-close path additionally hits CR-02. Plan 15-02 required reset on session reset.
**Fix:** Before `_session = nil`, mirror `beginOpenContentAtPath:`:
```objc
#if defined(LF_HOST_DIAGNOSTICS)
  if (_diagnosticsActive) {
    [self finalizeDiagnosticsWithReason:LFHostDiagnosticsStopUser
                                 status:@"complete"
                               announce:NO
                                 reveal:NO
                          clearObserver:YES];
  }
#endif
```

### WR-04: Dispatched limit/write-failure finalize is not bound to the writer it stopped

**File:** `src/macos-host/LFHostApplication.m:4925`
**Issue:** `diagnosticsDidReachStopReason:` sets `_diagnosticsActive = NO` and dispatches a main-queue block whose only guard is `if (self->_diagnostics == nil) return;`. If a new capture is started after the bound is reached but before the block runs (`canStartDiagnostics` becomes true as soon as `_diagnosticsActive` is cleared; the menu title is recomputed from it), the block finalizes the *new* writer with the old stop reason/status and clears its observer. The same guard would also mis-fire after a user Stop finalized a new capture.
**Fix:** Capture the instance to stop and compare:
```objc
LFHostDiagnostics *stopped = self->_diagnostics;
dispatch_async(dispatch_get_main_queue(), ^{
  if (stopped == nil || self->_diagnostics != stopped) { return; }
  ...
});
```

### WR-05: Frame-write failure leaves the writer active while the app finalizes with an invalid status

**File:** `src/macos-host/LFHostDiagnostics.m:907`
**Issue:** Real frame open/write failures call `recordStopReason:LFHostDiagnosticsStopWriteFailure` but (unlike `appendEvent:` at line 783 and the injected branch at line 843) do not set `_active = NO` or close `_eventsDescriptor`. The app's `StopWriteFailure` handler then calls `finalizeDiagnosticsWithReason:status:@"recording"` (`LFHostApplication.m:4929`), but `finalizeWithReason:` only accepts `"complete"`/`"stopped-at-limit"`, so the finalize returns `InvalidRequest` even though the writer was still active. The end state is still an interrupted bundle, but the failed finalize is spurious and the descriptor survives until `dealloc`.
**Fix:** Use the same cleanup as the injected branch in both failure paths (set `_active = NO`, close the descriptor), and have the app use `abandon` (or a dedicated finalized-as-interrupted path) instead of `finalizeWithReason:status:@"recording"`; alternatively accept an `"interrupted"` status in `finalizeWithReason:`. Add a unit case that fails a real frame write through the injector and asserts the writer is inactive.

### WR-06: Diagnostics root creation follows symlinked intermediate components

**File:** `src/macos-host/LFHostApplication.m:5050`
**Issue:** The component loop only checks that each component exists (`lstat(...) != 0`); it never requires `S_ISDIR`/not-a-symlink for existing components. If `~/Library/Application Support/libfuturo` is a symlink, `mkdir(".../libfuturo/diagnostics")` follows it, and the final `chmod`/`lstat` checks (which reject a symlinked *final* directory) pass because the real target is a user-owned 0700 directory. The bundle is then written outside the app-owned root, contrary to T-15-01's "reject any parent that is not the app-owned root". Impact is limited to a same-user attacker (write access to the user's Application Support), but the stated mitigation is not met.
**Fix:** For each existing component require `S_ISDIR(info.st_mode)` and reject `S_ISLNK(info.st_mode)` (skipping `/`), or create the whole path with `mkdirat`/`openat(O_DIRECTORY|O_NOFOLLOW)` from a trusted ancestor.

### WR-07: Finalize's observer teardown does not order against off-queue observer delivery

**File:** `src/macos-host/LFHostSession.m:848`
**Issue:** `setDiagnosticsObserver:` (line 471) uses `dispatch_sync(_queue, ...)` so it orders against observer emissions made on the owner queue, and `finalizeDiagnosticsWithReason:` relies on that before setting `_diagnostics = nil` (`LFHostApplication.m:4978`) and reads `_diagnostics`/`_diagnosticsActive` unsynchronized in the adapter (`4858`, `4711`). But `setInputButtons:` invokes `LF_HOST_SESSION_OBSERVE(InputReceived)` on the **caller's** thread (line 848), not the owner queue, and the public API places no thread restriction on `setInputButtons:`. A client calling `setInputButtons:` off-main therefore runs the adapter concurrently with finalize's `_diagnostics = nil`, which is a use-after-free on the writer and a data race on the flags. The current app only calls it on the main thread, so this is latent, not currently triggering.
**Fix:** Make observer delivery thread-consistent (e.g. dispatch input-received onto `_queue`, or retain the writer in a strong local while messaging it and publish `_diagnostics`/`_diagnosticsActive` under the same `@synchronized` lock used elsewhere), and document that the diagnostics observer is delivered on the session owner queue.

### Info

### IN-01: Dead diagnostics state

**File:** `src/macos-host/LFHostApplication.m:1675`
**Issue:** `_diagnosticsLastStatus` is assigned (`4972`) but never read; `_diagnosticsTestBundleVerified` and `_diagnosticsTestEventsBefore` (`1710`, `1713`) are declared but never used; `LFHostDiagnostics._finalized` (`LFHostDiagnostics.m:400`) is set (`1108`) but never read.
**Fix:** Remove the unused ivars/field, or wire `_diagnosticsLastStatus` into the test assertions if it was meant to be observed.

### IN-02: Native journeys never exercise the content-filename sentinel

**File:** `tests/installed-macos-host/run-native-diagnostics.sh:226`
**Issue:** `verify_bundle` is invoked without `--content-sentinel`, so the privacy oracle never proves the generated fixture's filename (`nesturbator-generated-nrom-diagnostics.nes`) is absent from the bundle, even though the verifier supports it and T-15-07 calls for a content-filename sentinel.
**Fix:** Pass `--content-sentinel "$(basename "$FIXTURE")"` (and/or the full path) to every `verify_bundle` invocation.

---

_Reviewed: 2026-12-09T23:46:06Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

---

## Fix Dispositions

All 11 review findings and the three UI-audit findings were fixed. See
`15-REVIEW-DISPOSITION.md` for the per-finding outcome, commit, and notes.

| Finding | Outcome | Commit |
|---------|---------|--------|
| CR-01 | fixed | `9741e71` |
| CR-02 | fixed | `31028e5` |
| WR-01 | fixed | `92859a2` |
| WR-02 | fixed | `a046425` |
| WR-03 | fixed | `36e305b` |
| WR-04 | fixed | `e3db16d` |
| WR-05 | fixed | `c7d724d` |
| WR-06 | fixed | `e3a5dff` |
| WR-07 | fixed | `f37edef` |
| IN-01 | fixed | `e7c1385` |
| IN-02 | fixed | `f593a4c` |
| UI-1 | fixed | `dbcc3f3` |
| UI-2 | fixed | `0dbd655` |
| UI-3 | fixed | `e5308da` |
| EXTRA-01 (test-journey Finder reveal) | fixed | `0f27d03` |
