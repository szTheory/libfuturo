# Plan 05-04: Full-Screen Activation Issue — Resolved

## Observed

The A78 full-screen check was run against the installed app. The app window became visible, content loaded, and guest frames advanced, but LaunchServices activation returned false and the window remained non-key. The test stopped before dispatching View > Enter Full Screen; neither `windowDidEnterFullScreen` nor a full-screen exit callback was observed. The DMG check had the same activation failure in the preceding run.

This does not establish that the product's AppKit full-screen behavior is wrong or correct. It establishes that this managed test session did not activate the window, so HOST-09 continuity remains unverified. Repeating the same background launch would not add evidence.

## Consequence and next step

The original restricted command runner rejected LaunchServices activation with `NSCocoaErrorDomain:259` before launching the app. The same installed app and test binaries passed `native_full_screen_a78` and `native_full_screen_dmg` using the documented native runner. Both tests entered and exited real AppKit full-screen while the same guest session advanced, then verified clean process exit. The checks passed again in the final focused set and the serial 24-test gate. The user observed the transitions on the shared Mac.

No special Aqua session setup is required. The blocker is closed; see [Phase 5 integration evidence](05-INTEGRATION.md) and the [Plan 05-04 summary](05-04-SUMMARY.md).
