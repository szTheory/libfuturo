---
phase: "11"
slug: "mac-browser-player-and-qualification"
status: approved
shadcn_initialized: false
preset: none
created: "2026-11-21"
---

# Phase 11 — UI Design Contract

> Visual and interaction contract for the local API 7 browser player. This spec uses native web controls and the accepted Phase 11 product and accessibility boundary.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none |
| Preset | not applicable |
| Component library | none; semantic HTML and browser-native controls |
| Icon library | none; use visible text labels |
| Font | `system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif` |

There is no product browser UI or design-token system to extend. The test-only page in `tests/web-consumer/consumer.html` supplies useful native-control, live-status, focus, and pixelated-canvas examples, but its profile selector, result flags, save UI, and test globals must not appear in the product page.

---

## Spacing Scale

Declared values (all multiples of 4):

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4px | Icon-free inline gaps and label/detail spacing |
| sm | 8px | Compact button and control-group gaps |
| md | 16px | Standard panel padding and control spacing |
| lg | 24px | Separation between major player sections |
| xl | 32px | Desktop page gutters and layout gaps |
| 2xl | 48px | Large section breaks |
| 3xl | 64px | Page-level breathing room on wide displays |

Exceptions: At 320 CSS px use 8px page gutters and 8px control gaps; controls remain at least 44px high.

---

## Typography

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Label | 14px | 600 | 1.4 |
| Body | 16px | 400 | 1.5 |
| Heading | 20px | 600 | 1.2 |
| Display | 28px | 600 | 1.15 |

Use only weights 400 and 600. The display size is reserved for the page title; do not use oversized promotional typography or all-caps blocks for instructions.

---

## Color

| Role | Value | Usage |
|------|-------|-------|
| Dominant (60%) | `#101820` | Page background and the large, quiet surface around the playfield |
| Secondary (30%) | `#1D2B35` | Content panels, control groups, and the canvas frame |
| Accent (10%) | `#FFD166` | Primary `Choose local .a78 file` / `Start session` action, visible keyboard-focus outline, and the single active session indicator |
| Destructive | `#FF8A80` | Invalid-file and session error text or border only |

Accent reserved for: the primary progression action, `:focus-visible` outline, and one active-session indicator. Do not color every button, link, or key legend with the accent. Use `#F5F7FA` for primary text and `#B7C3CC` for secondary text; keep both readable on the dominant and secondary surfaces. Error text must also have a text label/icon-free wording so meaning is not conveyed by color alone. Honor forced-colors and system contrast modes, preserving native focus indicators when custom colors are unavailable.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | Choose local .a78 file |
| Empty state heading | No cartridge selected |
| Empty state body | Choose a local .a78 file to begin. Its bytes stay in memory for this tab and are not uploaded or saved. |
| Error state | This file cannot be loaded as the API 7 NTSC profile. Choose another .a78 file and try again. |
| Destructive confirmation | None. `Stop session` ends the in-memory game and discards gameplay progress; state that beside the action. There are no saved files or other persistent data to confirm deletion of. |

Additional state copy:

- The controls-panel heading follows player state: “No cartridge selected,” “Loading cartridge…,” “Cartridge ready,” “Session running,” “Session paused,” or “Player unavailable.”
- While a game is running or paused, show beside the file picker: “Choosing another file ends this session and discards gameplay progress.”
- After Stop returns to the empty state, the status region says “Emulator ready.” The controls-panel heading carries the empty-state label.
- Runtime loading: “Preparing emulator…”
- Valid file awaiting Start: “A78 selected. Start a session when the emulator is ready.” Do not echo or log the full path. The native file input may show its usual local basename while the page is open; never write it to storage, evidence, or logs.
- Audio before Start: “Audio starts when you start a session.”
- Audio suspended: “Audio is suspended by the browser. Select Resume audio to try again.” For any other non-running state, report that exact state in plain language and offer only a valid recovery action. Use the actual `AudioContext.state`; do not say sound is active based only on a resume request.
- Hidden-page recovery: “Session paused while this tab was hidden. Resume to continue.”
- No audio device/output claim: “Audio is active in the browser.” Do not claim physical speaker audibility.

---

## Layout and Interaction Contract

- Use one semantic `main` landmark with a single page heading, a concise profile label (`Atari 7800 · NTSC`), one status region, one local-file section, one playfield, and one labeled session/control group. Do not add navigation, library lists, profiles, saves, snapshots, or advertising content.
- Keep the player centered at a maximum width of 1120px. At wide widths, place the 320:242 playfield and its frame as the visual anchor beside a compact file/session/control panel. Below 760px, stack the panel and playfield in one column. At 320 CSS px, use 8px outer gutters, wrap controls, and avoid horizontal scrolling.
- Render the 320 × 242 API 7 raster at its intrinsic ratio with nearest-neighbor scaling (`image-rendering: pixelated`). The canvas can grow to the available width but must not stretch non-uniformly. Keep a visible frame and a dark empty canvas before a valid image arrives.
- Use one visible, explicitly labeled native `<input type="file" accept=".a78">`. Its label is `Choose local .a78 file`. Never add drag-and-drop, upload, directory access, file-path display, saved recent files, or persistent content state.
- Keep playback actions disabled until both the Wasm runtime is ready and a valid file has loaded. Present `Start session` as the next action. Start/resume Web Audio only from that explicit click. If audio remains suspended, keep truthful audio status and allow video/input to continue when the API permits.
- While running, expose `Pause session`, `Stop session`, `Reset`, and `Select`. While paused, expose `Resume session` and `Stop session`; do not imply that Reset or Select takes effect while guest advancement is paused. On stop, return to the no-cartridge state, clear all guest/input/audio work, and require the user to choose the file again.
- Give the canvas `tabindex="0"`, an accessible name, and a visible focus outline. Game keyboard input is active only while the running playfield owns focus: Arrow keys move, Z or Space presses Button 1, and X presses Button 2. Expose Reset and Select as named native buttons; this avoids inventing an undocumented keyboard shortcut for Select.
- Do not capture Tab, Shift+Tab, Escape, modified browser shortcuts, or keys while focus is in a control. Provide the visible instruction: “Focus the playfield to play: Arrow keys move, Z or Space is Button 1, and X is Button 2. Tab to leave.” Native buttons remain reachable before and after the canvas in normal tab order.
- Clear every held key and pending guest input on playfield blur, window blur, hidden page, pause, stop, content replacement, and teardown. Mark hidden-page recovery as paused; require an explicit Resume action.
- Use one `role="status" aria-live="polite" aria-atomic="true"` region for meaningful state changes. Do not announce frame updates or repeated audio samples. Keep validation feedback adjacent to the file picker and reference it through `aria-describedby`.
- Do not automatically move focus into the canvas when a file loads. Keep focus with the control the user activated and show the playfield instruction. A click or normal Tab navigation can focus the playfield; Tab must always leave it.
- Prefer static transitions. If a brief spinner is used for Wasm readiness, pair it with visible text and honor `prefers-reduced-motion`. Never rely on animation or sound alone for status.
- This scoped contract covers labeled controls, polite status, keyboard operation, focus visibility, cleanup, 320px reflow, and 200% zoom. It does not claim complete WCAG conformance, screen-reader interpretation of arbitrary game imagery, or physical audio output.

---

## UI Considerations

Applicable state considerations resolved: 6 covered, 0 backstop, 0 unresolved; 2 dismissed as not applicable.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| empty | File form, media canvas | ✅ covered | Before a valid selection, show “No cartridge selected,” the local-only explanation, a labeled picker, and a dark empty canvas. |
| loading | File form, media canvas, session controls | ✅ covered | Show “Preparing emulator…” or an in-progress file status; keep Start disabled until runtime readiness and valid load both succeed. |
| error | File form, media canvas, session controls | ✅ covered | Show the invalid/unsupported input message beside the picker with an immediate choose-again path; do not expose raw exceptions or paths. |
| populated | Media canvas | ✅ covered | Once running, show the selected API 7 raster at 320:242 with nearest-neighbor scaling and the named controls. |
| partial | File form | — dismissed | There are no multi-field or incremental forms; the one-file load either succeeds fully or is refused. |
| overflow | Static status, control panel, playfield | ✅ covered | Fixed copy wraps; controls wrap at narrow widths; canvas scales within its frame; no horizontal page overflow at 320px or 200% zoom. |
| zero-one-many | List/collection | — dismissed | The player has no content list or library collection. |
| long-text | Native file input, status text | ✅ covered | Do not echo user-controlled paths or basenames in custom copy; constrain the native input to its container and allow status copy to wrap without pushing controls off-screen. |

---

## Registry Safety

No component registry or third-party UI block is used. The page is built from semantic HTML, CSS, Canvas 2D, and native browser APIs.

---

## Checker Sign-Off

- [x] Dimension 1 Copywriting: PASS
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: PASS — no component inventory exists because no design system or registry is used.

**Approval:** approved — the GSD UI checker passed all seven dimensions with no recommendations.
