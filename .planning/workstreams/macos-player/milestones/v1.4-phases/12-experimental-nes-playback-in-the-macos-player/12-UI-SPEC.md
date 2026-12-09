---
phase: "12"
slug: "experimental-nes-playback-in-the-macos-player"
status: approved
reviewed_at: "2026-12-07T04:15:23Z"
shadcn_initialized: false
preset: none
created: "2026-12-06"
---

# Phase 12 — UI Design Contract

> Visual and interaction contract for the Experimental NES route in the existing native macOS player. Follow the approved [Phase 5 AppKit contract](../../milestones/v1.2-phases/05-a78-and-dmg-in-one-macos-player/05-UI-SPEC.md) and the locked [Phase 12 decisions](12-CONTEXT.md).

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none — native AppKit system controls |
| Preset | not applicable |
| Component library | Existing AppKit player views and controls; no third-party UI library |
| Icon library | none required |
| Font | macOS semantic system fonts; no bundled typeface |

Extend the shared one-window player in place. Keep its native single-file picker, `Open…` button, File > `Open…`, Command-O action, game-view hierarchy, native error sheet, system appearance, and profile-specific footer/help. Do not add a custom theme, web styling tokens, UI framework, decorative chrome, or dependency.

Use `.nes` as a picker convenience only; the bounded reader and exact `nesturbator-ntsc-v1` profile decide whether content is supported. Keep the Experimental NES route visibly distinct from formally supported profiles. Show this route label with the exact profile and package in the profile footer/help: `Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.20`. Keep the keyboard legend compact in the visible footer and complete in accessible help: arrows move, Z is A, X is B, Return is Start, and Shift is Select.

The game raster remains the window's primary visual anchor. Present the verified 256×240 RGB24 image without host palette remapping, cropping, stretching, or visual effects. Fit it with nearest-neighbor scaling, center it in the existing viewport, and leave unused space black. Keep status, route identity, and keyboard help subordinate to the raster. Preserve the existing resizable window, minimum geometry, and standard macOS full-screen behavior.

The NES keyboard map is fixed: Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select. Keep existing shared player controls and menu entry points in their established AppKit locations. Held input clears on focus loss, replacement, error, and close. The Open panel may be canceled without changing the current session; after a file is selected for replacement, clear the previous image, sound, and held input before attempting the new session.

The app's profile help must state that nominal 60/1-Hz pacing is host presentation timing and is not a core-reported cadence. State that NES battery RAM and snapshots are not persisted and game progress may be lost when the session closes. Keep the wording factual and identify the exact package/profile; do not imply broad or formal NES support. The app bundle contains the package's required license and notices, and no ROM content.

---

## Spacing Scale

Use native AppKit point-based spacing and the existing player geometry. The NES viewport preserves the source raster's 256:240 aspect ratio; AppKit controls retain platform-owned metrics.

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4 pt | Base alignment increment |
| sm | 8 pt | Compact gaps between footer items |
| md | 16 pt | Default element spacing |
| lg | 24 pt | Existing horizontal window margin around the display |
| xl | 32 pt | Reserved scale step; no new section gap |
| 2xl | 48 pt | Reserved scale step; no new section gap |
| 3xl | 64 pt | Reserved scale step; no new section gap |

Exceptions: retain the existing measured 12 pt display-container and footer-bottom insets, 28 pt native button height, and existing minimum window geometry that keeps the footer and controls visible. Raster pixels are display geometry, not spacing tokens.

---

## Typography

Use the same four semantic text roles as the native player contract. AppKit resolves point sizes, line height, and control metrics from the current macOS appearance and accessibility settings; do not set fixed web-pixel sizes or bundle a font. Use the existing regular and semibold emphasis levels only.

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Footer and keyboard legend | AppKit body/control text | Regular (system default) | AppKit default |
| Button and menu labels | AppKit standard control text | Regular (system default) | AppKit default |
| Window title | Native title-bar text | Regular (system title-bar style) | AppKit default |
| Error heading | Native `NSAlert` heading | Semibold (system alert emphasis) | AppKit default |

---

## Color

AppKit appearance and the user's macOS settings own the interface palette. Do not assign fixed 60/30/10 color ratios or custom application-chrome colors.

| Role | Value | Usage |
|------|-------|-------|
| Dominant surface | `NSColor.windowBackgroundColor` and native window appearance | Window and standard system surfaces |
| Secondary text and controls | AppKit semantic label and control colors | Footer, keyboard help, menus, buttons, picker, and alert |
| Game viewport background | Black | Empty viewport and letterboxed raster area |
| NES content pixels | Verified Nesturbator RGB24 output | Guest pixels only; present through the verified RGB24 path without host palette remapping |
| Accent | macOS system accent and focus colors | OS-provided focus, selected menu row, and active control indication only |
| Destructive | None | This phase adds no destructive UI action |

Accent reserved for: native focus rings, selected menu rows, and active control indication only. Never tint guest pixels with the system accent.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | `Open…`; accessible action name `Open content`; File menu and Command-O invoke the same action |
| Empty state heading | `libfuturo — No content` |
| Empty state body | No extra visible body. Announce `No content is open.` to assistive technology and keep `Open…` available, matching the existing Phase 5 contract. |
| Opening state | Title `libfuturo — Opening`; announce `Opening content.` Disable duplicate Open actions until completion. |
| Ready state | `libfuturo — Ready: <basename>`; announce readiness after the first frame is presented. The profile footer identifies `Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.20` and visibly maps arrows to movement, Z to A, X to B, Return to Start, and Shift to Select. |
| Malformed, truncated, or provider-refused cartridge | Heading `Could not open content`; body `The Experimental NES profile could not open this file. Check that it is a complete .nes cartridge and try again.` Use generic refusal copy because the public status does not distinguish every malformed or truncated image from an unsupported mapper. Action `Dismiss Error`. |
| Unreadable content | Heading `Could not open content`; body `The selected file could not be read by the player. Check file access and try again.` Action `Dismiss Error`. |
| Unsupported profile configuration | Heading `Content not supported`; body `The requested Experimental NES profile configuration is not supported. Check the selected file and try again.` Only use this classification when the public status is `LF_UNSUPPORTED`. Action `Dismiss Error`. |
| Oversized content | Heading `Content exceeds limit`; body `This file exceeds the Experimental NES 64 MiB content limit. Choose a smaller .nes file and try again.` Action `Dismiss Error`. |
| Provider limit exceeded | Heading `Content exceeds limit`; explain that the Experimental NES profile could not accept the file within its content limits and ask for a smaller `.nes` file. Action `Dismiss Error`. |
| Resource exhaustion | Heading `Could not open content`; body `The player could not allocate the resources needed to open this file. Close other apps and try again.` Action `Dismiss Error`. |
| Internal session failure | Heading `Could not start the session`; body `The selected content could not be started. Dismiss this message and choose Open… to try again.` Do not describe the cartridge as unsupported. Action `Dismiss Error`. |
| Destructive confirmation | None. Opening, replacing, closing, and full-screen transitions do not delete persistent data. |

Use the existing native AppKit error sheet. After dismissal, return to an idle retryable state with `Open…` available and no stale frame, sound, or held input. Error copy must not expose selected paths, ROM bytes, or core-internal details. Keep the title limited to the selected basename; never put a private path in the title or status.

---

## Accessibility Contract

- Keep a descriptive accessible display label, `Experimental NES display`, and help that identifies its 256×240 raster and RGB24 presentation.
- Keep the full keyboard map available to assistive technology as well as in the compact visible footer: Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select.
- Make the Experimental NES label, exact `nesturbator-ntsc-v1` profile, and Nesturbator v0.1.20 package discoverable in visible profile help and accessible help. Include the host-owned nominal 60/1-Hz presentation policy and the lack of persisted NES battery RAM or snapshots in profile help.
- Keep the visible and accessible window title synchronized for No content, Opening, and Ready states. Announce state changes and error headings through the existing AppKit accessibility notification pattern.
- Keep `Open…` accessible action name `Open content`; preserve keyboard navigation, native focus indication, and system accessibility scaling.
- Restore keyboard focus to the game view after the picker or error sheet closes. Clear held input when the view, window, or app loses focus and on replacement, error, or close.
- Keep errors free of content paths, file bytes, and core-internal details.

---

## UI Considerations

Automatic state-coverage probe: 16 applicable element/category combinations across 6 categories resolved explicitly; 0 unclassified and 0 unresolved. The game display is media; Open/menu actions are interactive controls and navigation; route and keyboard help are static content. Partial and zero/one/many collection states do not apply.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| empty | Game display | ✅ resolved — explicit | Show the black idle viewport, `libfuturo — No content`, and available `Open…`; announce `No content is open.` to assistive technology without adding visible empty-state copy. |
| loading | Game display, Open/menu actions, error retry | ✅ resolved — explicit | Announce Opening and disable duplicate Open actions. Canceling the picker preserves the active session. After a selected replacement, clear old display/audio/input before opening and keep the viewport black until its first frame. |
| error | Game display, Open/menu actions, error retry | ✅ resolved — explicit | Use the native error sheet and category-specific malformed, unsupported/profile-mismatch, or oversized copy above. Dismissal returns to idle with Open available and no stale output or held input. |
| populated | Game display | ✅ resolved — explicit | Present verified 256×240 RGB24 output through AppKit/CoreGraphics, preserve aspect ratio with nearest-neighbor scaling, keep letterboxing black, and retain the native audio path. |
| overflow | Open/menu actions, profile footer/help, window title, error retry | ✅ resolved — explicit | Keep native controls available, allow footer/help and error copy to wrap, and keep footer controls visible at minimum geometry and in full-screen. Preserve the raster as the primary visual anchor. |
| long-text | Open/menu actions, profile footer/help, window title, error retry | ✅ resolved — explicit | Show only the content basename in the title; allow AppKit title truncation and help/error wrapping without clipping controls. Never show a private path. |

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | none | Not applicable — native AppKit only |
| Third-party registries | none | None declared or used |

---

## Checker Sign-Off

- [x] Dimension 1 Copywriting: FLAG — preserve the established `Open…` visible label and accessible action name `Open content`.
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: FLAG — preserve the existing AppKit-owned interface palette; do not add fixed ratios.
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: PASS — no design-system package is used; Component Inventory is omitted per template.

**Approval:** approved

---
