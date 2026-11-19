---
phase: "1"
slug: "product-a78-playback-app"
status: approved
reviewed_at: "2026-11-12T20:27:03Z"
shadcn_initialized: false
preset: none
created: "2026-11-12"
---

# Phase 1 — UI Design Contract

> Visual and interaction contract for the native macOS A78 playback app.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none — native AppKit system controls |
| Preset | not applicable |
| Component library | AppKit; no third-party UI library |
| Icon library | none required |
| Font | macOS system semantic fonts; no bundled typeface |

This phase productizes the existing native host UI. Preserve its hierarchy, system controls, keyboard behavior, video, audio, and recovery flow. Do not introduce web styling tokens, a custom visual theme, a new framework, or new decorative UI.

## Native View and Interaction

- Present one resizable macOS app window. Preserve the existing composition: the 320 × 242 game display takes the main area; the bottom row carries the port legend and `Audio: On` / `Audio: Muted` status on the left, with native `Mute` / `Unmute` and `Open…` buttons on the right. Keep the existing 320 × 242 display ratio and minimum window geometry that keeps the legend and controls visible.
- On launch, open the native single-file picker. Filter for `.a78` as a convenience, but always validate the selected file through the shared bounded reader. The picker is the only product content-entry flow; the product app has no content-path command-line option.
- `Open…`, File > `Open…`, and Command-O invoke the same picker. The open actions are unavailable while a load, picker, error sheet, or shutdown is active. Canceling the first picker leaves the black, idle display and restores the open actions. Canceling a replacement picker leaves the current session and displayed frame running.
- On selection, clear the prior displayed frame, announce `Opening content.`, and disable Open actions until success or failure resolves. Once the first frame is presented, show the selected basename in the window title as `libfuturo — Ready: <basename>` and announce `Ready: <basename>`.
- Display the current keyboard controls: port 0 uses Arrow keys, Z for right fire (Space alias), and X for left fire; port 1 uses W/A/S/D, F for right fire, and G for left fire. R holds console Reset, and Game > Reset (⌘R) pulses it for one frame. Letter controls work by typed letter and matching US physical key position; typed-letter interpretation wins when one event conflicts. Consume other keys in the game view so they do not enter text handling. Clear held input whenever the view, window, or app loses focus; restore game-view focus after the picker or error sheet closes.
- Keep the accessible `Mute` / `Unmute` button available before and during playback. Its accessible action name, current value, help, and the footer status must agree. Muting changes output gain only; playback and audio generation continue.
- Display the 320 × 242 raster with aspect-preserving nearest-neighbor scaling and letterboxing. Identify the warm NTSC palette as an emulator approximation, not calibrated hardware output.
- A selected replacement ends the previous in-memory session after ordered stop, drain, and resource release. Closing or quitting uses the same orderly lifecycle. The app has no save-media or snapshot support and makes no bounded-shutdown or containment promise for a hung trusted in-process core.

**Sources:** CONTEXT D-02 through D-08; REQUIREMENTS HOST-01 through LIFECYCLE-01; RESEARCH architecture and validation; existing layout and accessibility behavior in `docs/native-macos-host.md` and `tests/installed-macos-host/main.m`.

---

## Spacing Scale

Use native AppKit point-based spacing and the existing host geometry. These are implementation measurements, not CSS tokens; do not force a web page grid onto the window.

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4 pt | Base alignment increment |
| sm | 8 pt | Gap between Mute and Open controls |
| md | 16 pt | Existing footer text inset |
| lg | 24 pt | Existing horizontal margin around the display |
| xl | 32 pt | Reserved scale step; no new spacing is introduced by this phase |
| 2xl | 48 pt | Reserved scale step; no new spacing is introduced by this phase |
| 3xl | 64 pt | Reserved scale step; no new spacing is introduced by this phase |

Exceptions: retain the existing 12 pt AppKit geometry outside the declared scale: the display has a measured 12 pt horizontal container inset, and the footer status has a measured 12 pt bottom inset. Preserve both to keep the established layout. Also retain the 28 pt native button height, 320 × 242 pt logical display viewport, and 302 pt minimum content height. AppKit owns control metrics and system spacing behavior.

---

## Typography

Use the system semantic font and let macOS resolve sizing and accessibility scaling. Do not set a custom bundled font or fixed web-pixel sizes.

| Role | Size | Weight | Line Height |
|------|------|--------|------------|
| Footer/status | AppKit body/control text | Regular (system default) | AppKit default |
| Button/menu labels | AppKit standard control text | Regular (system default) | AppKit default |
| Window title | Native title-bar text | System title-bar weight | AppKit default |
| Error heading | Native `NSAlert` heading | System alert emphasis (semibold at most) | AppKit default |

These roles preserve system hierarchy; no custom typography scale is introduced. Use only the system regular and semibold emphasis levels.

---

## Color

AppKit appearance and semantic colors own the interface palette. Do not assign a 60/30/10 ratio or custom hex values to a system-appearance app.

| Role | Value | Usage |
|------|-------|-------|
| Window surface | `NSColor.windowBackgroundColor` and native window appearance | Window and standard system surfaces; adapts to macOS appearance |
| Secondary controls/text | AppKit semantic label and control colors | Legend, footer, buttons, picker and alert |
| Accent | System accent color | Native focused, selected, or active control states only |
| Destructive | None | The phase adds no destructive UI action |

Accent reserved for: OS-provided focus, selection, and active-control indication only. The empty game viewport stays black; guest raster pixels use the selected approximate NTSC palette and are content output, not application branding.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | Visible label `Open…`; accessible name `Open content`. Keep File > `Open…` and Command-O aligned with the same action. |
| Empty state heading | Window title `libfuturo — No content` |
| Empty state body | No extra visible body copy. Announce `No content is open.` and leave `Open…` visible as the next action. |
| Error state | Content failure: `Could not open content` — `The selected content could not be opened. Check that it is supported and try again.` Playback failure: `Playback could not start` — `The content opened, but playback could not start. Dismiss this message and choose Open… to try again.` Other session-start failure: `Could not start the session` — `The selected content could not be started. Dismiss this message and choose Open… to try again.` Each native AppKit sheet has one `Dismiss Error` button. Keep errors generic; never echo private paths or content. |
| Destructive confirmation | None. There is no persistent game data to delete or overwrite; closing or replacing content ends only volatile in-memory play state. |

Keep state announcements in AppKit accessibility notifications: `No content is open.`, `Opening content.`, and `Ready: <basename>`. After an open or playback error is dismissed, restore a retryable state with Open available. Reader/load errors return to the no-content state; a canceled replacement picker retains the active session.

---

## Accessibility Contract

- Preserve the accessible display label `Atari 7800 display` and identify the approximate palette in its help text.
- Keep the port mapping and keyboard-layout help available to assistive technology. Do not make the canvas the only source of control instructions.
- Keep the window accessibility title synchronized with its visible `No content`, `Opening`, or `Ready: <basename>` title. Announce state transitions and announce error headings at high priority.
- Give the Open control the accessible action name `Open content`. Give the mute control the current action (`Mute audio` / `Unmute audio`), value (`On` / `Muted`), and help explaining that gameplay and audio generation continue while output is muted.
- Use a native AppKit error sheet with a `Dismiss Error` action. Do not expose paths, file bytes, or low-level details in the announcement or visible error copy.
- Preserve keyboard focus on the game view after picker/sheet dismissal and release held controls on view, window, and application focus loss.

---

## UI Considerations

Applicable state considerations resolved: 6 covered, 0 backstop, 0 unresolved. No form or collection is present, so partial and zero/one/many states do not apply.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| empty | Game display, app window | ✅ covered | Initial launch and picker cancellation show a black idle display, `libfuturo — No content`, the `No content is open.` announcement, and an available Open action. |
| loading | Game display, Open controls | ✅ covered | After selection, clear the stale frame, show and announce `Opening`, and disable Open button/menu/Command-O until completion; keep mute available. |
| error | Game display, AppKit alert | ✅ covered | Show the bounded generic error copy above without path/content details; after dismissal, permit retry through Open. Candidate/session cleanup completes once at the host boundary. |
| populated | Game display, status | ✅ covered | Present the 320 × 242 raster with aspect-preserving nearest-neighbor scaling and letterboxing; report Ready only after the first frame is presented and describe the palette as approximate. |
| overflow | Footer controls and display | ✅ covered | Preserve the existing minimum content size so the full legend and controls remain visible; resize the viewport without clipping controls and letterbox the raster. |
| long-text | Window title, status/help | ✅ covered | Ready feedback uses only the selected basename, not its full path. Let the native title bar handle long titles; keep error copy generic and the full keyboard/palette help accessible without widening controls. |

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|------------|-------------|
| shadcn official | none | Not applicable — no shadcn initialization; native AppKit only |
| Third-party registries | none | None declared or used |

---

## Checker Sign-Off

- [x] Dimension 1 Copywriting: `Dismiss Error` and `Open…` actions are specific
- [x] Dimension 2 Visuals: existing AppKit hierarchy and game-display priority are explicit
- [x] Dimension 3 Color: semantic system appearance and accent limits are explicit
- [x] Dimension 4 Typography: system semantic fonts and limited weights are explicit
- [x] Dimension 5 Spacing: standard scale and measured AppKit exceptions are explicit
- [x] Dimension 6 Registry Safety: no third-party registries or blocks
- [x] Dimension 7 Inventory Provenance: no installed design system/component inventory

**Status:** approved
