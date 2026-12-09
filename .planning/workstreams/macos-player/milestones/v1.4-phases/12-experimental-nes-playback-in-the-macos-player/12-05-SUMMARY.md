---
phase: 12-experimental-nes-playback-in-the-macos-player
plan: "05"
subsystem: macos-player
tags: [appkit, nesturbator, installer, macos-arm64]
requires:
  - phase: 12-04
    provides: Nesturbator v0.1.20 release receipt and relocated public-consumer evidence
provides:
  - Qualified native Experimental NES player using the latest Nesturbator release
  - Fail-closed app replacement and exact installed-bundle readback
  - Rendered playback and accessibility evidence from generated content
affects: [phase-12-native-player, local-app-installer]
actuals:
  tokens: "not measured: shared dirty files were preserved and commits were prohibited"
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: ["tri-state exact-executable lsof check", "device/inode-guarded app rollback", "sanitized signed-bundle readback"]
key-files:
  created:
    - tests/installed-macos-host/test-local-player-installer.sh
    - tests/installed-macos-host/verify-local-player-install.py
    - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-05-REVIEW.md
    - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/experimental-nes-v0120-native.json
  modified:
    - scripts/check-macos-player.sh
    - scripts/install-macos-player-local.sh
    - src/macos-host/CMakeLists.txt
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/check-product-boundary.py
    - docs/native-macos-host.md
    - docs/nesturbator-profile.md
key-decisions:
  - "Use Nesturbator v0.1.20, already the latest published release, pinned by exact package and receipt digests."
  - "Keep the app labeled Experimental NES under the accepted phase scope."
  - "Treat Cocoa error 259 as a restricted-context failure; the identical app passed host-capable launch and audio checks."
patterns-established:
  - "Only a conclusive no-open-file lsof result counts as inactive; diagnostics and other errors refuse replacement."
  - "Rollback removes only the staged filesystem item and restores the previous bundle only into an absent destination."
requirements-completed: [PLAYER-01, PLAYER-02, PLAYER-03, PLAYER-04, PLAYER-05, PLAYER-06]
coverage:
  - id: D1
    description: "Exact v0.1.20 package plays generated NES content through the native player."
    requirement: PLAYER-01
    verification:
      - kind: integration
        ref: "complete native suite and rendered synthetic-NROM playback"
        status: pass
    human_judgment: false
    rationale: "Native launch, rendered frame, audio path, controls and explicit experimental labeling are covered by automated and rendered-host evidence."
  - id: D2
    description: "Late-active deferral, fail-closed process checks and rollback controls protect local app replacement."
    requirement: PLAYER-05
    verification:
      - kind: integration
        ref: "installer controls and complete native suite"
        status: pass
    human_judgment: false
    rationale: "All fourteen isolated installer cases and native recovery journeys passed."
  - id: D3
    description: "The exact qualified candidate is installed and read back at the local Applications path."
    requirement: PLAYER-06
    verification:
      - kind: other
        ref: "verify-local-player-install.py and native installed-app launch readback"
        status: pass
    human_judgment: false
    rationale: "Installed files, executable, notices and signature match the candidate; the app launched and was left closed."
duration: not-measured
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 05 Summary

**The latest Nesturbator release is installed in the macOS player, and generated NES playback passes native qualification.**

## Accomplishments

- The macOS player now consumes the published Nesturbator v0.1.20 macOS arm64 package. The package and its release receipt are pinned by SHA-256; upstream and local attestation results are recorded separately. v0.1.20 was already the latest published release, so no upstream contact or version change was needed.
- Hardened local installation with a second exact-executable process check after staging, fail-closed handling for unknown process status, destination identity checks, and narrowly owned rollback.
- Added fourteen isolated installer regression cases and a verifier for bundle identity, architecture, embedded core identity, signature, resource inventory and license notice hashes.
- Opened a generated synthetic NROM fixture in the player and confirmed rendered video, Experimental NES identification, keyboard guidance and save-persistence caveat through native UI and accessibility inspection. No personal ROM was opened.
- Installed the qualified app at ~/Applications/LibFuturo.app, opened that exact app through the native launcher, verified its initial no-content screen and controls, then closed it.

## Checks

- The complete host-capable native CTest suite passed **39/39** in 54.54 seconds, including launch, audio, NES playback and interaction, recovery, installer controls and lifecycle coverage.
- A direct host-capable `product_launch_smoke` passed. The earlier restricted-workspace Cocoa error 259 and AVFAudio failures were environment-bound; the identical candidate passed when run with host LaunchServices/CoreAudio access.
- Installer regression controls passed **14/14**. Strict signature, designated requirement, arm64 architecture, candidate inventory and required notice hashes passed.
- Native UI readback confirmed generated-frame rendering, the experimental profile label, controls and persistence caveat. No user content was opened.
- Final installed-bundle verifier passed: installed files, executable, notices and signature match the qualified candidate. The app launched from ~/Applications/LibFuturo.app and was left closed.
- The final package-consumer evidence is `evidence/nesturbator-v0120-consumer-postreview.json`; it records the exact v0.1.20 archive and receipt digests, both upstream attestations, and the relocated public consumer result.

## Install status

Installed and verified at ~/Applications/LibFuturo.app. The app is ready for local Experimental NES dogfooding with user-selected `.nes` content. This phase does not claim broad NES compatibility or persistent NES saves.

The release receipt has one practical job here: bind the package we build against to the source and artifact that Nesturbator published. It is present for v0.1.20 and its upstream attestation verified; it did not require a new release or upstream work.

## Commit status

No files were staged or committed. The shared worktree contains changes from multiple workstreams, so this task preserved the existing index and unrelated work.

## Self-Check: PASSED

The evidence JSON is valid; the installed-bundle verifier passes against the qualified candidate and installed copy; native and installer checks are green; the app is closed.
