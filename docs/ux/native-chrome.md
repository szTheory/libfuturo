# Native shell chrome

The native shell owns the app menu, the About panel, the update and open dialogs, licence notices, window chrome and the quit hold. The page owns everything inside the window. This file is the spec for those shell surfaces and the place their screenshots land.

**Status:** complete for the shipped Electron shell (FuturoPlayer 0.1.0). Copy is read from the implementation under [`electron/`](../../electron/) and the product strings in the private naming note (`futuroplayer-naming.md` §8). Screenshots are captured by the owner with the commands below; no capture is committed yet.

**Rule:** the shell never speaks for the page. Gameplay wording belongs to the page; the shell owns menus, dialogs, About and release notes. The shell never adds the app name to the window title.

**Product name:** always `FuturoPlayer`, one word, capital F and capital P. `libfuturo` stays lowercase and names the project and SDK, never the player.

## Surfaces

| Surface | Platform | Canonical copy | States |
|---|---|---|---|
| Application menu, About item | macOS | `About FuturoPlayer` | The app-menu role builds it from the app name (`FuturoPlayer`); it opens the About panel. |
| About panel | all | Title `FuturoPlayer`, the version beside it, `Bundled browser player <version>`, and `Apache-2.0` | The bundled player version reads `unknown` when the payload manifest is missing or invalid, never `null`. |
| Application menu, update item | all | `Check for Updates…` | In Help on every platform today. Absent when no handler is installed. The naming note's macOS app-menu placement is the v2.8 target, not the shipped position. |
| Update dialog | all | Title `Check for Updates`; message `FuturoPlayer <version>`; detail `Bundled browser player <version>`, then `Updates are manual: download the new version and replace the app. There is no automatic update check.`; buttons `Open Releases Page` and `Close` | A manual check only: no network request and no "up to date" result. `Open Releases Page` opens the validated desktop releases URL; a rejected URL opens nothing. |
| Licence notices | all | Window title `FuturoPlayer Licence Notices` | One window; a second request focuses the existing one. It displays `app://libfuturo/NOTICE.md` and allows no navigation to any other document. |
| File menu | all | `Open Game…` with Cmd/Ctrl+O | Opens the native open dialog. It never adds a recent-documents entry. |
| Open dialog | all | System dialog; title `Open Game`; filter `Game files` for `.nes`, `.a78` and `.bin` | Cancel changes nothing. A chosen file is read with a hard 64 MiB bound; only its basename and bytes cross to the page. |
| File associations and OS intake | all | Shell rejection copy below | Accepts a file from Open With, a command-line path, a second instance or a drop. The build does not declare OS file associations yet; see Open questions. |
| Quit with a game running | all | No prompt | One 700 ms hold lets the page flush its save; the app never asks a question on the way out. |
| Window title | all | Mirrors the page title | The shell forwards `document.title` and never appends the app name. |
| Full screen | all | `Full Screen` in View, a checkbox | The shell owns native full screen. The page's Full screen control is intercepted, the page chrome is hidden, and Escape exits. |

## Menus

- **macOS:** app menu (About FuturoPlayer, Services, Hide, Quit), File (`Open Game…`, separator, Close), Edit (standard text editing), View (`Full Screen`, separator, `Reload Player`), Window (standard), Help (`Check for Updates…`, `Licence Notices`).
- **Windows and Linux:** File (`Open Game…`, separator, Close), Edit (standard text editing), View (`Full Screen`, separator, `Reload Player`), Window (standard), Help (`Check for Updates…`, `Licence Notices`).

The packaged menu exposes no reload, force-reload, DevTools or zoom roles. `Reload Player` is a recovery entry with no accelerator. The View toggles mirror the page; a toggle the loaded machine cannot use is disabled, not hidden, so the menu does not jump.

## Shell intake copy

The shell classifies a file before it reaches the page and writes one sentence into the page's status line for 2.5 seconds. The sentence names the reason and the next action; it never names a file, a folder or a path. The first write is announced, later re-asserts are silent.

| Reason | Copy |
|---|---|
| `unsupported` | `That file type is not a game file. Choose a .nes, .a78 or .bin file.` |
| `not-file` | `That is not a game file. Choose a file, not a folder or device.` |
| `too-large` | `That game file is too large to open (over 64 MiB).` |
| `empty` | `That game file is empty.` |
| `unreadable` | `That game file could not be read.` |
| `timeout` | `The game did not respond to that file. Try opening it again.` |

A drag over the window shows one overlay sentence, `Drop a game file to play`, with no file name.

## File associations

The intake allow-list is `.nes`, `.a78` and `.bin`; a file is refused when it is empty, larger than 64 MiB, not a regular file, or unreadable. A path is compared in main-process memory only and is never sent, rendered or logged.

The build configuration does not declare OS file associations yet. Until it does, double-clicking a ROM does not launch FuturoPlayer; the file must arrive through `Open Game…`, Open With, the command line or a drop.

## Quit hold

On the first close with a game loaded, the shell prevents that close, asks the preload to dispatch a real `pagehide`, holds 700 ms, then closes the window. Closing the window quits the app through `window-all-closed`. The hold bounds the loss; it cannot guarantee a save the page did not flush.

## Capture

Screenshots are captured by the owner. The commands capture the screen; they never open a menu or drive the shell. Open the surface by hand first.

1. Open the surface by hand, with no other window and no desktop icons in view. A game file, a save path or an account name must never appear in a capture.
2. Capture the display:

   ```sh
   mkdir -p docs/ux/native-chrome
   screencapture -x -o docs/ux/native-chrome/about-macos@2x.png
   ```

   `-x` silences the shutter, `-o` omits the window shadow. On a Retina display the file holds 2x pixels.
3. Make the 1x copy from the 2x file when the surface was captured on a Retina display, and say in the commit message that it is a downscale:

   ```sh
   sips -Z 1440 docs/ux/native-chrome/about-macos@2x.png \
     --out docs/ux/native-chrome/about-macos@1x.png
   ```

4. Review the image before committing: no path, no developer name, no save data, no other application. Name files `<surface>-<platform>@<scale>.png` and store them beside this file under `docs/ux/native-chrome/`.

## Screenshots

Capture each surface at 1x and 2x on macOS, and at 1x on Windows and Linux when those targets are available. No image is committed until it is a real capture of the shipped shell.

| Surface | macOS | Windows | Linux |
|---|---|---|---|
| Application menu | _pending_ | n/a | n/a |
| About panel | _pending_ | _pending_ | _pending_ |
| Update dialog | _pending_ | _pending_ | _pending_ |
| File open dialog | _pending_ | _pending_ | _pending_ |
| Licence notices | _pending_ | _pending_ | _pending_ |
| Window title | _pending_ | _pending_ | _pending_ |

## Open questions

- **File associations:** add `build.fileAssociations` for `.nes`, `.a78` and `.bin` so a double-click opens FuturoPlayer, then capture the open dialog and the association once on each platform.
- **Update placement and copy:** the naming note's self-updating `Restart to Update to <version>…` is the v2.8 target. Today's shell is a manual dialog with no updater; the two must not be described as one.
- **View toggles:** decide in Phase 41 whether the View menu keeps Full screen, Sharp pixels and Mute, or whether those live only on the page toolbar.
- **Linux update item:** whether Linux keeps a menu item that only opens the release page, or states the newer version inline in About.
- **App icon:** the dark and tinted macOS icon needs an Icon Composer `.icon` file; it is not made yet.
