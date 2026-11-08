# Resolved Verification Environment Note

## Local API 7 canonical route: sandbox audio component availability

- **Found during:** Plan 15-01, Task 15-01-03 verification (`./scripts/check.sh`).
- **Observed:** 39 of 40 CTest tests passed. `installed_macos_host` failed in the relocated `host_timing` test when AVFAudio raised `required condition is false: comp != nullptr` while constructing `AVAudioPlayerNode`. The test route did not produce its required consumer report, so the overall command exited 1.
- **Scope assessment:** The API 7 core, package-mode, source-consumer and other local regression tests passed. This failure occurs in the existing macOS playback host test and does not exercise the API selector or package metadata changed by this plan. The local environment did not provide the required CoreAudio component.
- **Resolution:** Reran the unchanged `./scripts/check.sh` with host audio access. It passed all 40 CTests and all 51 required results, including the relocated host, save/restart, snapshot and battery routes. No code or test requirement was changed. This note is historical context, not an outstanding deferred item.
