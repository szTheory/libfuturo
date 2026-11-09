---
phase: "2"
slug: "real-browser-host"
status: draft
shadcn_initialized: false
preset: none
created: "2026-11-09"
---

# Phase 2 — UI Design Contract

> Visual and interaction contract for the one-session browser host. Keep the interface a compact utility page with native browser controls and no product branding.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none — plain HTML, CSS, and JavaScript |
| Preset | not applicable |
| Component library | none; use native HTML controls and semantic elements |
| Icon library | none; controls use visible text labels |
| Font | system UI sans-serif stack; keep native control fonts |

No design-system package, framework, or component library exists in the project. The Phase 1 `tests/web-consumer/consumer.html` is a minimal test runner, not a production visual system. Use `docs/native-macos-host.md` for the established input and display behavior, not as a browser styling reference. No brand palette, logo, imagery, or marketing copy was selected.

## Phase Scope and Accepted Boundaries

This host supports one bounded, local Atari 7800 battery-diagnostic session through the installed public LibFuturo consumer in the exact Chrome for Testing Headless Shell 157.0.8103.50 route established in Phase 1. Keep the JavaScript page responsible for browser APIs and UI; keep public records, bounded buffers, and serialized `lf_*` calls behind the small C bridge.

- Use Muhtari v0.11.1 at `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, ABI 1, behavior revision 6, profile `muhtari-ntsc-v2`, and explicit configuration `muhtari-ntsc-battery-diagnostic` with its generated fixture and frozen independent oracle.
- Accept one user-selected local `.a78` file. `accept=".a78"` is only a picker hint. Reject zero-byte files and files larger than 1,048,704 bytes before reading or copying their contents into Wasm memory; reject malformed or unsupported content without guest progress and allow a valid retry.
- The file and its private name/path stay local. Do not upload or persist content, or put file bytes, filenames, paths, or content-derived hashes in URLs, browser storage, console output, or evidence. Do not repeat the selected name in custom status or errors. Battery media is session-only and is not saved.
- Only the selected profile's port 0 controls are available: Arrow keys for directions and Space for Button 1. Do not add other ports, gamepads, touch controls, or browser targets.
- Use one serialized main-thread controller. Advance at the profile cadence of `656711 / 39375000` seconds per steady frame, at most one bounded frame per due animation-frame callback; discard overdue presentation deadlines instead of catching up.
- Present the 320×242 INDEX8 output through Canvas 2D using the profile palette converted to reusable sRGB `ImageData`. Preserve nearest-neighbor scaling and validate output metadata before presentation. If reusing the native host palette, preserve the source and license notices recorded in `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md`; the palette is not calibrated hardware output.
- Create or resume Web Audio only within a trusted Start/Resume action. Route exact 48 kHz mono PCM through a bounded queue of at most four frames (3,204 samples). On interruption or hidden/pagehide lifecycle, stop scheduling, clear input, and discard stale queued audio. This proves browser graph activity only, not physical-speaker output.
- Stop invalidates the session, cancels scheduled work, releases audio resources, and calls `lf_destroy` once; a stale callback after Stop makes no later public call.

This phase does not qualify another browser, operating system, game/core, hardware audio, broad WebAssembly support, stable ABI, or a software release. Host accessibility coverage is limited to labeled controls, visible focus, keyboard instructions, and status reporting. It does not provide a text equivalent for emulated game content and makes no claim of full game-content accessibility or WCAG conformance.

### Upstream Decisions Used

| Source | Contract carried into this spec |
|--------|----------------------------------|
| `02-CONTEXT.md` | Settled page structure, privacy, focused keyboard map, rational frame pacing, Canvas 2D, explicit audio activation, lifecycle, Stop behavior, and exact browser test route. |
| Browser-host `ROADMAP.md` and `REQUIREMENTS.md` | HOST-01 through HOST-05 define the one-session user outcome and the browser support boundary. |
| Phase 1 browser-host `01-RESEARCH.md` and `research/v1.9-browser/SUMMARY.md` | Plain HTML/JavaScript, small C bridge, pinned Chrome/CDP path, installed public consumer, and no shipped UI/test framework. |
| Existing native host | `docs/native-macos-host.md` and `tests/installed-macos-host/LFInputState.m` establish the port-0 Arrow/Space mapping, focus-loss input clearing, 320×242 display, and palette notice. |

---

## Layout and Interaction Contract

Use a single `main` region with this document order so controls and session status appear before the playfield for keyboard and assistive-technology users:

1. Heading: **Atari 7800 session**.
2. A visibly labeled native `.a78` file input.
3. Text buttons for **Start session** (changes to **Resume** while paused), **Pause**, and **Stop**.
4. A visible, concise session-status region that announces only meaningful state changes.
5. Persistent keyboard instructions: **Focus the playfield, then use Arrow keys to move and Space for Button 1.**
6. A focusable Canvas playfield with an accessible name, the instructions as its description, and fallback text for browsers without Canvas support.

Keep the content column at a maximum width of 640px with 16px page padding. At narrower widths, let controls wrap or stack, allow the page to scroll normally, and wrap status/error text. Do not create horizontal page overflow, truncate action labels, or crop the game image. The canvas backing bitmap remains 320×242; scale it proportionally to at most 640px CSS width with pixelated rendering.

Keep browser-native input and button rendering. Every control has a visible label, a minimum 44px hit area, and an obvious keyboard focus outline using the system highlight color. Do not remove the browser outline. Use no icon-only controls, custom modal dialogs, decorative motion, or audio autoplay. Respect system high-contrast/forced-color settings and dark/light color preferences.

The status element is visible text and a polite accessible status region (`role="status"`, atomic updates). Update it on Ready, file validation, Running, Paused, audio interruption, Error, and Stopped only; never announce frames, sample counts, or other high-frequency changes. Keep failures actionable, and never depend on color alone to convey state.

### Session State Presentation

| State | Visible presentation and control availability |
|-------|-----------------------------------------------|
| Ready / empty | Show the empty-state copy below. File input enabled; Start, Pause, and Stop unavailable until content is accepted. |
| Checking file | Show `Checking file…`; temporarily disable file/session actions so reads and public calls stay serialized. Do not show progress animation for this short bounded operation. |
| Content accepted | Show `File ready. Select Start session.` Start enabled. Do not add a custom filename display. |
| Running | Show `Running.` Pause and Stop enabled. Input affects the game only while the playfield has focus. |
| Paused | Show `Paused. Select Resume to continue.` Resume and Stop enabled; clear held input. |
| Hidden or audio suspended | Pause guest/audio scheduling, clear input, and discard queued audio. Show the reason and require an explicit Resume after return; never resume on `visibilitychange` or `pageshow`. |
| File or session error | Show the error copy below, keep guest progress at zero for rejected files, release the loading state, and permit a valid retry. Do not echo filename/path. |
| Stopped | Show `Stopped. Choose a local A78 file to start again.` Clear the active session and return focus to the file input so the next action is clear. |

After Start/Resume succeeds, move keyboard focus to the playfield so Arrow/Space input works immediately. When focus leaves the playfield, clear all held buttons. Also clear input on window blur, hidden visibility, pagehide, Pause, and Stop. Prevent default scrolling only for mapped keys while the playfield is focused; ignore repeated keydown transitions.

---

## Spacing Scale

Declared values (multiples of 4):

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4px | Small inline label/control gaps |
| sm | 8px | Compact control-group gaps and button padding |
| md | 16px | Default element spacing and page padding |
| lg | 24px | Separation between control/status/playfield sections |
| xl | 32px | Larger breaks within the page when needed |
| 2xl | 48px | Major section separation (not expected in the one-page host) |
| 3xl | 64px | Page-level separation (not expected in the one-page host) |

Exceptions: none. The 44px interactive hit area is a control size, not a spacing token.

## Typography

Use exactly three sizes and two weights. Keep text at the system UI font; do not add a downloaded font.

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Label | 14px | Regular (400) | 1.5 |
| Body/status/instructions | 16px | Regular (400) | 1.5 |
| Page heading | 24px | Semibold (600) | 1.2 |

## Color

Use system colors to keep the unbranded utility page readable in light/dark and forced-color modes. The 60/30/10 split describes visual emphasis, not a literal pixel-count requirement; native controls retain their system appearance.

| Role | Value | Usage |
|------|-------|-------|
| Dominant (60%) | `Canvas` (typically `#FFFFFF` in light mode) | Page background and main surface |
| Secondary (30%) | `ButtonFace` (typically light system gray) | Quiet control grouping and status surface |
| Accent (10%) | `Highlight` / system highlight | Keyboard focus outline and focused playfield only |
| Destructive | not used | No persisted user data is deleted; Stop uses a standard text button |

Accent reserved for: visible focus outlines on native controls and the focused playfield. Do not use it as a brand, for every interactive element, or as the only state signal. Do not introduce a destructive color for Stop.

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | `Start session`; change the same control label to `Resume` while paused. |
| Empty state heading | `No game loaded` |
| Empty state body | `Choose a local .a78 file to begin. The host uses it for this session only; it does not upload or save the file or battery media.` |
| Error state | `Could not load this A78 file. Choose a non-empty file within the 1,048,704-byte limit that the selected profile supports, then try again.` Never append the selected name or local path. |
| Destructive confirmation | `Stop`: no confirmation. Show `Stopped. Choose a local A78 file to start again.` Stop ends the session and discards in-memory game state; no persistent save is affected. |

Use “Audio active” only to describe the browser audio graph, never to imply speaker audibility. Keep status copy concise, specific, and free of technical hashes, paths, byte contents, or internal errors.

## UI Considerations

Applicable state considerations resolved: 6 covered, 0 backstop, 0 unresolved; list and collection states do not apply.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| empty | file input, canvas media | ✅ covered | Before content is accepted, show the documented “No game loaded” copy; keep the canvas blank until validated output is ready. |
| loading | file validation, canvas media | ✅ covered | Show “Checking file…” while bounded validation is in flight; present no stale or partial frame as current output. |
| error | file input, session status, canvas media | ✅ covered | Show the documented error and retry path without a filename; rejected content causes zero guest progress. |
| populated | canvas media | ✅ covered | Present the exact checked 320×242 profile frame through Canvas 2D with proportional pixelated scaling. |
| overflow | instructions, status, error text, canvas | ✅ covered | Wrap all text, allow natural page scrolling, and scale the canvas to available width without horizontal overflow or cropping. |
| long-text | labels, status, error text, instructions | ✅ covered | Keep action labels intact; wrap text. Do not echo the selected filename or path in custom UI text. |
| partial | file form | dismissed | The UI has one file input and no multi-field form or partial record display; validation is a checking, ready, or error state. |
| zero-one-many | collections | dismissed | The host has no item list or collection. |

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| none | none | not applicable; no shadcn or third-party registry is used |

## Checker Sign-Off

- [ ] Dimension 1 Copywriting: PASS
- [ ] Dimension 2 Visuals: PASS
- [ ] Dimension 3 Color: PASS
- [ ] Dimension 4 Typography: PASS
- [ ] Dimension 5 Spacing: PASS
- [ ] Dimension 6 Registry Safety: PASS
- [ ] Dimension 7 Inventory Provenance: N/A — Tool none; no design-system package to enumerate

**Approval:** pending
