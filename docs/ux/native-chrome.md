# Native shell chrome

The native shell owns the app menu, the About panel, update prompts, file dialogs and window chrome. The page owns everything inside the window. This file is the spec for those native surfaces and the place their screenshots land.

**Status:** skeleton. Copy is settled by [the naming note](../../.planning/notes/futuroplayer-naming.md) §8 and [the brand book](../../.planning/brandbook/BRAND.md). Screenshots are captured in Phase 40 and reviewed in Phase 41.

**Rule:** the shell never speaks for the page. Gameplay wording belongs to the page; the shell owns menus, dialogs, About and release notes. The shell never adds the app name to the window title.

## Surfaces

| Surface | Platform | Canonical copy | Notes |
|---|---|---|---|
| Application menu, first item | macOS | `About FuturoPlayer` | Opens the About panel. |
| Application menu, update item | macOS | `Check for Updates…` | Disabled while a check is running. |
| Help menu, update item | Windows, Linux | `Check for Updates…` | First item in Help. Linux checks only and opens the release page. |
| About panel title | all | `FuturoPlayer` | The version appears beside it, never inside the name. |
| About credits | all | `Bundled browser player <version>` plus one update line | One line states the channel and the last check result. |
| Window title | all | Mirrors the page title | The shell never appends `FuturoPlayer`. |
| Update ready | all | `Restart to Update to <version>…` | Installs on quit; the game save flushes first. |
| Update check failed | all | `Could not check for updates. <reason>` | The reason is the feed's sentence when it gives one. |
| File open dialog | all | System dialog | Filters `.nes`, `.a78` and `.bin`; the page never shows the chosen path. |
| Open failed | all | `This file is not a game that can be loaded.` | The page shows the detailed cause after the load starts. |
| Licence notices | all | `FuturoPlayer Licence Notices` | Opens the bundled notice file. |
| Quit with a game running | all | No prompt | The save flushes on quit; the game is not paused to ask. |

## Menus

- **macOS:** app menu (About, Check for Updates…, Services, Hide, Quit), File (Open…), Edit (standard text editing only where a field exists), View (Full screen, Sharp pixels, Mute with checked state), Window (standard), Help (Licence notices).
- **Windows and Linux:** File (Open…, Quit), View (Full screen, Sharp pixels, Mute with checked state), Help (Check for Updates…, Licence notices, About).

Menu items mirror the page's view toggles and keep their checked state in sync. A toggle the loaded machine cannot use is disabled, not hidden, so the menu does not jump.

## Dialogs

- **About:** name, version, bundled browser player version, one update line, licence notices link.
- **Update ready:** one sentence, `Restart to Update` and `Later`. `Later` leaves the game running.
- **Open failed:** the shell reports only that the file could not be opened; the page owns the specific reason.

## Screenshots

Capture each surface at 1x and 2x on macOS, and at 1x on Windows and Linux when those targets are available. Store them beside this file under `docs/ux/native-chrome/`.

| Surface | macOS | Windows | Linux |
|---|---|---|---|
| Application menu | _pending_ | n/a | n/a |
| About panel | _pending_ | _pending_ | _pending_ |
| Update ready | _pending_ | _pending_ | _pending_ |
| File open dialog | _pending_ | _pending_ | _pending_ |
| Licence notices | _pending_ | _pending_ | _pending_ |
| Window title | _pending_ | _pending_ | _pending_ |

## Open questions

- Whether the View menu toggles belong in the menu at all, or only on the page toolbar. Decide in Phase 41 with the redesigned chrome.
- Whether Linux keeps a menu item that only opens the release page, or states the newer version inline in About.
- The dark and tinted macOS app icon needs an Icon Composer `.icon` file; it is not made yet.
