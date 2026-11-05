# Phase 12 plan 12-04 handoff

**Status:** Implementation and focused battery gates are complete. Phase 12 qualification remains open because the final canonical check failed in the unrelated installed macOS host timing route.

## Completed and committed

- Added dedicated source recovery and wrong-oracle CTests, plus installed-consumer equivalents in the existing relocated `--save-restart` route.
- Added a required `installed_consumer_battery_snapshot` result with fail-closed validation for exact core/source/profile/configuration/fixture/target identities, state format/API/behavior revisions, recovery and oracle markers, stage outcomes, and moved archive/executable hashes.
- Added independent mutation controls for missing and conflicting identities, false recovery literals, missing artifact hashes, failed/skipped/cancelled children, and legacy snapshot-only/save-only reports.
- Removed duplicate battery recovery/oracle calls from the legacy snapshot routes. Dedicated battery routes now carry that evidence while the battery-free snapshot tests retain their checks.
- Corrected the expected Nesturbator state format to 3, matching the pinned release.

Relevant implementation commits: `725a252`, `494e700`, `7b586d6`, and `749c725`.

## Verification

- Passed: source battery recovery and wrong-oracle CTests.
- Passed: `required_result_controls`, including complete-report acceptance and the independent negative controls.
- Passed: `./tests/installed-consumer/relocate-consumer.sh --save-restart`; the report under `build/check/relocation-reports/` contains the current pin, installed artifacts, full-span restore marker, failed-replacement preservation, successful reopen, and oracle-control evidence.
- Passed: actual battery consumer report validation against the relocated report.
- Failed: `./scripts/check.sh` returned nonzero because CTest `installed_macos_host` failed `host_timing`. AVFAudio threw `required condition is false: comp != nullptr` while constructing `AVAudioPlayerNode` in `run_audio_close_history`, before playback. The host stage then had no required success report, so the aggregator recorded both the failed host test and missing host report. The battery source and installed consumer rows passed.

The full route was not retried after this failure: the host failure was outside the Phase 12 code changes and no cause-specific correction was made. Its log and report are in `build/check/ctest-output.log` and `build/check/relocation-reports/host-failures/`.

## Next action

The maintainer acts next. Resolve the AVAudioPlayerNode/CoreAudio construction failure with a cause-specific correction, then run `$gsd-execute-phase 12 --ws machine-state` to rerun the canonical gate and finish Phase 12 verification. Keep the phase and its requirements incomplete until that gate passes. No hosted CI, hardware run, release, publication, or sibling-repository operation was performed.
