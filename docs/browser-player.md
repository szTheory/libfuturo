# Local Atari 7800 browser player

This guide covers one local reference player: Muhtari `0.10.0`, API 7,
profile `muhtari-ntsc-v1`, configuration
`muhtari-ntsc-joystick-default`. It is a single NTSC profile proof, not a
general game-compatibility claim.

## Build and run

Build prerequisites are Docker with `linux/amd64` container support, Node.js,
Git, and a native macOS arm64 host for the pinned browser route. The build uses
the digest-pinned Emscripten 7.0.0 image and the installed, relocated API 7
package. No package-manager install is needed.

For a clean checkout, build the browser assets with:

```sh
scripts/check-browser-macos-player.sh --build-only
```

The command prints a run directory under
`build/browser-macos-player/<run-id>/`. Its built assets are in
`build/browser-macos-player/<run-id>/player-build/assets/`.

For a dirty checkout, use the explicit worktree snapshot route:

```sh
scripts/check-browser-host-worktree.sh mac-player-build
```

It prints a preserved asset directory under
`build/browser-host-worktree/<run-id>/mac-player-build/assets/`. The wrapper
copies only tracked source plus the named LibFuturo browser-player inputs into
its snapshot; unrelated untracked files are excluded.

Serve either built asset directory on IPv4 loopback. Replace `<asset-dir>` with
the directory printed by the build command:

```sh
node examples/web-player/serve.mjs --dir <asset-dir> --port 4173
```

Open `http://127.0.0.1:4173/` in a browser on the same computer. The server
binds only to `127.0.0.1` and serves the fixed player asset list. Stop it with
Ctrl-C when finished.

The full local API 7 route and the independent API 8 Linux/amd64 regression are
separate commands and evidence rows:

```sh
scripts/check-browser-host-worktree.sh mac-player
scripts/check-browser-host-worktree.sh all
```

`mac-player` builds the exact dirty-source snapshot, launches visible pinned
Chrome for Testing `158.0.8127.36` on macOS arm64, exercises the player, and
retains its build and qualification reports under
`build/browser-host-worktree/<run-id>/`. Run it from a GUI-capable macOS arm64
session. It uses generated fixtures, a temporary browser profile and HOME,
and Chromium's `--use-mock-keychain` mode. Chromium documents this flag as a
way to avoid its Safe Storage Keychain prompt; it can change subsystem
behavior, so the result qualifies this test configuration. The report records
the flag and cleanup, but does not record whether macOS displayed a Keychain
dialog or prove that every system Keychain access is impossible. If any
Keychain dialog appears, cancel it and stop the run; never choose a
reset/default action. The separate `all` route runs the API 8 Linux/amd64
browser regression; its report does not qualify the API 7 Mac player. The
smoke route is diagnostic only and does not count as full qualification.

## Playing

Choose a local `.a78` file. The file's bytes are read into memory for this tab;
the player does not upload the file or save its bytes, name, or path. Start is
enabled only after the emulator is ready and the file is accepted. Starting a
session is the explicit browser-audio gesture. If the browser suspends audio,
use **Resume audio** when offered; the page reports the observed audio state.
This verifies browser audio processing, not physical speaker output.

Click or tab to the playfield to focus it. While it has focus during play:

- Arrow keys move.
- `Z` or Space presses Button 1.
- `X` presses Button 2.
- Tab leaves the playfield; Reset and Select are named buttons in the controls.

Pause releases held input. Hiding the page pauses the session, and continuing
requires an explicit **Resume session** action. **Stop session** ends the
in-memory game, clears its content selection, and discards gameplay progress;
choose the file again to reopen it. There are no saves or snapshots.

## Evidence and limits

Local reports identify the exact source snapshot, package, profile/configuration,
generated fixtures, built and served asset digests, browser, and observed
scenarios. A passing `mac-player` report establishes only the recorded API 7
Muhtari NTSC route on native macOS arm64 with that pinned Chrome build. A local
result is not hosted CI evidence. Hosted status remains pending until an
authorized remote ref contains the exact tested source and selected workflow.

This player has no PAL mode, saves, snapshots, public hosting, arbitrary-title
compatibility guarantee, or physical-audio qualification. Firefox remains
stopped after its single v2.2 attempt; it was not retried. The API 8 one-button
diagnostic does not replace this API 7 player promise.

The page links to [palette and third-party notices](../src/macos-host/MUHTARI-PALETTE-NOTICES.md).
