# The player host contract

FuturoPlayer is one player with two hosts today: the desktop shell and the
browser page. A third is coming — **Playstead**, the library and continuity
product, will use FuturoPlayer as its player rather than build one. This note
records the seams that exist, the contract they should settle into, and the
order to build it in. It is a design record; only the parts marked **today**
are shipped.

The shape below was checked with Playstead's own agent on 2026-12-23. Its
constraints are binding on this design: Playstead's `/api/v1` JSON control
plane stays its protocol, it owns custody, identity and navigation, and save
states are never progress.

**Owner decision, 2026-12-24:** the first host is **Playstead's Electron app**.
FuturoPlayer is the reference implementation and should live off the land
inside it — the same release payload, the same preload bridge, perfect
integration, no second player. The process adapter below stays as the route
for a native client later; it is not the near-term one.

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
it, or what the player announces back.

## The contract

One versioned payload set, the same whether the host is our own shell, a
process adapter or (later) a web view. A field added later is optional; a
removal or a new requirement is a new major version with a migration note.

### Commands (host → player)

| Command | Meaning |
| --- | --- |
| `load({ id, bytes, name, system? })` | Play a game the host already holds. `id` is the host's opaque asset id; a path or filename is never identity. |
| `pause()` / `resume()` | Stop and continue the machine without opening the menu. |
| `saveState({ idempotencyKey })` | Capture a state now; resolves with the record, its compatibility fingerprint, or a typed refusal. |
| `restoreState({ slot?, idempotencyKey })` | Restore the newest compatible state, or the named one. |
| `reset()` | Reset the machine, preserving the game save. |
| `openMenu()` / `closeMenu()` | Show or dismiss the in-game menu. |
| `exportSave()` / `importSave({ bytes, idempotencyKey })` | Hand the game save to the host or take one. |
| `setMuted(bool)` | The one setting a host may drive without the menu. |
| `quit()` | Flush, tear the game down, and report the session outcome. |

Every command returns `{ ok: true, … }` or `{ ok: false, code }` where the code
is one of the existing refusal codes (`unavailable`, `refused`, `limit`,
`incompatible`). Nothing throws across the boundary. Every command that
mutates durable state carries an `idempotencyKey` from the host, so a retried
command never writes twice.

### Queries (host → player)

| Query | Returns |
| --- | --- |
| `status()` | `{ mode, state, game, system, region, menuOpen, playerVersion, contractVersion, source, lastError }` |
| `capabilities()` | `{ saves, saveStates, regions, saveKey }` for the loaded machine |
| `preflight({ bytes, name })` | `{ compatible, system, size, reason }` before any play |
| `identity()` | `{ contentSha256, size }` for the loaded game |
| `provenance()` | Core, version, build id, profile, module version |

`preflight` and `identity` exist because Playstead must prove exact original
bytes and decide compatibility before a window opens. `capabilities()` is the
query that answers "can this NES game save a state?" without documentation.

### Events (player → host)

`ready` (with `playerVersion`, `contractVersion` and `source: dev | release`), `session-start` (with `id`, `contentSha256`, `size`, `system`),
`state-changed`, `save-written`, `save-flushed`, `state-saved`,
`state-restored`, `session-end` (with the durable outcome: flushed or not,
bytes written, last error), `error`, `exit-requested`, `menu-opened`,
`menu-closed`.

Events are announcements, never requests: a host that wants to act calls a
command. A host may ignore events and re-read durable state, which is how
Playstead's client converges.

### Transport

The contract is transport-agnostic, with one adapter per transport:

- **In-process (our own shell, today):** the preload installs the command and
  query surface, dispatches commands as `lf:command` window events and
  forwards `lf:event` announcements over IPC. The bridge stays narrow: no
  path, no arbitrary IPC handle.
- **Process (Playstead's adapter):** the adapter is Playstead-owned and launches
  the player as a child process with an opaque asset id, the path to the
  verified bytes (or a read-only file descriptor), a writable outcome path, a
  session id and a contract version. No token, credential or user-identifying
  value ever goes in argv; a control token, if one is needed, travels through
  the environment or an inherited descriptor. The player writes nothing
  outside the paths it was granted.
- **Web view (only behind a host adapter):** the same JSON over
  `postMessage`, with an origin check.

## The process adapter

Playstead's recorded adapter contract is: discover → materialize → preflight →
launch → observe a safe save flush → collect the persistent save revision.
Emulator and core options, and BIOS materialization, stay in the adapter. The
player's side of that is two modes.

### Preflight (headless)

Before any window opens, the adapter needs a verdict and the identity:

- the system the asset claims and whether the player supports it, with a
  reason when it does not;
- byte size and SHA-256, confirmed against the bytes on disk;
- the compatibility verdict — core, build, profile, configuration, platform —
  with a reason string when incompatible;
- region and patch readiness (BIOS materialization stays adapter-owned);
- save presence and fingerprint, so the host can be honest about Continue
  versus New;
- the player version and licence id, recorded in the session.

The natural shape is a headless mode of the same binary: read the file, print
one JSON object, exit. It shares the load path's checks, so preflight and load
cannot disagree.

### Session

A launched session streams line-delimited JSON on stdout — one event per line,
each with the schema version, ordered, with `game-loaded`,
`save-flush-observed`, `state-saved`, `state-restored`, `error` and
`exit-requested` at minimum. Every log line goes to stderr, so a stray log can
never break the stream.

On exit the player writes an outcome file atomically (`.part`, then rename)
with the final durable record; the file is authoritative. A crash or a kill
leaves a reconcilable state and never a partially committed save. The same
session id must not double-write a save, so every durable write is idempotent
by session.

The adapter may also open a control endpoint — loopback or a Unix socket only,
never a wildcard address, a per-launch random token delivered out of band,
torn down on exit. It is an internal detail, never the protocol; the adapter
still owns process lifecycle and the authoritative outcome.

### The outcome record

The outcome file is authoritative on exit and is safe to log: it contains no
filesystem path, user name, device or team id.

```json
{
  "schemaVersion": 1,
  "sessionId": "…",
  "assetId": "…",
  "playerVersion": "…",
  "licenceId": "…",
  "exitReason": "clean | crash | killed",
  "startedAt": "…",
  "endedAt": "… (best effort on crash)",
  "game": { "contentSha256": "…", "size": 0, "system": "nes" },
  "save": { "flushed": true, "bytes": 0, "localRevision": 1, "conflict": false },
  "states": [{
    "slot": "…",
    "fingerprint": {
      "core": "…", "build": "…", "profile": "…",
      "configuration": "…", "platform": "…"
    }
  }],
  "errors": [{ "code": "…", "message": "…" }]
}
```

- `localRevision` is the player's own counter and is never authoritative; the
  host's revisions stay the host's.
- `save.conflict` is true whenever a conflict was detected, so the outcome
  says it directly and not only through an error string.
- `errors` are structured pairs; a host branches on `code`, never on prose.
- `schemaVersion` is an integer the host can gate on; fields may be added
  within a major, and a removal or a new requirement is a new major.
- Preflight reports save presence as an advisory `save.presenceHint` only. The
  host derives Continue versus New from its own custody, ignores the hint for
  any decision, and the player never reads the host's save store.

## Two modes

- **Full app** (today): launcher, folders, recents, file picker, in-game menu.
- **Hosted mode** (NES only so far): no launcher, recents, folders, picker or
  favourites. The host supplies the game, owns identity, custody and
  navigation. See [what ships today](#hosted-mode-today-contract-version-2).

The mode is a boot choice, not a build: one payload serves both.

## Hosted mode today (contract version 2)

This section is **today**, from browser player 0.9.0. It is NES only: every
other system is refused at preflight. It has no save states and draws no menu
of its own.

The release folder carries `hosted.html`, `hosted.css` and `hosted.mjs`, all
listed in `manifest.json` with their SHA-256. Serve the folder from a secure
context (HTTPS, loopback or a secure custom scheme) and open
`hosted.html?hosted=1`. Listen for `lf:event` before navigating. The page
announces `ready` with `contractVersion`, `moduleVersion` and `capabilities`
(`systems`, `menuModes`, `persistentSaveTransfer`, `maxBytes` of 16 MiB and the
command list). Treat a missing `ready` or another version as a failure.

A command is an `lf:command` event whose `detail` is
`{ contractVersion: 2, id, command, args: { sessionId, … }, idempotencyKey? }`.
Each gets one `lf:event` of type `reply` with the same `id`, the `sessionId`, a
`sequence` that rises by one per session, `ok`, and on failure a `code`. A
session starts with `preflight` under a new `sessionId`; an ID is never reused
in the same document.

| Command | Arguments, and what a success returns |
| --- | --- |
| `preflight` | `bytes` (`Uint8Array`) → `identity` (`contentSha256`, `size`, `system`) and `persistentMedia`. Nothing runs. |
| `load` | `identity` → `state: "paused"` |
| `set-menu-mode` | `mode: "host"`, while paused and before the first `resume` |
| `resume`, `pause` | `state` |
| `status`, `identity` | `state`, or `identity` |
| `export-save` | while paused → `identity`, `bytes`, `saveSha256` |
| `import-save` | `identity`, `bytes`, `saveSha256`, before the first `resume` |
| `flush-save` | while paused, with `idempotencyKey` → `result`: `confirmed` or `unchanged` |
| `end` | → `state: "ended"`; refused with `unflushed-save` while the game save is not acknowledged |

Only an 8 KiB battery save is accepted; other layouts are refused with
`unsupported-media`. For a changed save, `flush-save` first emits
`save-proposal` (`id`, `idempotencyKey`, `identity`, `bytes`, `saveSha256`).
The host stores it and answers with an `lf:save-ack` event whose `detail` is
`{ contractVersion: 2, id, sessionId, idempotencyKey, saveSha256, ok }`. With no
answer in 30 seconds the reply is `ok: false`, `code: "ack-timeout"`.

`Escape` and the controller's Home button pause the game and emit
`menu-intent` (`source: "keyboard"` or `"controller"`); the host draws the menu
and sends `resume` or `end`.

[`scripts/check-hosted-page.mjs`](../scripts/check-hosted-page.mjs) plays the
host against a built release folder in headless Chrome.

## Custody

The host is the source of truth for persistent saves; the player's local store
is a reconcilable cache. The contract therefore always offers `exportSave`,
`importSave`, `flushSave` and a `save-flushed` event, and a session end says
whether the flush succeeded. A save is never silently discarded: a conflict is
reported with both identities, and the host decides.

Save **states** are a different class: they are core, build, profile,
configuration and platform specific, and are never presented as durable
progress. Every state carries its full compatibility fingerprint, and the
in-game menu shows it before a restore.

## The in-game menu

Reuse is the default, because Playstead's glossary already defines the in-game
menu as "the Player controls available during gameplay", and the page owns the
one that works today. A host must be able to shape it:

1. **Add items** — `addMenuItem({ id, label, icon, onSelect })`.
2. **Replace a built-in** — `setMenuItem("return-to-launcher", { label, onSelect })`,
   so the row means the host's library instead of the launcher.
3. **Own it entirely** — `setMenuMode("host")` hides the page's sheet. The page
   keeps the pause, the focus trap, input suppression on the game surface and
   the state handling; the host owns the sheet's DOM and styling. In host mode
   the page's default item set is a standalone-only fallback.

The item ids are fixed so a host can compose and a shared vocabulary can grow:
`resume`, `save-state`, `load-state`, `game-settings`, `controls`,
`return-to-library`, plus host-added ids. An unknown id fails closed rather
than silently disappearing.

Two rules from Playstead's side: any item that mutates host state goes through
the host command channel with an idempotency key and a durable outcome, and
"Return to library" is the host's navigation event — the player never decides
where the host goes. Items are data (id, label, icon from the existing set,
enabled predicate), so the menu stays one visual system.

## Development handshake

The host decides whether the player runs from its own dev server or from a
packaged payload; the page only reports what it booted from. `ready` carries
`playerVersion`, `contractVersion` and `source: dev | release` on every
document load, and `status` repeats them with `lastError`. A renderer reload
tears the preload bridge down with the document and re-handshakes on load, so
no channel outlives its document. A contract mismatch is refused loudly.

## Routes, in cost order

1. **Embedded in Playstead's Electron app** (the near-term route): the app
   serves the same release payload over its own `app://` origin, installs the
   preload contract, and drives the page in hosted mode. Playstead brings its
   chrome, navigation and custody; the player brings the picture, the in-game
   menu, saves, states and input.
2. **Process adapter** (for a native client later): the host launches the
   player as a child process with an opaque id and the verified bytes, and
   reads the stdout event stream and the atomic outcome file.
3. **Browser module behind a host adapter**: only if Playstead's web
   experience needs playback, and never as the protocol.

## What must not change

- A path never reaches the page. The host resolves a game and hands over bytes
  or an opaque id; identity is the host's id plus SHA-256 and byte size.
- Saves and states stay keyed by content hash, build, profile and
  configuration; a host cannot make a foreign state load.
- No network at play time; the CSP and the static release folder stay.
- The page owns its wording; a host may add items but not rewrite the page's
  sentences silently.
- No favourites, recents, collections or picker in hosted mode.

## Security boundary when embedded

Because the player runs inside Playstead's Electron app, the boundary moves
with it:

- The renderer that touches game bytes and emulator output runs sandboxed,
  with no Node integration; it reaches the host only through the enumerable,
  versioned preload surface.
- No arbitrary IPC passthrough, no `eval`, no dynamic `require`. The command
  and query names are a fixed list, so a host can assert exactly what it
  exposes.
- Emulator output, archives and metadata are untrusted: bounded work, no
  filesystem access outside the paths the host granted.
- The player never reads the host's save store, and the host never reaches
  into the page's internals.

## Build order

1. **Command channel + native Game menu.** Install the in-process command and
   query surface, and add Save State, Restore State and Reset to the app's
   Game menu, enabled from `capabilities()`. This closes "the menu bar has no
   save state" and proves the contract with its first consumer.
2. **Hosted mode.** A boot option that skips the launcher, recents and picker,
   takes `load()` from the host, and reports session events with identity.
3. **Process host.** The headless preflight mode, the session's stdout event
   stream and the atomic outcome file, with idempotent durable writes by
   session id. This is the adapter's player side; whether the adapter launches
   an installed app or a bundled binary stays Playstead's decision.
4. **Menu composition.** Host-added and host-replaced items, then host-owned
   mode, with idempotent host commands for anything that mutates host state.
5. **Standalone QoL.** Play again, then local pins, then the honesty lines —
   none of them rendered in hosted mode.

## Open questions

- **Installed app or bundled binary.** Playstead has not decided, and the
  player should not be designed around either: both need version, signature
  and compatibility recorded in the session; bundling makes licence and
  notarization ours, launching the installed app makes version drift the
  adapter's problem.
- **Preflight depth.** How much the adapter needs before the window (system,
  region, save presence) and how much can wait for load.
- **Menu icon vocabulary.** Host-added items need an icon name from the
  existing set, or a host-supplied glyph. Extending the set is cheap; letting
  a host inject arbitrary SVG is not.
