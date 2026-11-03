---
status: diagnosed
phase: 07-silent-interactive-host
source: [07-VERIFICATION.md]
started: 2026-11-03T08:34:15Z
updated: 2026-11-03T10:13:21Z
---

## Current Test

[testing complete]

## Tests

### 1. Relocated standalone host package
expected: The host links only the relocated installed SDK and pinned core archives while checkout, build, and staging paths are unavailable.
result: pass
source: automated
verification: ./scripts/check.sh; installed_macos_host; fresh relocation identity and isolation report.

### 2. Caller content and generated diagnostic
expected: Caller A78 content uses the selected Muhtari profile; the generated diagnostic produces independently checked startup and steady frames plus PCM.
result: pass
source: automated
verification: ./scripts/check.sh; host_tracer; installed_macos_host.

### 3. Native window presentation and close
expected: Startup and steady frames reach the native layer, then the ordinary asynchronous close completes and the host exits successfully.
result: pass
source: automated
verification: ./scripts/check.sh; native_window_smoke; passing child-exit check.

### 4. Frame ownership and destroy-once behavior
expected: The host advances one frame at a time with 801 PCM samples available, preserves prior frame snapshots, and destroys the instance once after stop.
result: pass
source: automated
verification: ./scripts/check.sh; host_tracer; native_window_smoke.

### 5. Bounded content reader
expected: Invalid file extents and file kinds are rejected before allocation, with failures that do not expose the selected path.
result: pass
source: automated
verification: ./scripts/check.sh; host_content; installed_macos_host.

### 6. Picker cancel and retry
expected: Cancel creates no session; reader and profile errors return to idle; valid generated content can then open and present a frame.
result: pass
source: automated
verification: ./scripts/check.sh; native_open_retry; installed_macos_host.

### 7. Invalid command-line content and retry
expected: Invalid --content uses the same reader and cleanup path, shows a native error, and accepts a later valid picker selection.
result: pass
source: automated
verification: ./scripts/check.sh; native_open_retry; installed_macos_host.

### 8. Keyboard state and focus loss
expected: All ten controls map correctly, aliases and opposing transitions retain independent bits, unknown input does not mutate state, and focus loss releases held keys.
result: pass
source: automated
verification: ./scripts/check.sh; host_input; installed_macos_host.

### 9. Visible keyboard legend
expected: The accessible legend explains both ports, physical-key choice, and advance-start sampling, including that a tap shorter than a frame can be missed.
result: pass
source: automated
verification: ./scripts/check.sh; native_window_smoke; installed_macos_host.

### 10. Input sampling at the real core boundary
expected: Changed input and focus release during blocked guest work affect the next Muhtari call; raw-frame expectations and main-thread responsiveness pass.
result: pass
source: automated
verification: ./scripts/check.sh; host_input_session; installed_macos_host.

### 11. Rational host cadence
expected: The host starts immediately, follows the exact profile ratio, permits one in-flight frame, skips expired deadlines, and rejects overflow.
result: pass
source: automated
verification: ./scripts/check.sh; host_timing; installed_macos_host.

### 12. Ordered close and quit
expected: Close, quit, and close during load failure keep AppKit responsive, drain reserved work, and destroy the session once.
result: pass
source: automated
verification: ./scripts/check.sh; native_lifecycle; installed_macos_host.

### 13. Palette and raw pixel preservation
expected: The pinned palette maps into an immutable RGBA surface without changing raw bytes; actual layer pixels match independent expectations.
result: pass
source: automated
verification: ./scripts/check.sh; host_display; installed_macos_host.

### 14. Raster geometry and frame coalescing
expected: Backing-scale geometry preserves 320:242 with letterboxing and nearest sampling; delayed delivery coalesces to the latest immutable frame.
result: pass
source: automated
verification: ./scripts/check.sh; host_display; installed_macos_host.

### 15. Moved package uses relocated artifacts
expected: The installed host configures and links only against relocated libfuturo, Nesturbator, and Muhtari artifacts, with original source paths unavailable.
result: pass
source: automated
verification: ./scripts/check.sh; installed_macos_host; fresh package-resolution and isolation evidence.

### 16. Shared content path and error recovery
expected: The Open panel and --content route share the bounded reader, recover after errors, and retry generated content without a title-specific profile.
result: pass
source: automated
verification: ./scripts/check.sh; host_content; native_open_retry.

### 17. Raw/RGB display evidence and negative controls
expected: Raw INDEX8 stays intact while literal RGB expectations pass actual layer capture, startup, geometry, and mismatch controls.
result: pass
source: automated
verification: ./scripts/check.sh; host_display; installed_macos_host.

### 18. Keyboard aliases and unmapped keys
expected: Typed letters and US physical positions map correctly, aliases release independently, unmapped keys are consumed, and focus loss clears state.
result: pass
source: automated
verification: ./scripts/check.sh; host_input; native_window_smoke.

### 19. Cadence, input, buffer ownership, and cleanup markers
expected: Rational cadence, advance-start sampling, bounded PCM ownership, and cleanup markers pass through the relocated host.
result: pass
source: automated
verification: ./scripts/check.sh; host_timing; host_input_session; host_tracer; installed_macos_host.

### 20. Shutdown across close, quit, and load errors
expected: Shutdown prevents new reservations, drains reserved work, keeps AppKit responsive, and destroys the session once.
result: pass
source: automated
verification: ./scripts/check.sh; native_lifecycle; installed_macos_host.

### 21. Keep spec-less assumptions visible
expected: Each assumption stays explicitly unresolved unless a normative acceptance boundary is already recorded; finite test evidence does not silently define broader behavior.
result: pass
source: accepted-scope review
resolution: Retained the ten flagged assumptions as unresolved, consistent with Phase 7's approved scope. No new contract or phase scope was inferred.
verification: 07-06-SUMMARY.md; 07-VERIFICATION.md; current canonical run.

### 22. Retain the caller-path and bytes prohibition
expected: The prohibition remains explicit, and evidence is not overstated as proving behavior beyond the selected generated fixture and tested error paths.
result: pass
source: accepted-scope review
resolution: Retained the prohibition and its unresolved status. Phase 7 does not require a separate title run; no broad title-specific guarantee is claimed.
verification: 07-CONTEXT.md D-02; 07-02-SUMMARY.md; current canonical run.

### 23. Retain cadence and cancellation wording
expected: Documentation limits the cadence claim to the rational target and ordered drain, without claiming real-time delivery or bounded cancellation of a hung core call.
result: pass
source: accepted-scope review
resolution: Kept the approved Phase 7 wording; finite scheduler tests do not establish real-time delivery or hung-call cancellation.
verification: 07-CONTEXT.md D-07/D-08; 07-04-SUMMARY.md; current canonical run.

### 24. Retain palette and raster limits
expected: The palette remains an emulator approximation and the 320:242 raster is not described as calibrated Atari hardware or CRT output.
result: pass
source: accepted-scope review
resolution: Kept the approved Phase 7 wording; local layer capture does not establish hardware calibration.
verification: 07-CONTEXT.md D-12/D-13; 07-05-SUMMARY.md; current canonical run.

### 25. Production host view presents diagnostic pixels
expected: The relocated installed host's production `LFHostView` presents the generated diagnostic frame with literal expected RGB pixels and raster geometry, verified through the real host view wiring.
actual: Existing pixel assertions exercise a separately created test layer. Native host smoke confirms frame delivery and presentation callbacks but does not inspect pixels from `LFHostView`.
result: issue
source: verifier
severity: major
verification: 07-VERIFICATION.md; 07-UI-REVIEW.md; current canonical run.

## Summary

total: 25
passed: 24
issues: 1
pending: 0
skipped: 0
blocked: 0

## Current Run

- Command: `./scripts/check.sh` on macOS 26.6.2 arm64, source commit `69c34584c11cc9fd65839a87a3c35ccf30c9ceaa`.
- Outcome: 30/30 top-level CTests, 9/9 relocated macOS host tests, and 35/35 required result rows passed.
- Native-window smoke, picker/CLI retry, and close/quit/error lifecycle passed. Each native test waits for its owned app process to exit before passing; the nested and root CTest processes both recorded exit status 0.
- The first sandboxed attempt could not use LaunchServices; the authorized run with GUI access passed. No user-launched app was stopped.
- Detailed local evidence: `build/check/verification-identity.txt` and `build/check/relocation-reports/relocate-libfuturo-relocate.yKfwhM.txt`.

## Gaps

- id: G-07-1
  truth: "The relocated installed host's production LFHostView presents generated diagnostic pixels and raster geometry correctly."
  status: failed
  reason: "Pixel assertions cover a separately created test layer; native smoke does not capture or inspect the production LFHostView output."
  severity: major
  test: 25
  root_cause: "`host_display` sets deterministic port-0 fire but captures an independently constructed layer without compiling/instantiating private `LFHostView`; native app smoke uses released input (zero) and records presentation completion/exit only, with no pixel or raster readback."
  artifacts:
    - path: "tests/installed-macos-host/LFDisplayTests.m"
      issue: "Checks pixels from a test-created CALayer tree; this target omits main.m and the production LFHostView."
    - path: "tests/installed-macos-host/main.m"
      issue: "LFHostView is private here and exposes completed-presentation callbacks, but no test pixel or geometry readback."
    - path: "tests/installed-macos-host/run-native-smoke.sh"
      issue: "Relocated smoke requires presentation/close/result markers and child exit, but no captured pixel or raster geometry evidence."
    - path: ".planning/STATE.md"
      issue: "The v1.2 blocker summary overstates separate test-layer pixel capture as actual production display-pixel evidence."
  missing:
    - "A test-only way for relocated app smoke to select port-0 fire before first advance, producing the existing deterministic nonblack diagnostic frame."
    - "Pixel and 320:242 fit/letterbox geometry assertions from the actual production LFHostView after presentation completes, including an independent literal RGB oracle."
    - "A required smoke result marker for the production-view pixel and geometry assertions, plus corrected STATE.md wording that distinguishes test-layer from production-view evidence."
  debug_session: ".planning/debug/production-host-view-pixel-evidence.md"
