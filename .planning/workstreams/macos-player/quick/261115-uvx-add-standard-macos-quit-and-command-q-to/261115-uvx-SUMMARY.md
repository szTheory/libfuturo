---
phase: quick-261115-uvx
plan: "01"
subsystem: macos-host
tags: [macos, lifecycle, menu]
requires: []
provides:
  - A conventional LibFuturo application menu with Quit LibFuturo and Command-Q.
  - An installed-host test assertion for the Quit action, target, title, and shortcut.
affects: [macos-player]
requirements-completed: []
actuals:
  tasks: 1
  commits: 0
key-files:
  created:
    - .planning/workstreams/macos-player/quick/261115-uvx-add-standard-macos-quit-and-command-q-to/261115-uvx-VERIFICATION.md
    - .planning/workstreams/macos-player/quick/261115-uvx-add-standard-macos-quit-and-command-q-to/261115-uvx-SUMMARY.md
  modified:
    - src/macos-host/LFHostApplication.m
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh
    - .planning/workstreams/macos-player/STATE.md
key-decisions:
  - Keep the menu native and use NSApplication's standard terminate action with Command-Q.
  - Preserve the existing File > Open menu and the separate blocked public release gates.
coverage:
  - id: Q1
    description: The product player exposes a conventional Quit command and Command-Q, with a regression assertion in the installed-host test build.
    requirement: "Focused macOS player usability fix."
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --build (product-only, installed-consumer, bundle checks passed; local Applications copy updated)"
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^native_open_retry$' (1/1 passed with host access)"
        status: pass
      - kind: documentation
        ref: "./scripts/check-macos-player.sh --docs; bash -n scripts/check-macos-player.sh scripts/install-macos-player-local.sh; git diff --check"
        status: pass
    human_judgment: false
completed: 2026-11-15
status: complete
---

# Quick 261115-uvx: Standard macOS Quit Command

The app now quits through **LibFuturo > Quit LibFuturo** or **⌘Q**, so users no longer need to use the Dock context menu to exit.

## Accomplishments

- Added the native LibFuturo application menu and wired Quit to `NSApp terminate:` with Command-Q.
- Added a test-mode assertion covering the menu item, target/action, and shortcut.
- Documented the behavior and required it in the player documentation contract.
- Rebuilt and updated the local app in the user's Applications folder.

## Verification

The macOS player build and local installation passed. The focused installed-host smoke passed 1/1, and documentation, shell syntax, and scoped diff checks passed. See [verification](261115-uvx-VERIFICATION.md).

## Remaining Limits

This is an ad-hoc local development build. The existing external source/ref, signing, and notarization gates for public distribution remain pending. The shared checkout is dirty, so this scoped change was preserved without a commit.
