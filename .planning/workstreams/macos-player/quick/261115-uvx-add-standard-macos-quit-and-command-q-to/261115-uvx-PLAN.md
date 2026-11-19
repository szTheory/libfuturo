---
phase: quick-261115-uvx
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/macos-host/LFHostApplication.m
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
autonomous: true
requirements: []
tags: [macos, lifecycle, menu]
must_haves:
  truths:
    - The product player exposes Quit LibFuturo in the standard application menu with Command-Q.
    - The menu item targets NSApplication's terminate action, and File > Open remains available.
    - The installed-host test build fails if the application Quit menu item or shortcut regresses.
  artifacts:
    - path: src/macos-host/LFHostApplication.m
      provides: Standard application menu Quit action and test-only menu contract check.
    - path: docs/native-macos-host.md
      provides: Documented Quit/Command-Q behavior.
    - path: scripts/check-macos-player.sh
      provides: Documentation contract for the Quit command.
  key_links:
    - from: src/macos-host/LFHostApplication.m
      to: NSApplication.terminate:
      via: The application menu item uses the Command-Q key equivalent and targets NSApp.
    - from: src/macos-host/LFHostApplication.m
      to: installed-host smoke tests
      via: Test-mode initialization validates the action, target, title, and modifier.
---

<objective>
Make the local macOS player quit through the conventional application menu and Command-Q shortcut.

Purpose: The current File menu has only Open, forcing the maintainer to quit from the Dock.
Output: A standard LibFuturo application menu with a Quit command and a regression check.
</objective>

<tasks>
<task type="feature">
  <name>Add a standard application-menu Quit command and regression check</name>
  <files>src/macos-host/LFHostApplication.m, docs/native-macos-host.md, scripts/check-macos-player.sh</files>
  <action>Create the first-level LibFuturo application menu and add “Quit LibFuturo” targeting NSApp's `terminate:` action with the Command-Q key equivalent. Keep File > Open unchanged. In the existing installed-host test build, assert the application-menu title, Quit item, target/action, key equivalent, and Command modifier during test-mode startup so a regression fails the existing app smoke route.</action>
  <verify><automated>./scripts/check-macos-player.sh --build; ./scripts/check-macos-player.sh --tests '^native_open_retry$'; ./scripts/check-macos-player.sh --docs; bash -n scripts/check-macos-player.sh scripts/install-macos-player-local.sh; git diff --check</automated></verify>
  <done>The product app presents the standard Quit command and Command-Q; the existing automated macOS player build and installed-host checks pass, and the local Applications copy updates when it is not running.</done>
</task>
</tasks>
