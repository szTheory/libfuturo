# LibFuturo browser player

Plays your own NTSC Atari 7800 `.a78` file in desktop Chrome. NES is not supported yet.

```sh
scripts/play-web.sh               # build, serve on 127.0.0.1 and open Chrome
scripts/play-web.sh --no-open     # build and serve
scripts/play-web.sh --build-only  # build into build/browser-player/dist
```

The build needs Docker (it uses a pinned Emscripten image) and Node. The player writes no saves: your file stays in the tab, and progress is lost on reset, on loading another game and when the page closes.

## Using the module in another page

Copy these files from `build/browser-player/dist` into one folder:

- `libfuturo-player.mjs`
- `audio-worklet.mjs`
- `libfuturo-a7800.mjs`
- `libfuturo-a7800.wasm` (serve as `application/wasm`)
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
| `reset()` | Holds the console's Reset switch for a few frames. |
| `setMuted(boolean)` | Mutes or unmutes. Holds across loads; not stored. |
| `setSharpPixels(boolean)` | `false` (default) is TV shape, `true` is Sharp pixels. Holds across loads; not stored. |
| `destroy()` | Removes every listener and observer and closes sound. Safe to call twice and during a load; later calls do nothing. |

### State

`onState({ state, code, detail, audioBlocked, muted })` is called on every change.

| `state` | Meaning |
|---------|---------|
| `idle` | Nothing loaded (not reported before the first `load`) |
| `loading` | A file is loading |
| `playing` | The game is running |
| `paused` | Paused by `pause()` |
| `suspended` | Paused because the tab is hidden or the window lost focus; resumes by itself |
| `error` | See `code` and `detail` |

`audioBlocked` is true while the game plays without sound because the browser refused it.

### Errors

`createPlayer` throws, and a failed `load` rejects, with an `Error` carrying `code` and `detail`. The same pair reaches `onState`. The player stays usable after a rejected load.

| `code` | `detail` | When |
|--------|----------|------|
| `insecure-context` | a sentence | `createPlayer` outside HTTPS or localhost |
| `unsupported` | `PAL cartridges are not supported` | PAL file |
| `unsupported` | `the file is too large` | Over 1,048,704 bytes |
| `unsupported` | `this cartridge type is not supported` | The core refuses the cartridge |
| `failed` | `unreadable` | Not a `.a78` game that can be loaded |
| `failed` | `startup` | The wasm or core could not start |
| `failed` | `stopped` | The core halted while running (reported through `onState` only) |

### What the module owns

The frame loop, sound, sizing, the controller and the keyboard. It writes no text into the page; the page owns all wording, the file picker and fullscreen. For fullscreen, call `requestFullscreen()` on the canvas's parent.

The canvas gets `tabindex="0"` if it has none, and reads keys only while it has focus: arrows, Z or Space (button 1), X (button 2), Enter (Reset) and Right Shift (Select). Tab is left to the browser. The first connected controller with the standard layout works alongside the keyboard: D-pad or left stick, bottom face button (1), right face button (2), Start (Reset) and Back (Select).

The module sets the canvas's size, its `position: relative`, `left` and `top`, so that one canvas pixel is exactly one screen pixel. Do not style those, and do not scale the canvas with CSS transforms.

### Picture

The height is always a whole multiple of the console's picture, at least 1x.

- **TV shape** keeps the console's shape (the 7800's pixels are 6:7, narrower than square). Only screen columns that fall across two game pixels are blended.
- **Sharp pixels** uses the same whole multiple across and down, with no blending; the picture is about 17% wider than on a TV.

## Checks

```sh
node --test tests/web-module/*.test.mjs                  # no build needed
scripts/play-web.sh --build-only
node --test tests/web-module/wasm/*.test.mjs tests/web-module/parity/parity.test.mjs
node tests/web-module/smoke.mjs                          # headless Chrome
node tests/web-module/smoke.mjs --headed --measure       # opens a window for about 40 s
```
