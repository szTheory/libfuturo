# The player host contract

FuturoPlayer is one player with two hosts today: the desktop shell and the
browser page. A third is coming — **Playstead**, the library and continuity
product, will run FuturoPlayer as its player rather than build one. This note
records the seams that exist, the contract they should settle into, and the
order to build it in. It is a design record; only the parts marked **today**
are shipped.

## What exists today

- **The player module** (`libfuturo-player.mjs`, `createPlayer`) is already a
  command surface: `load`, `pause`, `resume`, `reset`, `setMuted`,
  `setSharpPixels`, `setRegion`, `setSaveKey`, `flushSave`, `exportSave`,
  `importSave` (inspect/extent/apply), `listHistory`, `restore`, `deleteSave`,
  `captureState`, `restoreState`, `destroy`.
- **The page** (`page.mjs`) owns every visible string, the file picker, the
  launcher, recents, the in-game menu and fullscreen. It talks to the shell
  through `window.lfHome` (five methods returning names, opaque ids and enums
  only) and through window events (`lf:open-recent`, `lf:recents-request`,
  `lf:home-request`). The shell talks back through preload-forwarded channels
  (`lf:open-game`, `lf:recents`, `lf:fullscreen-*`).
- **The native menu** (`electron/menu.cjs`) is explicit: File → Open Game…,
  View → Full Screen / Reload Player, Help → notices and updates. It has no
  gameplay commands.
- **Diagnostics** exist as read-only mirrors for the gate (`window.__state`,
  `window.__home`), not as a contract.

The gap: everything above is either engine-level or shell-specific. Nothing
defines what a *host* may ask the running player to do, what it may ask about
it, or what the player announces back. Playstead would have to reach into
`page.mjs` internals, which is exactly the coupling to avoid.

## The contract

One versioned object, installed by the host before boot, and the same payloads
whether the host is Electron, an iframe or a webview.

### Commands (host → player)

| Command | Meaning |
| --- | --- |
| `load({ bytes, name, system? })` | Play a game the host already holds. No dialog, no path. |
| `pause()` / `resume()` | Stop and continue the machine without opening the menu. |
| `saveState()` | Capture a state now; resolves with the record or a typed refusal. |
| `restoreState({ slot? })` | Restore the newest compatible state, or the named one. |
| `reset()` | Reset the machine, preserving the game save. |
| `openMenu()` / `closeMenu()` | Show or dismiss the in-game menu. |
| `exportSave()` / `importSave({ bytes })` | Hand the game save to the host or take one. |
| `setMuted(bool)` | The one setting a host may drive without the menu. |
| `quit()` | Tear the game down and tell the host the player is idle. |

Every command returns `{ ok: true, … }` or `{ ok: false, code }` where the code
is one of the existing refusal codes (`unavailable`, `refused`, `limit`,
`incompatible`). Nothing throws across the boundary.

### Queries (host → player)

| Query | Returns |
| --- | --- |
| `status()` | `{ mode, state, game, system, region, menuOpen }` |
| `capabilities()` | `{ saves, saveStates, regions, saveKey }` for the loaded machine |
| `provenance()` | Core, version, build id, profile, module version |

`capabilities()` is the query that would have answered "can this NES game save
a state?" without reading the documentation.

### Events (player → host)

`ready`, `game-loaded`, `state-changed`, `save-written`, `state-saved`,
`state-restored`, `error`, `exit-requested`, `menu-opened`, `menu-closed`.

Events are announcements, never requests: a host that wants to act calls a
command.

### Transport

- **Electron:** the preload installs `window.lfPlayer` and re-dispatches
  commands as `lf:command` window events; the page answers through
  `lf:event`. The bridge stays narrow: no path, no arbitrary IPC handle.
- **iframe / webview:** the same JSON payloads over `postMessage`, with an
  origin check. The page accepts a host only when one was configured at boot,
  so a stray frame cannot drive it.

## Two modes

- **Full app** (today): launcher, folders, recents, file picker, in-game menu.
- **Player only** (new): no launcher, no recents, no file picker. The host
  supplies the game bytes and owns navigation. The page keeps the picture, the
  in-game menu, save and state handling, and the input mapping.

The mode is a boot option, not a build: one payload serves both.

## The in-game menu

Reuse is the default, because Playstead's glossary already defines the in-game
menu as "the Player controls available during gameplay", and the page owns the
one that works today. But a host must be able to shape it:

1. **Add items** — `addMenuItem({ id, label, icon, onSelect })`. Playstead can
   add "Return to library" or "Favorite" without forking the page.
2. **Replace a built-in** — `setMenuItem("return-to-launcher", { label, onSelect })`
   so the same row means Playstead's library instead of the launcher.
3. **Own it entirely** — `setMenuMode("host")` hides the page's sheet; the host
   renders its own and calls `closeMenu()` when it is done. The page still
   pauses the machine and traps focus correctly.

Items are data (id, label, icon name from the existing set, enabled predicate),
so the menu stays one visual system whichever host drives it.

## How Playstead consumes it

Three routes, in order of cost:

1. **Launch the installed app** with the game (file association, drag, or a
   documented command line). Zero new code in Playstead; the contract is only
   needed for the deeper routes. This is the v1 route.
2. **Embed the payload** — the same release folder served over `app://` or a
   local origin inside Playstead's own Electron app, driven through
   `window.lfPlayer` in player-only mode.
3. **Use the browser module directly** in Playstead's web UI, with Playstead
   rendering its own chrome and calling the engine API.

Route 1 ships first; route 2 is why the contract and the player-only mode
exist.

## What must not change

- A path never reaches the page. The host resolves a game and hands over bytes
  or an opaque id.
- Saves and states stay keyed by content hash, build, profile and
  configuration; a host cannot make a foreign state load.
- No network at play time; the CSP and the static release folder stay.
- The page owns its wording; a host may add items but not rewrite the page's
  sentences silently.

## Build order

1. **Command channel + native menu items.** Install `window.lfPlayer` in the
   preload, add `saveState`, `restoreState`, `reset`, `pause`/`resume` and the
   `status`/`capabilities` queries to the page, and put Save State, Restore
   State and Reset in the app's Game menu, enabled from `capabilities()`. This
   closes the "the menu bar has no save state" gap and proves the contract with
   its first real consumer.
2. **Player-only mode.** A boot option that skips the launcher, recents and
   picker and takes `load()` from the host.
3. **Menu composition.** Host-added and host-replaced items, then host-owned
   mode.
4. **Playstead adapter.** The first host outside this repository; it consumes
   the contract, not the page.

## Open questions

- **Whose store when embedded?** The page keeps saves and states in IndexedDB
  under its origin. A Playstead-hosted player may want custody in Playstead's
  own store instead; the contract already allows a host-supplied store, and
  that should be decided before route 2.
- **Recents and favorites ownership.** Both belong to Playstead when it hosts
  the player. The page should never grow a second library.
- **Menu icon vocabulary.** Host-added items need an icon name from the
  existing set, or a host-supplied glyph. Extending the set is cheap; letting a
  host inject arbitrary SVG is not.
