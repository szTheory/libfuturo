# LibFuturo browser player

Plays your own NTSC NES `.nes` and Atari 7800 `.a78` files in desktop Chrome.

```sh
scripts/play-web.sh               # build, serve on 127.0.0.1 and open Chrome
scripts/play-web.sh --no-open     # build and serve
scripts/play-web.sh --build-only  # build into build/browser-player/dist
```

The build needs Docker (it uses a pinned Emscripten image) and Node. Battery
saves live in this browser's IndexedDB (`libfuturo-saves`): the player saves
about a second after the game writes, keeps the current copy plus five earlier
copies, and offers export/import and "Restore earlier save". A save loads after
an upgrade when its content, format and extent still match; build ids are never a
gate. Only one tab writes a given game; a second tab still plays with saving off.
Storage is best effort, so only the last moment can be lost if the page closes
suddenly. The shipped 7800 player uses the proline configuration, which reports
no battery media, so 7800 player saves write nothing and stay off until Phase 16.

## Using the module in another page

Copy these files from `build/browser-player/dist` into one folder:

- `libfuturo-player.mjs`
- `saves.mjs`
- `audio-worklet.mjs`
- `libfuturo-a7800.mjs`
- `libfuturo-a7800.wasm` (serve as `application/wasm`)
- `libfuturo-nes.mjs`
- `libfuturo-nes.wasm` (serve as `application/wasm`)
- `NOTICE-palette.md` (licence notice for the colour palette)

The page must be served over HTTPS or from localhost. It needs no special response headers. Under a Content-Security-Policy, `script-src` needs `'self' 'wasm-unsafe-eval'`.

```js
import { createPlayer } from "./player/libfuturo-player.mjs";

const player = createPlayer(canvas, { assetBase: "/player/", onState });
await player.load(file);
```

`createPlayer` is synchronous. `canvas` must be inside an element whose size does not depend on the canvas: that element is the box the picture is fitted to, and the page centres the canvas in it. `assetBase` is the URL of the folder holding the files above (default `./`).

### Methods

| Method | What it does |
|--------|--------------|
| `load(file)` | Takes a `File` or `Uint8Array` and starts playing with sound. Stops the current game first; the latest call wins. Call it from a user gesture, or sound may stay blocked. |
| `pause()` | Pauses. The game stays paused across tab switches. |
| `resume()` | Resumes, and retries blocked sound. Call it from a click. |
| `reset()` | Holds the console's Reset switch for a few frames. No-op for NES, which has no Reset control. |
| `setMuted(boolean)` | Mutes or unmutes. Holds across loads; not stored. |
| `setSharpPixels(boolean)` | `false` (default) is TV shape, `true` is Sharp pixels. Holds across loads; not stored. |
| `flushSave()` | Copies the live battery bytes and commits them if they changed. Returns a promise. |
| `exportSave()` | Returns `{ ok: true, bytes, extent, identity }` for the live battery media, or `{ ok: false, reason: "disabled" }` when saving is off or the game has no battery, or `{ ok: false, reason: "media" }` when the live media could not be copied. |
| `inspectImport(bytes)` | Returns `{ ok, unchanged }` or `{ ok: false, reason: "size" }`; never writes. |
| `importExtent()` | Returns the byte size a `.sav` must have for the loaded game, or `0` when no save session exists. |
| `applyImport(bytes)` | Imports checked bytes and backs up the current copy; returns `{ applied, unchanged? }`. |
| `listHistory()` | Returns earlier copies as `{ revision, committedAt, extentBytes }`, newest first, without payloads. |
| `restore(revision)` | Restores an earlier copy, backing up the current copy first. |
| `deleteSave()` | Explicitly deletes the stored save. |
| `destroy()` | Removes every listener and observer and closes sound. Safe to call twice and during a load; later calls do nothing. |

### State

`onState({ state, code, detail, system, audioBlocked, muted, saveState, saveStatus, saveNotice })` is called on every change.

| `state` | Meaning |
|---------|---------|
| `idle` | Nothing loaded (not reported before the first `load`) |
| `loading` | A file is loading |
| `playing` | The game is running |
| `paused` | Paused by `pause()` |
| `suspended` | Paused because the tab is hidden or the window lost focus; resumes by itself |
| `error` | See `code` and `detail` |

`saveState` is `none`, `fresh`, `restored`, `refused`, `busy`, `unavailable`, `conflict` or `deleted`. `saveStatus` is `idle`, `saving`, `saved` or `error`. `saveNotice` is a sentence for the current save state, or `null`. `audioBlocked` is true while the game plays without sound because the browser refused it.

### Errors

`createPlayer` throws, and a failed `load` rejects, with an `Error` carrying `code` and `detail`. The same pair reaches `onState`. The player stays usable after a rejected load.

| `code` | `detail` | When |
|--------|----------|------|
| `insecure-context` | a sentence | `createPlayer` outside HTTPS or localhost |
| `unsupported` | `PAL cartridges are not supported` | A PAL NES or 7800 file |
| `unsupported` | `the file is too large` | Over 1,048,704 bytes for `.a78`, or 64 MiB for `.nes` |
| `unsupported` | `this cartridge type is not supported` | The core refuses the cartridge |
| `failed` | `unreadable` | Not a `.nes` or `.a78` game that can be loaded |
| `failed` | `startup` | The wasm or core could not start |
| `failed` | `stopped` | The core halted while running (reported through `onState` only) |

### What the module owns

The frame loop, sound, sizing, the controller, the keyboard and the save store. It writes no text into the page; the page owns all wording, the file pickers, save controls and fullscreen. For fullscreen, call `requestFullscreen()` on the canvas's parent.

The canvas gets `tabindex="0"` if it has none, and reads keys only while it has focus: arrows, Z or Space (button 1 on the 7800, A on NES), X (button 2 on the 7800, B on NES), Enter (Reset on the 7800, Start on NES) and Right Shift (Select). Tab is left to the browser. The first connected controller with the standard layout works alongside the keyboard: D-pad or left stick, bottom face button (1 on the 7800, B on NES), right face button (2 on the 7800, A on NES), Start (Reset on the 7800, Start on NES) and Back (Select).

The module sets the canvas's size, its `position: relative`, `left` and `top`, so that one canvas pixel is exactly one screen pixel. Do not style those, and do not scale the canvas with CSS transforms.

### Picture

The height is always a whole multiple of the console's picture, at least 1x.

- **TV shape** keeps the console's shape (the 7800's pixels are 6:7, narrower than square; the NES's are 8:7 at 256x240). Only screen columns that fall across two game pixels are blended.
- **Sharp pixels** uses the same whole multiple across and down, with no blending; the picture is about 17% wider than on a TV.

## Checks

```sh
node --test tests/web-module/*.test.mjs                  # no build needed
scripts/play-web.sh --build-only
node --test tests/web-module/wasm/*.test.mjs tests/web-module/parity/parity.test.mjs
node tests/web-module/smoke.mjs                          # headless Chrome
node tests/web-module/smoke.mjs --headed --measure       # opens a window for about 40 s
```
