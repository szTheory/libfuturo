# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

The shipped surface is a web page rendered inside an Electron shell on macOS,
Windows and Linux. The design language is web; the shell adds native menus,
dialogs and update prompts.

## Users

The player: someone with a small collection of console game files on their own
machine, a controller within reach, and ten minutes to play. They are not
building a library, curating metadata, or configuring an emulator. They want to
open the app, pick a game, and be playing.

A second audience is the maintainer and contributors, who use the Storybook
catalog to design, review and test the interface.

## Product Purpose

FuturoPlayer plays console games on the desktop with no setup. It exists so a
game from the player's own collection can go from file to running picture in
seconds, and so the few things that matter around play — the controller, full
screen, a game save, a save state, the game just played — work without a library
or a configuration surface.

Success means the player keeps FuturoPlayer installed as the lightweight way to
play a game, even when a larger library product is also available.

## Positioning

A player, not a platform. FuturoPlayer is deliberately smaller than a library
manager: it opens one game file at a time, keeps no catalogue and asks for no
account. Its honesty is part of the position — it states what a build supports
and what it does not, per platform, rather than claiming universal
compatibility.

The mechanism a neighbouring product could not copy without giving up its own
scope: no library, no metadata, no setup. Everything the interface offers is in
service of starting or continuing a game.

## Operating Context

- Desktop app on macOS, Windows and Linux; macOS is signed, notarized and
  self-updating, Windows is an unsigned per-user build, Linux is a `.deb` that
  checks for updates and points at the release page.
- A controller, a keyboard, or both. The first standard controller works
  alongside the keyboard with no setup.
- Local game files chosen through the system file picker or a remembered folder;
  the home lists a game's display name, and a file's path never reaches the page.
- Short sessions, often paused and resumed; full screen is the normal way to
  play.
- Game saves are best effort in the browser's storage; the shell flushes them
  before it quits.
- Offline play. No account, no sync, no network requirement at play time.

## Capabilities and Constraints

**Ships today (browser module 0.7.0, bundled in the desktop app):** NES `.nes`
and Atari 7800 `.a78` or headerless `.bin`; NTSC and PAL on the 7800; game saves
for battery-backed cartridges and SaveKey; export, import and restore of earlier
game saves; full screen; Sharp pixels; mute; keyboard and standard controller;
region and SaveKey choice for the 7800.

**Planned in this milestone, not yet shipped:** a quiet recently played list, a
controller indicator, a page-owned in-game menu, and save states if the
snapshot spike proves them across the worker boundary.

**Constraints:**

- The browser module owns playback; the page owns all wording. The shell owns
  menus, dialogs, About and release notes, and never adds the app name to the
  window title.
- No library management. No accounts. No remote catalogue. No telemetry in the
  catalog build.
- The page keeps amber as its accent; FuturoPlayer's own surfaces use mint.
- Fonts ship from the private brand book, not this public checkout; the catalog
  falls back to the system face.
- Windows and Linux play are not qualified. Do not claim them.
- Do not call FuturoPlayer an emulator in product copy; the emulator is the core
  inside it.

**Open:** whether save states ship (Phase 43 spike); how many recently played
games to show; whether the shell's View menu carries the page's toggles.

## Brand Commitments

- The name is **FuturoPlayer**, one word, capital F and capital P. `libfuturo`
  stays lowercase and names the project and SDK, not the player.
- Voice: an engineering colleague who tells you what is true. Short, plain
  sentences; no hype, no nostalgia, no exclamation marks. Promise: it plays, it
  stays current, it tells the truth.
- Visual identity: the forward-leaning two-bar symbol; Night `#0B0F13`, Panel
  `#121A21`, Ink `#E9EEF3`, Mint `#52F0B0`, Mist `#EDF2EE`, Deep mint `#0A9A6C`,
  Amber `#FFCF5C`. Saira for FuturoPlayer's own surfaces.
- One highlight per screen on night or panel. No trademark symbols, no
  "official", no "powered by" badges.

## Evidence on Hand

- `.planning/brandbook/` — the brand rules, tokens, logo and app icon artwork,
  and the type specimens.
- `docs/ux/` — the jobs, glossary, voice and layout source of truth.
- `examples/browser-player/` — the shipped page, its CSS variables and its
  wording.
- `ui/` — the Storybook catalog and the language ratchet.
- The browser player README records the real capabilities and limits of module
  0.6.1.

There are no customer testimonials, usage figures or performance benchmarks on
hand. Do not invent them.

## Product Principles

1. **The game is the interface.** Chrome exists to start, pause and continue a
   game; when it competes with the picture, the chrome loses.
2. **No library.** The file is the unit of choice. Recents are a shortcut, not a
   catalogue.
3. **Say what is true.** Every limit, failure and platform difference is stated
   in plain words, with the next action.
4. **One action from intent to play.** Opening, resuming and returning are one
   action each wherever the platform allows it.
5. **Quiet by default.** One highlight, no motion for its own sake, no
   notification the player did not ask for.

## Accessibility & Inclusion

- WCAG 2.2 AA for text contrast; the brand pairs measure 13.1:1 or better, and
  deep mint is never used for text.
- 44 px minimum touch targets; visible keyboard focus on every control,
  including the game frame.
- Status changes are announced politely; failures use the alert role and return
  focus to the control that opened them.
- Reduced motion is respected; tests disable animation entirely.
- Nothing is conveyed by colour alone; every state has words.
