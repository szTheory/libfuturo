# Phase 08 execution status

## Current position

Plan 08-01 is implemented and verified. Its live result requires playback,
active output format, and separate player/engine stop evidence. Plan 08-02 is
now unblocked and remains to be executed.

## Verification

- A focused relocated-host smoke passed outside the workspace sandbox. Its
  result recorded `audio=system`, source `s16-native,mono,48000`, output
  `48000 Hz / 2 channels`, `dataPlayedBack=1`, `pool-drops=1`,
  `prime-delay-ms=380`, `player-stopped=true`, and `engine-stopped=true`.
  Production-view presentation and exact app termination also passed.
- The 380 ms prime delay and one dropped packet are observations from this
  run, not latency or drop targets.
- The final required `./scripts/check.sh` passed on local macOS 26.6.2 arm64:
  30/30 top-level CTests, all 11 relocated-host CTests, and all 35 required
  route-result rows. The relocated host report is
  `build/check/relocation-reports/relocate-libfuturo-relocate.PlDphE.txt`;
  CTest log/JUnit evidence is under `build/check/`.
- The final source check included `sh -n tests/installed-macos-host/run-native-smoke.sh`
  and `git diff --check`. Bundle-preflight and smoke-result negative controls
  passed within the canonical host suite.
- An intermediate canonical rerun observed the app's complete success marker,
  then exceeded a 5-second exact-instance termination wait. Its supervisor
  subsequently reported the exact app terminated. The runner now allows a
  bounded 20-second observation, and the final canonical run passed.

## LaunchServices finding

Earlier launches from inside the workspace sandbox failed before receiving an
app instance. The retained, preflight-checked bundle passed the same runner
outside that sandbox, as did both the focused run and final canonical run.
This makes the workspace sandbox the leading explanation for those earlier
LaunchServices failures; it is an inference, not a diagnosis of LaunchServices
internals. No app-bundle defect was identified. Future LaunchServices errors
report only error domains and codes so temporary path values do not enter logs;
the relocation consumer preserves the exact bundle and no-launch preflight
evidence on failure. A speculative `LSRegisterURL` probe was removed after it
returned `kLSServerCommunicationErr` before opening the app.

## Limits and next work

Evidence is limited to the selected local macOS arm64 profile. The smoke proves
framework playback completion and a nonzero system output-node format; it does
not prove physical speaker audibility. Plan 08-02 still needs deterministic
pool/manual-render coverage, identity-bound audio evidence, and audio-active
close-race tests. No user action is needed before that work.
