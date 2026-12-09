# Phase 15: Local Player Diagnostics - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-09
**Phase:** 15-local-player-diagnostics
**Areas discussed:** Control surface, Bundle location, Bundle inspection

---

## Control surface

| Option | Description | Selected |
|--------|-------------|----------|
| Game menu + footer status | Start/Stop in the existing Game menu; capture state in the footer status line. Minimal new UI. | ✓ |
| Footer button + status | Visible toggle button next to Mute/Open, with the status line. One-click, larger footer. | |
| Menu and footer button | Both a Game-menu item and a footer button, with the status line. Most discoverable, largest surface. | |

**User's choice:** Game menu + footer status
**Notes:** Consistent with the spartan reference-player direction.

---

## Bundle location

| Option | Description | Selected |
|--------|-------------|----------|
| App folder + reveal | Save under the app's support folder and reveal in Finder when finished. No save panel. | ✓ |
| Save panel per session | Ask for a destination folder per session. Explicit, adds a modal step. | |
| App folder + in-app list | Save under the app folder and browse past bundles inside the app. More UI. | |

**User's choice:** "follow ur recs for all of these plz" → app-owned support folder with Reveal in Finder.
**Notes:** Default path: `~/Library/Application Support/libfuturo/diagnostics/<timestamp>/`.

---

## Bundle inspection

| Option | Description | Selected |
|--------|-------------|----------|
| Finder folder | Open the bundle folder so the user can read summary.txt, events, and frames directly. | ✓ |
| In-app summary sheet | Show summary and capture facts in an in-app sheet with a Reveal button. | |
| Path notice only | Write files and show their path; the user opens them manually. | |

**User's choice:** "follow ur recs" → Finder-based inspection, no in-app viewer.
**Notes:** Keeps the player spartan; the readable summary is the inspection surface.

---

## Decided autonomously

[auto] [Capture format] — Q: "Which evidence format should diagnostics reuse?" → Selected: "Phase 14 versioned events/frames, report schema 2, plus a session manifest" (reversible technical — cheap to undo before any bundle is published)
[auto] [Bounds] — Q: "New limits or reuse the replay limits?" → Selected: "Reuse the Phase 14 duration/event/frame/size caps" (reversible technical — local constants)
[auto] [Identity] — Q: "How to identify user content?" → Selected: "Generic label plus SHA-256 digest; no path or filename" (reversible technical — metadata detail)
[auto] [Menu wiring] — Q: "How to expose start/stop?" → Selected: "Game menu items toggling with the footer status line" (reversible technical — UI wiring)
[auto] [Tests] — Q: "Where to add the controls?" → Selected: "Extend the installed-macos-host CTest suite" (reversible technical — test wiring)

## Claude's Discretion

- Footer status wording, indicator styling, and bundle directory naming.
- Diagnostics event names and envelope fields, provided the bundle stays versioned and redacted.

## Deferred Ideas

- ScreenCaptureKit/system screen recording.
- Encoded video clips.
- Upload/sharing service.
- In-app bundle browser.
