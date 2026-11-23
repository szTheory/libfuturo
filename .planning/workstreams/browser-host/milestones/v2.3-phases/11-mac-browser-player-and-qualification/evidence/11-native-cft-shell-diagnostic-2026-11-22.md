# Native Chrome for Testing shell diagnostic — 2026-11-22

## Result

**Historical result, superseded by the final current-source route:** At the time of this diagnostic, native Mac qualification had not passed. This diagnostic did not reach Chrome DevTools Protocol (CDP), did not run any player scenario, and did not test the Keychain dialog in the old screenshot. The current-source route later passed 10/10 scenarios; see [final local qualification](11-local-qualification.md). This diagnostic remains evidence about the earlier sandbox launch failure only.

The first attempt stopped before spawning Chrome because this execution shell could not inspect the frontmost process ID. A read-only check returned no frontmost application from `lsappinfo` (`[NULL]`) or AppKit (PID `0`); AppleScript `System Events` failed with macOS error `-10827`.

One subsequent process-start attempt used the pinned Chrome for Testing 158.0.8127.36 mac-arm64 archive with its verified SHA-256, a run-owned extracted app bundle, temporary browser home/profile, `--use-mock-keychain`, and the existing smoke arguments. A temporary runner copy skipped only the native-launch safety constant and unavailable frontmost-app query; the repository runner and shell entry point remain fail-closed. The Chrome process exited before CDP with Crashpad Mach bootstrap error `Permission denied (1100)`. The browser version was not checked and zero scenarios ran.

The runner removed its temporary browser home/profile and retired its process group. The outer cleanup removed the extracted app bundle and generated fixtures. The report's `generated_fixtures_removed` and `browser_extraction_removed` fields are false because those paths were cleaned by the outer one-shot wrapper after the runner wrote its report. Foreground restoration was not verified.

The maintainer clarified after this attempt that the supplied screenshot was old and the Keychain dialog has not recurred for a long time; treat it as historical context, not a current symptom. Earlier timestamp proximity to a CFT report does not establish that this session caused the old dialog. The CUA app inventory showed no Keychain dialog or Chrome for Testing app during or after this attempt. Since Chrome did not reach CDP, the absence of a visible dialog is not evidence that native Keychain access is isolated, and it does not explain the historical screenshot. No Keychain reset, default restoration, permission grant, or other Keychain action was taken.

## Evidence and resume trigger

- [Preflight report](11-native-cft-shell-preflight-2026-11-22.json): stopped before Chrome spawn because the frontmost process ID was unavailable.
- [Process-start report](11-native-cft-shell-launch-2026-11-22.json): Chrome exited before CDP at Crashpad Mach bootstrap.
- The native launch guard in `tests/browser/mac-player.mjs` and the `--smoke`/`--qualify` shell guard remain enabled.
- At the time, the recommended next step was a host-capable Mac execution context that could start the pinned browser and observe/restore foreground state. The maintainer later clarified that this shared Mac has a GUI, and the final native qualification passed from its host-capable context. Keep the temporary home/profile and mock-keychain flags; if a Keychain prompt appears in a future run, Cancel only. This diagnostic still does not establish OS-dialog state or system-Keychain isolation.
