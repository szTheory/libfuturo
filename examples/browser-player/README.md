# LibFuturo browser player

Plays your own NES `.nes` and Atari 7800 `.a78` or headerless `.bin` files in
desktop Chrome. The 7800 plays NTSC and PAL; NES PAL cartridges are refused.
PAL 7800 games are drawn with the warm NTSC palette, so their colours are an
approximation, not accurate PAL output.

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
suddenly.

SaveKey is supported for 7800 games. A cartridge header that declares SaveKey
attaches it automatically; the player can attach it for a game that saves
without declaring it. High-score (HSC) saving is unsupported, and an HSC-only
cartridge says so. A NES Reset is a power cycle: it reloads the same cartridge
bytes and restores the game's save.

## The release folder

`scripts/play-web.sh --build-only` writes a folder Playstead can copy and serve
with no npm, no Emscripten and no special server headers. The folder is fixed
`index.html`, fixed `boot.mjs` and a `manifest.json` that names every other
asset with its SHA-256 and the pinned core identities. `boot.mjs` fetches the
manifest and dynamically imports the page, player, save rules and core modules
it names, so a clean copy with digest-renamed files and a rewritten manifest
runs unchanged. The page carries its own strict meta content security policy;
`NOTICE.md` and the Apache-2.0 `LICENSE` ship beside it, and the footer's
Licence notices link resolves to `NOTICE.md`.

The release test checks that the manifest covers every shipped file with a
matching digest, that the core identities match the pins, and that a clean
digested copy still resolves every file. Repeated mount and destroy, including
destroy during load, are covered by the lifecycle test.

## Using the module in another page

The release folder ships these files:

- `index.html`, `boot.mjs`, `manifest.json`
- `page.mjs`, `libfuturo-player.mjs`, `saves.mjs`, `audio-worklet.mjs`,
  `core-protocol.mjs`, `pacing.mjs`, `in-process-host.mjs`, `core-worker.mjs`,
  `worker-host.mjs`, `player.css`
- `libfuturo-a7800.mjs` and `libfuturo-a7800.wasm` (serve as `application/wasm`)
- `libfuturo-nes.mjs` and `libfuturo-nes.wasm` (serve as `application/wasm`)
- `NOTICE.md` and `LICENSE`

A page that uses the release folder needs only `<script type="module" src="boot.mjs">`
and the meta CSP. `boot.mjs` calls `page.start({ createPlayer, importSizeMatches, files })`;
`files` carries the manifest names as `{ a78: { module, wasm }, nes: { module, wasm }, audioWorklet, saveRules, pacing, coreProtocol, host, worker, workerHost }`.

To embed the module directly, copy `libfuturo-player.mjs`, `saves.mjs`,
`audio-worklet.mjs`, `core-protocol.mjs`, `pacing.mjs`, `in-process-host.mjs`,
`core-worker.mjs`, `worker-host.mjs`,
both module/wasm pairs and the notices, then serve them from one folder over
HTTPS or localhost. The page needs no special response
headers; under a Content-Security-Policy, `script-src` needs `'self' 'wasm-unsafe-eval'`.

```js
import { createPlayer } from "./player/libfuturo-player.mjs";

const player = createPlayer(canvas, { assetBase: "/player/", onState });
await player.load(file, { region: "auto", saveKey: false });
```

`createPlayer` is synchronous. `canvas` must be inside an element whose size does not depend on the canvas: that element is the box the picture is fitted to, and the page centres the canvas in it. `assetBase` is the URL of the folder holding the files above (default `./`). Pass `files` when the folder names assets from a manifest instead of using the fixed names.

### Methods

| Method | What it does |
|--------|--------------|
| `load(source, options)` | Takes a `File` or `Uint8Array` and starts playing with sound. Set `startPaused: true` to wait for `resume()` before advancing the first frame. `region` is `auto` (default), `ntsc` or `pal`; `saveKey` attaches a SaveKey the header did not declare; `system` and `headerless` let a reload of retained bytes name the machine. Stops the current game first; the latest call wins. Call it from a user gesture, or sound may stay blocked. |
| `pause()` | Pauses. The game stays paused across tab switches. |
| `setFastForward(true/false)` | During play, run two guest frames per normal frame without audio, or resume normal timing. The catch-up limit still applies. Pausing clears fast-forward. |
| `resume()` | Resumes, and retries blocked sound. Call it from a click. |
| `reset()` | NES: power cycle, reloading the same cartridge bytes and restoring its save. 7800: holds the console's Reset switch for a few frames. Returns a promise. |
| `captureState({ withFrame: true })` | Returns the snapshot and a copy of the latest video frame for a transient preview. The optional frame is separate from the snapshot bytes. |
| `previewFrame(frame)` | Paints a captured frame while paused without changing the machine. Omit the frame to redraw the live picture. |
| `setSwitch(name, pressed)` | 7800 console switches `pause`, `reset` and `select`; holds the bit while `pressed` is true. No-op for NES. |
| `setDifficulty(side, a)` | 7800 left or right difficulty switch; `a` true is A, false is B (the default). No-op for NES. |
| `setRegion(value)` | Reloads the 7800 cartridge as `auto`, `ntsc` or `pal`. No-op for NES. |
| `setSaveKey(on)` | Reloads the 7800 cartridge with a SaveKey attached or off. A header that declares SaveKey keeps it on. |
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

`onState({ state, code, detail, system, region, regionSource, saveDevice, saveKey, highScore, geometry, audioBlocked, muted, saveState, saveStatus, saveNotice })` is called on every change.

| `state` | Meaning |
|---------|---------|
| `idle` | Nothing loaded (not reported before the first `load`) |
| `loading` | A file is loading |
| `playing` | The game is running |
| `paused` | Paused by `pause()` |
| `suspended` | Paused because the tab is hidden or the window lost focus; resumes by itself |
| `error` | See `code` and `detail` |

`system` is `nes` or `a78` (a `.bin` reports `a78`). `region` is `ntsc` or `pal`; `regionSource` is `header`, `selected` or `prompt`. `saveDevice` is `savekey`, `hsc` or `null`; `saveKey` is `declared`, `attached` or `off`; `highScore` is `unsupported` when the cartridge declares HSC. `geometry` is `{ width, height, parNum, parDen }` for the loaded picture.

`saveState` is `none`, `fresh`, `restored`, `refused`, `busy`, `unavailable`, `conflict` or `deleted`. `saveStatus` is `idle`, `saving`, `saved` or `error`. `saveNotice` is a sentence for the current save state, or `null`. `audioBlocked` is true while the game plays without sound because the browser refused it.

### Errors

`createPlayer` throws, and a failed `load` rejects, with an `Error` carrying `code` and `detail`. The same pair reaches `onState`. The player stays usable after a rejected load.

| `code` | `detail` | When |
|--------|----------|------|
| `insecure-context` | a sentence | `createPlayer` outside HTTPS or localhost |
| `unsupported` | `PAL cartridges are not supported` | A PAL NES cartridge |
| `unsupported` | `the file is too large` | Over 1,048,704 bytes for `.a78`/`.bin`, or 64 MiB for `.nes` |
| `unsupported` | `this cartridge type is not supported` | The core refuses the cartridge |
| `failed` | `unreadable` | Not a `.nes`, `.a78` or `.bin` game that can be loaded |
| `failed` | `startup` | The wasm or core could not start |
| `failed` | `stopped` | The core halted while running (reported through `onState` only) |
| `region` | `choose NTSC or PAL` | A headerless `.bin` loaded without an explicit region |

### Privacy

The page never displays the chosen file's name, path or bytes; it names the
detected system. The export download name is the chosen game's basename plus
`.sav`, and that name is local to the browser download. The release manifest,
file digests and asset paths are never rendered, and no file name, path or ROM
bytes enter the save record.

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
node --test tests/web-module/*.test.mjs                  # no build needed (the bundle test needs the tool below)
scripts/play-web.sh --build-only
node --test tests/web-module/wasm/*.test.mjs tests/web-module/parity/parity.test.mjs
node tests/web-module/smoke.mjs                          # headless Chrome
node tests/web-module/smoke.mjs --headed --measure       # opens a window for about 40 s
```

The bundle test runs the same esbuild transform Playstead uses. It is a pinned
tool, not a dependency, and it stays in ignored `.local/`; the test fails with
this recipe when it is missing:

```sh
mkdir -p .local/tools/esbuild
curl -sSL -o .local/tools/esbuild/darwin-arm64.tgz \
  https://registry.npmjs.org/@esbuild/darwin-arm64/-/darwin-arm64-0.28.2.tgz
echo '1980cde09749094452b20d36ff267585ccb3f72749c7bc97291cd9996ccf5a2a  .local/tools/esbuild/darwin-arm64.tgz' | shasum -a 256 -c -
tar -xzf .local/tools/esbuild/darwin-arm64.tgz -C .local/tools/esbuild
node --test tests/web-module/bundle.test.mjs
```

The release archive is the built folder as shipped, zipped deterministically
(sorted list, fixed mtime, `zip -X -D`). `--check` builds it twice, proves the
two SHA-256 values match, and writes the identity record to
`.local/phase24/release.json`:

```sh
scripts/release-browser-player.sh --check
```

Neither the shipped folder nor the archive needs npm, a build step or a special
server header.
