# Plan 05-04: Quiet Retry Alerts and Reader-Error Cleanup

## Finding

The repeated “Could not open content” sheets came from `native_open_retry`. Its invalid-file journey opens one native `NSAlert` per error and used LaunchServices in the foreground. The app has no explicit `NSBeep` call; the repeated macOS sound was consistent with those foreground sheets, though the exact sound source was not independently captured.

The `native_lifecycle` load-error-close case had a separate test bug. Its malformed A78 container was rejected during profile detection with `LFHostSessionErrorLoad` before core creation, so the test's close request—which waited for a `LoadStarted` callback—never ran. That left the ordinary product error sheet open. The old failure cleanup also skipped its app lookup after clearing the `open` launcher PID.

## Changes

- Retry tests now build and validate the exact `NSAlert` title, body, and button, then simulate dismissal and continue the retry flow without presenting repeated native sheets. The profile-player journey still presents the actual CGB refusal sheet once.
- The load-error-close test now suppresses its expected test-only error and begins the regular shutdown drain even when profile detection fails before a core exists. Its oracle checks the no-core path and ordered app cleanup accurately.
- The retry and lifecycle launchers use `open -g`, and lifecycle failure cleanup targets only the app carrying that run's result-file argument, even after the `open` process exits.
- Retry-test errors now fail fast with useful progress markers. A missing result after window close has a two-second bound. The ineffective 20-second polling / 75-second CTest timeout increase was removed; the original 14-second / 60-second bounds remain.
- `.planning/WORKFLOW.md` now says to build the changed target, run the narrowest relevant check, prefer headless checks for state logic, background native checks, and fail near the first stalled marker. It retains the full canonical phase gate.

## Verification

- `bash -n` on the two native test scripts — passed.
- `git diff --check` on the changed source, test scripts, and CMake file — passed.
- `cmake --build build/macos-player --target installed_macos_host --parallel 2` — passed.
- `ctest --test-dir build/macos-player --output-on-failure -R '^native_lifecycle$'` — passed in 1.18 seconds.
- `ctest --test-dir build/macos-player --output-on-failure -R '^native_open_retry$'` — passed in 14.02 seconds. The full nine-error/retry/cancel/Select journey completed with the retry assertions intact.

No full CTest suite was run. Plan 05-04 remains open because real native full-screen entry and exit still lack passing evidence; see [the full-screen blocker](05-04-FULLSCREEN-BLOCKER.md).
