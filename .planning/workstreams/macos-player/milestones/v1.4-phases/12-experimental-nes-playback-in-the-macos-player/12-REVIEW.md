---
phase: 12-experimental-nes-playback-in-the-macos-player
reviewed: 2026-12-07T21:18:41Z
depth: standard
files_reviewed: 40
files_reviewed_list:
  - CMakeLists.txt
  - cmake/NesturbatorReleasePackage.cmake
  - cmake/NesturbatorReleaseReceipt.cmake
  - cmake/libfuturoConfig.cmake.in
  - docs/native-macos-host.md
  - docs/nesturbator-profile.md
  - scripts/check-macos-player.sh
  - scripts/check-nesturbator-package.sh
  - scripts/install-macos-player-local.sh
  - scripts/nesturbator-package-acquisition.sh
  - src/macos-host/CMakeLists.txt
  - src/macos-host/LFAudioOutput.h
  - src/macos-host/LFAudioOutput.m
  - src/macos-host/LFContentReader.h
  - src/macos-host/LFContentReader.m
  - src/macos-host/LFDisplayAdapter.h
  - src/macos-host/LFDisplayAdapter.m
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFInputState.h
  - src/macos-host/LFInputState.m
  - src/macos-host/NesturbatorNoticeVerification.cmake
  - tests/installed-consumer/nesturbator-package/CMakeLists.txt
  - tests/installed-consumer/nesturbator-package/session.c
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFDisplayTests.m
  - tests/installed-macos-host/LFHostAudioTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/native-smoke-cleanup.sh
  - tests/installed-macos-host/native-smoke-supervisor.m
  - tests/installed-macos-host/run-native-smoke.sh
  - tests/installed-macos-host/test-local-player-installer.sh
  - tests/installed-macos-host/test-native-smoke-cleanup.sh
  - tests/installed-macos-host/verify-local-player-install.py
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 12 code review

## Summary

All 27 review findings are closed. The final content-reader regression passed from a fresh scratch build. It verified that truncation after the initial size check reports a changed file, frees the allocated buffer and closes the descriptor once each. Ordinary read errors retain their separate classification.

The canonical package verifier passed and published all four required refusal outcomes. Its missing-result control runs before publication. The final host-capable native suite passed 39/39 with the reviewed source and package. Installer controls passed 14/14, and the exact installed app readback matched the candidate. [Package evidence](evidence/nesturbator-v0120-consumer-postreview.json) · [Final native evidence](evidence/experimental-nes-v0120-native.json)

## Narrative Findings (AI reviewer)

No open findings.

## Disposition of prior findings

| Finding | Current result |
| --- | --- |
| CR-01 | Closed. Verification commits the candidate before backup retirement. The retirement-interruption control checks the surviving bundle. |
| CR-02 | Closed. Exclusive renames protect placement and restoration. The concurrent and foreign-destination controls cover collisions. |
| CR-03 | Closed. The host maps 798 or 799 NES samples to 800 output frames per presentation interval. The non-silent offline control checks 180 simulated seconds. |
| CR-04 | Closed. Attestation status assignment uses explicit output-variable names and Bash 3.2-compatible assignment. |
| CR-05 | Closed. Both local attestations constrain signer workflow, source commit and ref, and check the verified subject digest and certificate identity. |
| CR-06 | Closed. The exclusive-rename helper is compiled before the final activity check. The next filesystem operation after an inactive result is the rename. A launch reported during helper preparation defers the update. [Installer]($HOME/projects/libfuturo/scripts/install-macos-player-local.sh:280) · [Control]($HOME/projects/libfuturo/tests/installed-macos-host/test-local-player-installer.sh:384) |
| CR-07 | Closed. Failed-run cleanup derives the fixture path from the run’s private scratch and checks its ancestors. Early and non-NES failures preserve an external sentinel. [Cleanup]($HOME/projects/libfuturo/tests/installed-macos-host/native-smoke-cleanup.sh:239) · [Controls]($HOME/projects/libfuturo/tests/installed-macos-host/test-native-smoke-cleanup.sh:334) |
| WR-01 | Closed. The player identifies its consumer as installed-prefix. The separate package verifier exercises a moved prefix with the original paths denied. |
| WR-02 | Closed. The signing target hashes all three notice files inside the bundle before codesign. The incremental-build control mutates each notice and requires refusal before signing. [Signing target]($HOME/projects/libfuturo/src/macos-host/CMakeLists.txt:77) · [Control]($HOME/projects/libfuturo/scripts/check-macos-player.sh:563) |
| WR-03 | Closed for allocation failures. The session preserves the reader allocation category and selects the resource message. WR-18 covers different reader outcomes. [Mapping]($HOME/projects/libfuturo/src/macos-host/LFHostSession.m:81) · [Control]($HOME/projects/libfuturo/tests/installed-macos-host/LFHostTests.m:3534) |
| WR-04 | Closed. The regular player refuses a selected NES file before calling the reader. |
| WR-05 | Closed. Direct experimental configuration requires the profile-aware player and has a refusal control. |
| WR-06 | Closed. Visible and accessible help give the controller keys and actions. The native checks verify the mapping and layout. |
| WR-07 | Closed. Package mode requires the canonical data directory before acquisition. |
| WR-08 | Closed. The shared acquisition helper bounds local and streamed bytes before writing. The player and standalone verifier hash their acquired copies. The direct CMake receipt path retains its bounded read. [Acquisition]($HOME/projects/libfuturo/scripts/nesturbator-package-acquisition.sh:10) · [Player control]($HOME/projects/libfuturo/scripts/check-nesturbator-package.sh:310) |
| WR-09 | Closed. The release metadata check requires GitHub’s immutable flag and exercises missing and false values. |
| WR-10 | Closed. Both exact-executable process queries preserve warnings and fail on inconclusive results. |
| WR-11 | Closed. Confirmed termination permits fixture cleanup. An unknown supervisor state preserves the fixture. |
| WR-12 | Closed. Historical active deferral requires exact-target evidence with active status. Missing, inactive and inconclusive cases are covered. |
| WR-13 | Closed. The reader compares a positive file extent with its byte limit before narrowing to `size_t`. |
| WR-14 | Closed. Startup and steady NES JAM outcomes stop scheduling, tear down once and select the stopped state with Open enabled. The generated JAM cases check both paths and rejection of corrupted halt metadata. [Host session]($HOME/projects/libfuturo/src/macos-host/LFHostSession.m:894) · [App state]($HOME/projects/libfuturo/src/macos-host/LFHostApplication.m:3055) · [Controls]($HOME/projects/libfuturo/tests/installed-macos-host/LFHostTests.m:3849) |
| WR-15 | Closed. Both package modes reject a noncanonical library directory before acquiring the provider. Each mode has a refusal control. [Package gate]($HOME/projects/libfuturo/cmake/NesturbatorReleasePackage.cmake:22) · [Controls]($HOME/projects/libfuturo/scripts/check-nesturbator-package.sh:375) |
| WR-16 | Closed. A descriptor-held advisory lock serializes installers and releases when its last owner exits. The pre-staging hard-kill control verifies a subsequent retry. [Lock acquisition]($HOME/projects/libfuturo/scripts/install-macos-player-local.sh:222) · [Control]($HOME/projects/libfuturo/tests/installed-macos-host/test-local-player-installer.sh:567) |
| WR-17 | Closed. The completed-frame validator checks width and height once each. [Frame validation]($HOME/projects/libfuturo/src/macos-host/LFHostSession.m:938) |
| WR-18 | Closed. Premature EOF before the recorded extent returns the changed-file code. A negative read returns the read-error code unless interrupted, in which case the reader retries. The truncation control verifies the error category, a single close and a single free. The session maps a changed file to retry advice. [Reader]($HOME/projects/libfuturo/src/macos-host/LFContentReader.m:168) · [Truncation control]($HOME/projects/libfuturo/tests/installed-macos-host/LFContentTests.m:281) · [Player feedback]($HOME/projects/libfuturo/src/macos-host/LFHostSession.m:55) |
| WR-19 | Closed. The evidence writer validates and exports both oversized player inputs and both noncanonical library-directory cases. Removing a required result causes the same writer to fail before producing output. [Validation]($HOME/projects/libfuturo/scripts/check-nesturbator-package.sh:1038) · [Missing-result control]($HOME/projects/libfuturo/scripts/check-nesturbator-package.sh:982) · [Published evidence](evidence/nesturbator-v0120-consumer-postreview.json) |
| WR-20 | Closed. The session tracer fails with a path-free diagnostic if removal of its fixture directory fails. Both success markers follow that check. [Cleanup and result]($HOME/projects/libfuturo/tests/installed-macos-host/LFHostTests.m:3854) |

