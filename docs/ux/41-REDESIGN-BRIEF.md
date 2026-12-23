# FuturoPlayer player chrome — redesign brief

Status: design direction for Phase 41. Written 2026-12-23.
Target: `examples/browser-player/index.html`, `page.mjs`, `player.css`.
Method: Impeccable `critique`, delegated read-only run (Assessment A inline, Assessment B via the
detector and rendered captures at 1280x900 and 390x844). No source files were edited.
Evidence: `/tmp/41-critique/*.png`, plus measured element boxes in the appendix.

---

## Verdict

The page is honest and works, but it does not look like FuturoPlayer and it does not get out of the
way. Every control carries the same weight, the launcher never recedes after a game loads, and the
picture sits in a full-width black band with dead space on both sides: at 1280x900 the picture is
447 px tall in a 900 px window (50%), and at 390 a PAL 7800 game puts 416 px of chrome above a
292 px picture and pushes the page to 1057 px tall, so the player scrolls to reach the save panel.
The empty state is a 1248x597 black void with the one action 600 px away in the top-right corner.
The title still reads "LibFuturo Player", the type is system-ui, and no mint or wordmark appears.
This is the AI-slop failure mode precisely: a stack of equal-weight default buttons and paragraphs
with no hierarchy and no quiet. The copy is the best thing on the page and should be protected.

## Direction

**Make it a dark instrument that gets out of the way: one amber action before a game, then a
44 px rail that shrinks to a whisper so the picture owns the window.**

---

## How it scored

| # | Heuristic | Score | Key issue |
|---|-----------|-------|-----------|
| 1 | Visibility of system status | 3 | Status line is excellent; "No earlier saves yet." and the always-on footer are noise |
| 2 | Match system / real world | 3 | Plain copy throughout; the page still says "LibFuturo" |
| 3 | User control and freedom | 3 | Pause, reset, fullscreen, Escape; no in-game menu yet |
| 4 | Consistency and standards | 3 | Controls are consistent, but the primary action keeps primary weight after load |
| 5 | Error prevention | 3 | File-type filter, delete confirm, region prompt |
| 6 | Recognition rather than recall | 2 | Everything visible, but no recents and no contextual help |
| 7 | Flexibility and efficiency | 3 | Real keyboard map and controller support |
| 8 | Aesthetic and minimalist design | 1 | Equal weight everywhere; chrome outweighs the picture |
| 9 | Error recovery | 3 | Clear and plain, but the recovery action is far from the message |
| 10 | Help and documentation | 2 | Inline help is a 107-character wall |

**Total 26/40 — Acceptable.** Cognitive load: high (4+ failures: single focus, visual hierarchy,
minimal choices, progressive disclosure). At 1280 with a SaveKey 7800 game there are ten visible
controls in one band before the picture.

**Design specificity:** category-interchangeable. Remove the copy and this could be any emulator
frontend. The brand's "quiet instrument" is not visible in composition, type or restraint.
Deterministic scan: `p.help` renders ~107 characters per line (warning, line-length) and leaves
"works." alone on its last line at 390 (advisory). No other findings.

---

## Priority changes

Twelve changes, ordered. Each names the surface, the evidence, the change, and the catalog story
that proves it. Stories exist today under `ui/stories`; new ones are marked **new**.

### 1. Rebrand the page to FuturoPlayer — P0
**Surface:** Topbar, document title, empty state.
**Problem:** The `h1` reads "LibFuturo Player" and the title "LibFuturo NES Player"
(`01-empty-1280.png`, `02-loaded-1280.png`). "LibFuturo" is the project, not the player; the brand
book requires FuturoPlayer. There is no wordmark, no mint, and the type is system-ui.
**Change:** Ship the wordmark (symbol + name artwork) at 20 px in the rail and 32 px in the empty
state. Set `document.title` and the `h1` to "FuturoPlayer". Use the ink-only symbol on the page so
amber stays the single highlight (see Question 5). Adopt Saira from the self-hosted files when they
land; until then keep the system stack and do not fake the width axis.
**Story:** `Foundations/Brand tokens › Palette, Type`; `Pages/Player › NoGameLoaded, GameLoaded`.

### 2. Collapse the launcher chrome after a game loads — P0
**Surface:** Topbar, console strip, readout, help, panel, footer.
**Problem:** At 390 with a PAL 7800 game, chrome above the picture is 416 px and the document is
1057 px in an 844 px viewport (`06-pal-390.png`); the picture is 35% of the screen and the save
panel is below the fold. At 1280 the picture is 50% of the window (`02-loaded-1280.png`).
**Change:** Add a loaded mode. The topbar becomes a 44 px rail: wordmark, game label ("NES" /
"Atari 7800" with region), then icon controls. The console strip, help paragraph and footer leave
the loaded layout; their controls move to the in-game menu (#9, #10). The frame then takes
`100dvh - 44px - 16px` ≈ 840 px at 1280, so a 4:3 picture is 1120x840 (93% of the window) instead
of 596x447.
**Story:** `Pages/Player › GameLoaded, Phone`; `Sections/Player › Topbar, GameFrame` at 390 and 1280.

### 3. Let the frame hug the picture — P0
**Surface:** Game frame.
**Problem:** The frame is full-bleed (1248 px) while the picture is 432 px, leaving 408 px of dead
black on each side (`02-loaded-1280.png`; `frameBlackBars` in the appendix). At a real 4:3 picture
the bars would still be ~326 px each.
**Change:** Size the frame to the picture's fitted aspect plus the 6 px bezel, centred on night.
The black becomes a bezel around the picture, not a band across the page. Keep the 4 px radius and
the focus ring on the frame.
**Story:** `Sections/Player › GameFrame`; `Patterns/Player › FullscreenChrome`.

### 4. Make the empty state a launcher surface, not a void — P1
**Surface:** Empty state / game frame.
**Problem:** Before a game, a 1248x597 black rectangle holds one faint sentence while the amber
action sits 600 px away in the top-right (`01-empty-1280.png`, `01-empty-390.png`).
**Change:** Before a game, the frame becomes a centred column (max 420 px): wordmark, one 26/30
sentence, the amber action directly beneath it, and a quiet recently-played row when one exists.
No black void. The sentence and the action are one unit.
**Story:** `Patterns/Player › EmptyState`; `Pages/Player › NoGameLoaded` at both widths.

### 5. Hide chrome that cannot act — P1
**Surface:** Console strip, toolbar.
**Problem:** Pause, Reset, Mute, Sharp pixels and Full screen render disabled before any game and
eat 130 px of the first screen (`01-empty-1280.png`, `01-empty-390.png`).
**Change:** Render no console strip until a game loads. Disabled is for a control that is present
and temporarily unavailable; it is not a placeholder for a whole region.
**Story:** `Pages/Player › NoGameLoaded`; `Primitives/Controls › DisabledAction`.

### 6. Replace the help wall with one quiet line — P1
**Surface:** Help paragraph.
**Problem:** Five lines of keyboard mapping are always visible, including before a game; the
detector measures ~107 characters per line (`02-loaded-1280.png`, `02-loaded-390.png`).
**Change:** One line in loaded mode: "P pause · Esc menu" at 13/18 muted, capped at 65ch. The full
map moves to the in-game menu's "Controls" row. Before a game, no help text.
**Story:** `Patterns/Player › ToolbarCluster`; `Sections/Player › Readout`.

### 7. Make the save panel one line until asked — P1
**Surface:** Save panel.
**Problem:** Three equal-weight buttons plus "Restore earlier save / No earlier saves yet." are
always shown; "Restored your saved game." sits 700 px from its buttons (`02-loaded-1280.png`,
`07-savekey-1280.png`). The empty history is permanent noise.
**Change:** Loaded state shows one sentence ("Saved." / "Saving…" / "Couldn't save.") and one
"Save options" control. The export/import/delete row and the history appear only when opened;
history hides entirely when empty. Keep the sentences exactly as they are.
**Story:** `Sections/Player › SavePanel`; `Patterns/Player › SavePanel`; `Pages/Player › Saving`.

### 8. Put a refused load where the picture would be — P1
**Surface:** Status line, empty state.
**Problem:** A refusal shows a three-line red sentence in the readout, a second "Choose a game file
to start." in the void, and the action back in the top-right (`03-refused-390.png`). The player has
to connect three places.
**Change:** The failure sentence moves into the frame, danger text at 18/28, with the amber
"Choose another game file" directly beneath it and focus returned to the file input. Delete the
duplicate hint. Keep the sentence's cause-then-next-action structure.
**Story:** `Patterns/Player › ErrorRefusal`; `Pages/Player › RefusedLoad`.

### 9. Move console switches into the in-game menu — P1
**Surface:** Console strip.
**Problem:** Region, SaveKey, Select and two difficulty buttons occupy 227 px at 390 and 86 px at
1280, with hint paragraphs, before the picture (`06-pal-390.png`, `07-savekey-1280.png`). These are
settings, not play controls.
**Change:** The loaded rail shows only what is used mid-play: Pause, Full screen, Mute. Region,
SaveKey and difficulty move to the in-game menu under "Game settings", showing current values as a
quiet meta line in the rail ("PAL · SaveKey on"). Changing one still reloads and says so.
**Story:** `Sections/Player › ConsoleControlStrip` (rewritten); `Pages/Player › PalRegion, SaveKeyOn`.

### 10. Specify the in-game menu as a sheet over the picture — P1
**Surface:** In-game menu (planned).
**Problem:** There is no menu surface; every control is permanent chrome, which is why #2 and #9
are needed. `layout.json` and `DESIGN.md` call for a sheet but no dimensions exist.
**Change:** A bottom-anchored sheet, `min(100%, 560px)` wide, panel `#121A21`, 1 px `line-strong`
top border, 6 px top radius, 16 px padding, 12 px row gap, 44 px rows, flat night scrim (no blur).
Rows: Resume (primary), Save state, Restore state, Game settings, Controls, Return to launcher.
First row focused on open; Escape closes and returns focus to the canvas. Open 140 ms, close
100 ms, reduced motion 0.
**Story:** **new** `Patterns/Player › InGameMenu`; `Pages/Player › PauseAndOpenMenu` **new**.

### 11. Demote the file action once a game is running — P2
**Surface:** Topbar.
**Problem:** "Choose game file" is the largest, brightest element on the page even mid-game, where
it competes with the picture (`02-loaded-390.png`).
**Change:** Loaded state shows a compact "Open…" secondary in the rail. Amber moves to the current
primary (Pause when running; the Resume row in the menu). One amber element at a time.
**Story:** `Primitives/Controls › PrimaryAction, SecondaryAction`; `Sections/Player › Topbar`.

### 12. Move the footer's legal text to About — P2
**Surface:** Footer.
**Problem:** Two lines of storage caveat and a licence link are permanently visible at 12 px faint,
65 px tall (`01-empty-1280.png`, `02-loaded-1280.png`).
**Change:** The licence link and storage caveat move to About / the menu's "About" row. Show a
one-line storage note only when a save is actually at risk. Keep the wording.
**Story:** `Docs/Native chrome › NativeShell`; `Sections/Player › Readout`.

---

## Visual system decisions

Derived from `DESIGN.md` and the brand book; no new brand.

**Spacing.** Keep the 4/8/12/16/24/32 scale. Page gutter 16 (12 below 560, 8 below 360). Rail 44 px
tall with 0 16 px padding. Control gap 8, cluster gap 12, rail-to-frame 8, frame-to-panel 12. Empty
state: 24 px between wordmark, sentence and action; column max 420 px.

**Type.** Saira. Display 48/54 w125 600 is not used on the page; the page is a label screen. Use
Headline 26/30 w125 600 for the empty-state sentence, Body 18/28 w100 for reading and error text,
Label 14/20 w100 for controls and the rail (currently 16 px, which is off-contract and shouts), and
Meta 12/16 for the region/SaveKey line and the help line at 13/18. Two widths rule: never mix 125
and 100 inside one line.

**Control sizing.** 44 px minimum height; 44x44 for icon-only controls; 6 px radius; 1 px
`line-strong` border; primary amber fill with `accent-ink` 600; secondary transparent with ink
text; pressed `surface-hover` with amber border and text. Icon controls carry an accessible name.

**Radii.** 6 px controls, panels and the sheet; 4 px game frame. No new radii.

**Focus ring.** 2 px amber at 2 px offset, on every control and on the frame (drawn on the frame
because the canvas fills it). The 6 px bezel exists to hold it; keep it. The sheet's first row
takes focus on open; closing returns focus to the canvas.

**Motion.** 120 ms ease-out on background, border and colour. Sheet 140 ms open / 100 ms close,
opacity plus 4 px translate. Nothing animates the picture. Reduced motion is 0 ms.

**Empty state.** A centred launcher column on night: wordmark 32 px, one 26/30 sentence, amber
action, optional recently-played row. No black frame before a game. Fits without scrolling at
320 px.

**In-game menu framing.** As #10: bottom sheet, panel fill, hairline top, 44 px rows, flat scrim.
The picture stays visible above the sheet and is never resized when it opens.

**Colour ownership.** Amber is the page's only highlight: the pre-game action, then the current
primary (Pause / Resume), then the pressed toggle. Mint does not appear on the page except, if the
owner chooses, the symbol's short bar; the recommended answer is the ink-only symbol so there is
exactly one highlight (Question 5).

---

## What to keep exactly as is

- The status line's copy and mechanics: one plain sentence, `role="status"` polite, failure
  switches to `role="alert"` with danger text and returns focus.
- The refusal sentence structure: what could not happen, the reason, the next action.
- The file input plus label pattern and the `.nes,.a78,.bin` filter.
- 44 px targets, the visible focus ring, reduced-motion support, and the frame-drawn focus ring.
- The keyboard map and the canvas focus/blur handling.
- The rule that a file name or path never reaches the DOM: the extreme-name state is visually
  identical to a normal load, which is the proof it works (`09-extreme-name-390.png`).
- Offline being invisible: the picture keeps advancing with no banner (`05-offline-1280.png`).
- Save export, import, delete semantics and the "best effort storage" honesty.
- Amber as the page accent, night/panel/line tones, flat surfaces, no shadows or blur.
- Fullscreen: chrome disappears and the picture is the only thing on screen
  (`08-fullscreen-1280.png`).

---

## Questions for the owner

1. **Menu highlight.** In the in-game menu, is Resume amber (the page's accent) or mint (the shell
   highlight)? Both would put two highlights on one screen. Recommended: amber on Resume, mint
   nowhere in the menu, because the menu is inside the player page.
2. **Wordmark on the page.** Does the wordmark belong on the player page, or is the name enough in
   the title? Recommended: wordmark in the empty state and a 20 px mark in the loaded rail.
3. **Save panel default.** After a game loads, is the save line always visible with options behind
   a disclosure (recommended), or is the whole panel behind one "Save" control?
4. **Recently played.** Does the empty state get the recents row in this milestone, or wait for
   Phase 42? If now, how many entries: three or five?
5. **Logo colour on the page.** Ink-only symbol to preserve the single amber highlight
   (recommended), or the two-colour ink+mint symbol as on the shell?
6. **Phone scrolling.** Should the loaded page ever scroll? Recommended: no, the frame is locked to
   the viewport and the menu is the only surface that can extend past it.

---

## Appendix — captured states and measurements

All files in `/tmp/41-critique/`. Captured with Chromium, dark scheme, reduced motion, fake core.

| State | 1280 | 390 | Note |
|---|---|---|---|
| No game loaded | `01-empty-1280.png` | `01-empty-390.png` | 1248x597 void at 1280 |
| Game loaded (NES) | `02-loaded-1280.png` | `02-loaded-390.png` | picture 50% / 30% of height |
| Refused load | `03-refused-1280.png` | `03-refused-390.png` | error split across three places |
| Saving | `04-saving-1280.png` | `04-saving-390.png` | transient caught at "Saved" |
| Offline | `05-offline-1280.png` | `05-offline-390.png` | visually identical, correct |
| PAL region | `06-pal-1280.png` | `06-pal-390.png` | 416 px chrome above picture at 390 |
| SaveKey on | `07-savekey-1280.png` | `07-savekey-390.png` | 10 controls in one band |
| Fullscreen | `08-fullscreen-1280.png` | `08-fullscreen-390.png` | chrome gone, correct |
| Extreme name | `09-extreme-name-1280.png` | `09-extreme-name-390.png` | identical, name absent |

Measured at 390x844 with a PAL 7800 game: topbar 146, console strip 227, readout 31, frame 292,
help 58, panel 169, footer 83; document 1057. At 1280x900 with the same game: topbar 65, console 86,
readout 31, frame 447 (picture 432, bars 408 each side), help 39, panel 117, footer 65; document 900.
