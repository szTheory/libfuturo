---
phase: "5"
slug: "a78-and-dmg-in-one-macos-player"
status: approved
reviewed_at: "2026-11-20T02:20:06Z"
shadcn_initialized: false
preset: none
created: "2026-11-20"
---

# Phase 5 — UI Design Contract

> Native interaction contract for the shared macOS A78 and GabbaBoy DMG player.

## Design System

| Property | Value |
|----------|-------|
| Tool | none — native AppKit system controls |
| Preset | not applicable |
| Component library | AppKit; no third-party UI library |
| Icon library | none required |
| Font | macOS system semantic fonts; no bundled typeface |

Keep the existing native AppKit hierarchy, window, file picker, menus, error sheets, and game view. Do not introduce a custom theme, web styling tokens, a UI framework, decorative UI, or new dependencies. The shared player remains a small local reference app.

## Native View and Interaction

- Open both supported routes through the same native single-file picker. Keep the `.a78` and `.gb`/`.gbc` file extensions as picker conveniences only; the selected public profile and the bounded content reader decide support. Never expose a CGB player route. CGB-only content shows the unsupported error below.
- Preserve the existing `Open…`, File > `Open…`, and Command-O entry points and existing idle, opening, ready, error, and shutdown behavior. Canceling a replacement picker keeps the active session and frame. Selecting a replacement follows the existing ordered stop, drain, and resource-release lifecycle.
- Keep the game display as the window's primary visual anchor. The footer legend, status, and controls remain visually subordinate to the game raster, following the existing A78 hierarchy.
- Keep the current native title pattern, `libfuturo — Ready: <basename>`, for both profiles. The title uses only the basename; it never shows a private path or content bytes.
- Render each profile's actual output dimensions in the production game view. For DMG, use the profile's 160×144 output and map raw shade indices 0–3 to the app-owned DMG-inspired palette `#E0F8D0`, `#88C070`, `#346856`, `#081820`, in that light-to-dark order. These colors are host presentation choices; LibFuturo reports raw shade indices, not RGB values. Preserve the existing A78 320×242 output and approximate warm NTSC palette. Fit either raster with aspect-preserving nearest-neighbor scaling and letterbox unused space; never crop, stretch, or apply effects. Keep the empty viewport black.
- Keep one resizable window and the existing footer/control hierarchy. Retain the current A78 legend and show a compact profile-appropriate DMG legend: `Arrows Move · Z A · X B · Return Start · Shift Select`. Keep the full mapping available to assistive technology even when the footer wraps or is visually compressed. Let the game viewport preserve the active profile's aspect ratio as the window changes; keep the footer and all controls visible at the existing minimum window size.
- The DMG map is fixed: Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select. A78 keeps its existing Arrow/Z/X and W/A/S/D/F/G mapping, console Reset, and Game > Select. Do not add rebinding, controller configuration, or controller UI.
- Preserve Game > Pause/Resume, Reset, Select, Mute/Unmute, and Open behavior. Full-screen entry and exit use standard macOS window behavior. The same session, controls, audio state, and guest progress stay active through a full-screen transition.
- Mute changes only output gain, not guest advancement or generated audio. Keep its visible and accessible action, value, help, and footer status synchronized.
- Release held keys when the view/window/application loses focus and when the session closes or is replaced. Restore keyboard focus to the game view after an AppKit picker or error sheet closes.

## Spacing Scale

Use the native AppKit point-based spacing and existing host geometry. The game view adapts to the selected profile's aspect ratio; AppKit controls retain platform-owned metrics.

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4 pt | Base alignment increment |
| sm | 8 pt | Gaps between footer controls |
| md | 16 pt | Default element spacing |
| lg | 24 pt | Horizontal window margin around the display |
| xl | 32 pt | Reserved scale step; no new section gap |
| 2xl | 48 pt | Reserved scale step; no new section gap |
| 3xl | 64 pt | Reserved scale step; no new section gap |

Exceptions: preserve the existing measured 12 pt display-container inset and footer bottom inset, 28 pt native button height, 320×242 pt A78 logical viewport, and minimum content geometry that keeps the footer visible. DMG's source ratio is 160:144; it is fitted within the resizable viewport and is not forced into the A78 ratio.

## Typography

Use macOS semantic fonts and let AppKit resolve scaling, line height, and control metrics. Do not bundle a font or set fixed web-pixel sizes.

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Footer and keyboard legend | AppKit body/control text | Regular (system default) | AppKit default |
| Button and menu labels | AppKit standard control text | Regular (system default) | AppKit default |
| Window title | Native title-bar text | System title-bar weight | AppKit default |
| Error heading | Native `NSAlert` heading | System alert emphasis | AppKit default |

Use only the system regular and semibold emphasis levels, as already established by the A78 UI contract.

## Color

AppKit appearance and the user's macOS settings own the interface palette. Do not assign web color ratios or custom application chrome colors.

| Role | Value | Usage |
|------|-------|-------|
| Window surface | `NSColor.windowBackgroundColor` and native window appearance | Window and standard system surfaces |
| Secondary text and controls | AppKit semantic label and control colors | Legend, footer, menus, buttons, picker, and alert |
| Game viewport background | Black | Empty state and letterboxed raster area |
| A78 content pixels | Existing warm NTSC palette | A78 guest output only; continue to describe it as an emulator approximation |
| DMG content pixels | Host-owned DMG-inspired four-shade table: `#E0F8D0`, `#88C070`, `#346856`, `#081820` | Guest pixels only; map raw shade indices 0–3 in light-to-dark order; do not describe RGB values as SDK metadata |
| Accent | macOS system accent and focus colors | OS-provided focus, selected menu row, and active control indication only |
| Destructive | None | This phase adds no destructive UI action |

Accent reserved for native focus, selected menu rows, and active control indication only. Do not tint guest pixels or use the DMG palette for application chrome.

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | `Open…`; accessible action name `Open content`; File menu and Command-O invoke the same action |
| Empty state heading | `libfuturo — No content` |
| Empty state body | No extra visible body. Announce `No content is open.` and keep `Open…` available. |
| Opening state | Title `libfuturo — Opening`; announce `Opening content.`; disable Open actions until completion. |
| Ready state | `libfuturo — Ready: <basename>`; announce `Ready: <basename>` after presenting the first frame. |
| Unsupported CGB error | Heading `Content not supported`; body `This app supports the selected Atari 7800 and DMG profiles. CGB-only content is not supported.`; one `Dismiss Error` action, then return to a retryable state. |
| Other content or session error | Preserve the current generic AppKit copy: `Could not open content` and `The selected content could not be opened. Check that it is supported and try again.` Use `Dismiss Error`; do not show paths or low-level details. |
| Destructive confirmation | None. Open/close and full-screen do not delete persistent data; Phase 5 does not add save management. |

## Accessibility Contract

- Keep a descriptive display label for the active profile (`Atari 7800 display` or `DMG display`) and help that describes its raster dimensions and color behavior, including that DMG shades use the player's fixed host palette.
- Keep each profile's keyboard map available to assistive technology as well as in the visible footer legend. Include that A78 keyboard input remains available only when its A78 session is active.
- Keep the visible and accessible window title synchronized across No content, Opening, and Ready states. Announce state changes and error headings using the existing AppKit accessibility notification pattern.
- Keep `Open…` accessible action name `Open content`; expose the mute action as `Mute audio` / `Unmute audio`, value `On` / `Muted`, and help that gameplay and audio generation continue while output is muted.
- Use native AppKit picker, menus, window full-screen behavior, and error sheet. Keep all controls keyboard navigable with system focus indication and accessibility scaling.
- Keep focus on the game view after a picker or error sheet closes, and clear held input when the view, window, or app loses focus.
- Keep errors generic and free of content paths, file bytes, and core-internal details.

## UI Considerations

Applicable state considerations resolved: 8 covered, 0 backstop, 0 unresolved. Collection-only states such as partial and zero/one/many do not apply. The display is classified as media; the player controls and their static help are classified as interactive controls and static content.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| empty | Game display | ✅ covered | Show a black idle display, `libfuturo — No content`, `No content is open.`, and an available Open action. |
| loading | Game display | ✅ covered | Show and announce Opening, clear the stale raster on selected replacement, and keep the display black until the first frame. Picker cancellation retains the current session. |
| error | Game display | ✅ covered | Distinguish unsupported CGB-only content from other open failures; use the copy and retry path in the Copywriting Contract. |
| populated | Game display | ✅ covered | Present A78 at 320×242 and DMG at 160×144 with profile-correct literal colors, aspect-preserving nearest-neighbor scaling, and matching accessible help. |
| loading | Player controls and help | ✅ covered | Disable duplicate Open actions while content opens; keep unrelated controls and profile help in their established available states. |
| error | Player controls and help | ✅ covered | Present the native error sheet with a clear dismissal and a retryable Open action after dismissal. |
| overflow | Footer, keyboard help, and controls | ✅ covered | Preserve the game raster's aspect ratio and keep footer controls visible at minimum content geometry and in full-screen; allow the legend to wrap. |
| long-text | Window title and keyboard help | ✅ covered | Use only the content basename in the title; let the native title bar handle long names and allow the fixed legend to wrap without clipping controls. |

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | none | Not applicable — native AppKit only |
| Third-party registries | none | None declared or used |

## Checker Sign-Off

- [x] Dimension 1 Copywriting: PASS
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: PASS

**Approval:** approved 2026-11-20
