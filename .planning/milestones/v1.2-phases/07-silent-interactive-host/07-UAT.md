---
status: complete
phase: 07-silent-interactive-host
source: [07-VERIFICATION.md]
started: 2026-11-03T08:34:15Z
updated: 2026-11-03T14:11:48.349Z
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
actual: Private relocated-smoke mode set port-0 fire (`0x0001`) before the first advance, then captured the attached production `LFHostView` after its first completed presentation and before steady updates. A bounded opaque sRGB RGBA8 backing capture matched the literal full startup raster, including black rows 0–223, the transition at (64,224) to `(58,43,0,255)`, row/column neighbors, lower-right pixels, and 3×3 nearest-pixel replication at the observed 3-pixel scale. The actual video-layer frame and composed capture matched centered 320:242 fit/letterboxing with nearest filters and sampled black bars. RGB-channel and geometry corruption controls were rejected by the same comparators; missing and changed marker controls were rejected by the canonical validator.
result: pass
source: automated
verification: `./scripts/check.sh`; [.planning/phases/07-silent-interactive-host/07-07-SUMMARY.md](07-07-SUMMARY.md); current report `build/check/relocation-reports/relocate-libfuturo-relocate.fPVn1f.txt`; current CTest log/JUnit under `build/check/relocation-reports/host-artifacts/libfuturo-relocate.fPVn1f/`.

## Summary

total: 25
passed: 25
issues: 0
pending: 0
skipped: 0
blocked: 0

## Earlier G-07-1 Acceptance Run

- Command: `./scripts/check.sh` on macOS 26.6.2 arm64; source commit `1132a46f7e6c174f4863b3c4c0749f775560a43b`, source worktree recorded dirty because planning changes and unrelated local paths were present. Exact dependency commits were Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3` and Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Outcome: exit 0; root CTest 30/30 passed in 114.27 s; the nested relocated host CTest passed 9/9 with process exit 0; all 35/35 required result rows passed. The native production-view smoke passed in 0.87 s and its owned app exited before the test passed.
- The dedicated marker `installed_macos_host: production-view=LFHostView input=port0-fire startup-rgb=pass geometry=320:242,fit,letterbox capture=backing-rgba controls=rgb,geometry result=pass` appears exactly once in the report and digest-bound CTest log. The report `build/check/relocation-reports/relocate-libfuturo-relocate.yb07hC.txt` has SHA-256 `2ce16f8686b55ec5eff8889741d4c7cd73bcf7aebbf5b9af675a36454e9797ab`; it binds installed libfuturo archive SHA-256 `47cd293f7bd41bfcf7b6fb4b93c1d21b5df8d8325fb373f34dce414ea0b1d03b`, the generated diagnostic fixture, moved dependencies, CTest inventory/log/JUnit, and child process facts.
- The actual capture recorded backing scale 2, view bounds 656×480 points / 1312×960 pixels, and a centered video-layer frame of 960×726 backing pixels at offset (176,117); RGBA8 sRGB opaque, nearest filters, and `geometryFlipped=0`. The original layer-only capture and this production-view capture are separate evidence boundaries.
- The registered `required_result_controls` CTest passed. Its production-marker controls rejected: omitted report field as `host-required-field-missing-or-duplicate`, changed report marker as `host-required-marker-missing`, and a digest-updated log with the marker omitted as `host-ctest-log-marker-missing`. The same canonical suite confirms RGB and geometry corruption controls fail their respective comparators.
- The first sandboxed attempt could not launch through LaunchServices; the maintainer-authorized GUI-capable canonical run passed. No user-launched app was stopped. No hosted CI dispatch, hardware run, audio output, sibling operation, or separate title run occurred.
- Detailed identities and artifacts: `build/check/verification-identity.txt`, `build/check/relocation-reports/relocate-libfuturo-relocate.adkvtZ.txt`, and the relocated host report/log/JUnit paths above.

## Current Run

- Command: `./scripts/check.sh` on macOS 26.6.2 arm64, using the established elevated mode required for LaunchServices to open the relocated GUI app. HEAD was `4a1a12a589f48e43875467efdba4858fb1f03f2b`; the worktree was dirty with the in-scope evidence/supervisor changes and unrelated local paths. Nesturbator and Muhtari pins were unchanged.
- Outcome: exit 0; root CTest 30/30 passed in 119.91 s; relocated host CTest 11/11 passed in 19.80 s; all 35/35 required result rows passed. The supported local profile is macOS 26.6.2 arm64; hosted CI remains unsupported and was not dispatched.
- The native smoke required its exact production-view, cleanup, protocol, retry and lifecycle evidence. The report and digest-bound CTest log include all required markers and all ordered test rows. The exact LaunchServices app and CTest process facts both report exit 0; a post-run process query found no test app or smoke supervisor.
- This run follows an observed supervisor false-negative: the app had written its success result, but `terminate()` returned false and the supervisor discarded the exact instance before confirming termination. The supervisor now continues observing that instance through bounded normal and force termination windows. The current relocated native-window run passed.
- Current identities: overall run `libfuturo-relocate.cLkc3G`; host report run `libfuturo-relocate.1oNMlS`. The host report SHA-256 is `d974c006f326b84461f9e60d137f2bda0f2bdd04bac734f679b16cf80391fe1f`; its CTest log/JUnit hashes are `bc397cfe6a08f71ec20040a6cc20d990c5b6741c8e9b1aa5298d44f542388791` and `e57c31745dca6daf572630e80ea0e8ebf34f0cc38635c0d871dfa0768b24144d`. Full identities are in `build/check/verification-identity.txt` and the host report's artifact directory.

## Gaps

- id: G-07-1
  truth: "The relocated installed host's production LFHostView presents generated diagnostic pixels and raster geometry correctly."
  status: resolved
  reason: "Plan 07-07 adds passing actual-view pixels/geometry evidence and makes its exact marker mandatory in the fresh relocated report and digest-bound CTest log."
  test: 25
  closed_by: "Plan 07-07, commit 1132a46; see 07-07-SUMMARY.md."
  root_cause: "At diagnosis, `host_display` set deterministic port-0 fire but captured an independently constructed layer without instantiating private `LFHostView`; native app smoke used released input and recorded presentation completion/exit only, with no pixel or raster readback."
  resolution: "The private relocated mode seeds input before the first advance, reads the actual view-owned layer tree after matching generation/sequence presentation, compares literal RGBA and actual-frame fit, checks transition replication at the observed scale, calibrates RGB/geometry mutations, and requires report/log evidence with semantic missing/changed-marker controls."
  artifacts:
    - path: "tests/installed-macos-host/LFDisplayTests.m"
      diagnosis: "The original host_display target checked a test-created CALayer tree and omitted main.m; this remains a separate test-layer result, not a substitute for the new smoke."
    - path: "tests/installed-macos-host/main.m"
      diagnosis: "At diagnosis, private LFHostView had no test readback; Plan 07-07 adds private actual-view capture and its calibrated oracle."
    - path: "tests/installed-macos-host/run-native-smoke.sh"
      diagnosis: "At diagnosis, smoke required callback/close/result markers and child exit only; Plan 07-07 requires a dedicated production-view marker after pixel and geometry checks."
    - path: ".planning/STATE.md"
      diagnosis: "The prior summary blurred separate-layer capture and native presentation; the dated correction now links the production-view evidence separately."
  original_missing:
    - "A test-only way for relocated app smoke to select port-0 fire before first advance, producing the existing deterministic nonblack diagnostic frame."
    - "Pixel and 320:242 fit/letterbox geometry assertions from the actual production LFHostView after presentation completes, including an independent literal RGB oracle."
    - "A required smoke result marker for the production-view pixel and geometry assertions, plus corrected historical wording that distinguishes test-layer from production-view evidence."
  resolved_evidence:
    - "Literal RGB passes from the relocated production LFHostView, including `(64,224)` and all 3×3 replicated backing pixels at observed integer fit scale 3."
    - "Independent actual-frame fit/letterbox, nearest-filter, orientation, and black-bar checks pass at backing scale 2."
    - "Report and CTest log each contain one exact dedicated marker; omission/change controls reject with their expected validator categories."
  debug_session: ".planning/debug/production-host-view-pixel-evidence.md"
