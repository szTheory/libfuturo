---
phase: "2"
slug: "real-browser-host"
status: approved
reviewed_at: "2026-11-10T00:07:26Z"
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
| [Phase 1 `01-VERIFICATION.md`](../01-muhtari-emscripten-package-and-consumer/01-VERIFICATION.md) and its [browser report](../../../../../build/browser-package/20261109T223611Z-73774/evidence/browser-report.json) | Evidence for the already-pinned Chrome for Testing Headless Shell 157.0.8103.50 route on Linux/amd64; this verifies the Phase 1 package consumer only, not this phase's host behavior. |
| Existing native host | `docs/native-macos-host.md` and `tests/installed-macos-host/LFInputState.m` establish the port-0 Arrow/Space mapping, focus-loss input clearing, 320×242 display, and palette notice. |

---

## Layout and Interaction Contract

Use a single `main` region with this document order so controls and session status appear before the playfield for keyboard and assistive-technology users:

1. Heading: **Atari 7800 session**.
2. A visibly labeled native `.a78` file input.
3. Text buttons for **Start session** (changes to **Resume session** while paused), **Pause session**, and **Stop session**. Keep this visible warning beside Stop whenever a session can be stopped: **Stopping discards in-memory battery changes for this session.**
4. A visible, concise session-status region that announces only meaningful state changes.
5. Persistent keyboard instructions: **Focus the playfield, then use Arrow keys to move and Space for Button 1.**
6. A focusable Canvas playfield with an accessible name, the instructions as its description, and fallback text for browsers without Canvas support.

Keep the content column at a maximum width of 640px with 16px page padding. At narrower widths, let controls wrap or stack, allow the page to scroll normally, and wrap status/error text. Do not create horizontal page overflow, truncate action labels, or crop the game image. The canvas backing bitmap remains 320×242; scale it proportionally to at most 640px CSS width with pixelated rendering.

The 320×242 playfield is the primary visual anchor and largest surface. Keep the heading, file input, session controls, and status compact and visually secondary above it; instructions remain directly associated with the focused playfield. This hierarchy makes the output easy to find without hiding the controls or status needed to operate it.

Keep browser-native input and button rendering. Every control has a visible label, a minimum 44px hit area, and an obvious keyboard focus outline using the system highlight color. Do not remove the browser outline. Use no icon-only controls, custom modal dialogs, decorative motion, or audio autoplay. Respect system high-contrast/forced-color settings and dark/light color preferences.

The status element is visible text and a polite accessible status region (`role="status"`, atomic updates). Update it on Ready, file validation, Running, Paused, audio interruption, Error, and Stopped only; never announce frames, sample counts, or other high-frequency changes. Keep failures actionable, and never depend on color alone to convey state.

### Session State Presentation

| State | Visible presentation and control availability |
|-------|-----------------------------------------------|
| Ready / empty | Show the empty-state copy below. File input enabled; Start, Pause, and Stop unavailable until content is accepted. |
| Checking file | Show `Checking file…`; temporarily disable file/session actions so reads and public calls stay serialized. Do not show progress animation for this short bounded operation. |
| Content accepted | Show `File ready. Select Start session.` Start enabled. Do not add a custom filename display. |
| Running | Show `Running.` Pause and Stop enabled. Input affects the game only while the playfield has focus. |
| Paused | Show `Paused. Select Resume session to continue.` Resume session and Stop session enabled; clear held input. |
| Hidden or audio suspended | Pause guest/audio scheduling, clear input, and discard queued audio. For a hidden page show `Session paused because this page was hidden. Return and select Resume session to continue.` For suspended audio show `Audio was interrupted. Select Resume session to restart audio and continue.` Never resume on `visibilitychange` or `pageshow`. |
| File rejected | Show the file validation/load error copy below and release the checking state. Reject empty or oversized files before reading/copying them; allow public `lf_load` to refuse malformed or unsupported under-limit content. Every rejected file leaves guest progress at zero and keeps the canvas blank. Keep the file input available for another selection; do not echo the selected filename or path. |
| Session runtime error | Show the session error copy below and release any checking state. Stop guest/audio scheduling and retain only the last fully validated frame; never present invalid or partial output. Keep Stop session available to end the current instance; do not automatically retry or resume after a runtime error. Once stopped, require the user to choose the A78 file again to start a new session. Do not echo the selected filename, path, or internal error details. |
| Stopped | Show `Session stopped. In-memory battery changes were discarded. Choose the A78 file again to start a new session.` Clear the active session and return focus to the file input so the next action is clear. |

After Start/Resume succeeds, move keyboard focus to the playfield so Arrow/Space input works immediately. When focus leaves the playfield, clear all held buttons. Also clear input on window blur, hidden visibility, pagehide, Pause session, and Stop session. Prevent default scrolling only for mapped keys while the playfield is focused; ignore repeated keydown transitions.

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
| Destructive warning | Light: `#8B1E1E` text on `#FCE8E6`; dark: `#FFB4AB` text on `#3B1010`; forced colors: `MarkText` on `Mark` | Apply only to the visible pre-action Stop warning, not the native button. Keep the warning text explicit; the color is supplemental. In forced colors, retain the system foreground/background pair and a visible `MarkText` border. Stop discards only session-only in-memory battery changes; do not imply saved data exists or is deleted. |

Accent reserved for: visible focus outlines on native controls and the focused playfield. Do not use it as a brand, for every interactive element, or as the only state signal. The small warning callout is a semantic exception to the 60/30/10 emphasis guide; Stop itself retains browser-native button colors and behavior.

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | `Start session`; change the same control label to `Resume session` while paused. |
| Pause action | `Pause session` |
| Stop action | `Stop session` |
| Empty state heading | `No game loaded` |
| Empty state body | `Choose a local .a78 file to begin. The host uses it for this session only; it does not upload or save the file or battery media.` |
| File validation/load error | `This A78 file could not be loaded. Choose a non-empty .a78 file within the 1,048,704-byte limit that the selected profile supports, then try again.` Never append the selected name or local path. |
| Session runtime error | `This session could not continue. Select Stop session to end it, then choose the A78 file again to start a new session. Stopping discards in-memory battery changes.` Do not expose internal error details or file information. |
| Hidden page interruption | `Session paused because this page was hidden. Return and select Resume session to continue.` |
| Audio interruption | `Audio was interrupted. Select Resume session to restart audio and continue.` |
| Stop warning beside control, before action | `Stopping discards in-memory battery changes for this session.` Keep this warning visible while Stop session is available; no confirmation dialog is used, and no persistent save exists or is affected. |
| Stop session behavior | No confirmation dialog. Show `Session stopped. In-memory battery changes were discarded. Choose the A78 file again to start a new session.` This ends the current guest instance and discards volatile session state; no persistent save exists or is affected. |

Use “Audio active” only to describe the browser audio graph, never to imply speaker audibility. Keep status copy concise, specific, and free of technical hashes, paths, byte contents, or internal errors.

## UI Considerations

Applicable state considerations: 13 explicit, 1 dismissed with reason, 0 backstop, 0 unresolved. The 14 applicable probe items are all resolved. Zero-one-many does not apply because the host has no list or collection.

| Category | Element | Status | Resolution / Reason |
|----------|---------|--------|---------------------|
| empty | file input | ✅ covered | With no file selected, show “No game loaded,” keep session actions unavailable, and leave the canvas blank. |
| loading | file input | ✅ covered | While file validation is in flight, show “Checking file…” and disable file/session actions; do not animate progress. |
| error | file input | ✅ covered | Reject zero-byte or oversized files before reads/copies; reject malformed or unsupported files without guest progress; show privacy-safe retry copy and allow a valid retry. |
| partial | file input | dismissed | The host has one native file input for one selected file; it has no multi-field form or partial-record state. |
| long-text | file input | ✅ covered | Long validation/status copy and labels wrap; do not truncate labels or echo the selected filename or path. |
| loading | session controls | ✅ covered | While checking a file, disable all file/session actions so browser reads and public calls remain serialized. |
| error | session controls | ✅ covered | On runtime session error, show dedicated recovery copy and keep Stop session enabled; do not auto-retry or resume, and require a new file after Stop. |
| long-text | session controls | ✅ covered | Start, Pause, and Stop labels remain fully visible at narrow widths; controls wrap or stack instead of clipping. |
| empty | playfield | ✅ covered | Before valid content is accepted, keep the 320×242 canvas blank. |
| loading | playfield | ✅ covered | During file validation, do not present a stale or partial frame as current output. |
| error | playfield | ✅ covered | File rejection keeps the canvas blank; runtime error stops scheduling and retains only the last fully validated frame; never present partial or invalid output. |
| populated | playfield | ✅ covered | Present validated 320×242 INDEX8 output in the profile sRGB palette on Canvas 2D, proportionally scaled with pixelation and no cropping. |
| overflow | status and instructions | ✅ covered | At narrow widths and with long status text, allow page scroll and wrap without horizontal overflow; scale the canvas proportionally without cropping. |
| long-text | status and instructions | ✅ covered | Instructions, status, and errors wrap; preserve full copy; never add the selected filename, path, or internal errors. |

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| none | none | not applicable; no shadcn or third-party registry is used |

## Checker Sign-Off

- [x] Dimension 1 Copywriting: PASS
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: N/A — Tool none; no design-system package to enumerate

**Approval:** approved 2026-11-10
