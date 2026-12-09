# Phase 15: Local Player Diagnostics - Context

**Gathered:** 2026-12-09
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver an opt-in, bounded, local diagnostics session in the installed macOS player: visible start/stop controls that are off by default, a versioned local bundle with a readable summary, events, identity, failure details, and selected frames, incremental sidecar evidence after an abnormal exit, and redacted output that stays local until the user chooses to share it. Reuse the Phase 13/14 replay evidence and timing/frame correlations; do not add screen capture, upload, a network listener, or a background recorder.

</domain>

<decisions>
## Implementation Decisions

### Control surface
- Start/Stop items in the existing Game menu, with capture state shown in the footer status line.
- The control is off by default; ordinary playback never records.

### Bundle location and inspection
- Save the bundle under the app's own support folder (`~/Library/Application Support/libfuturo/diagnostics/<timestamp>/`) and reveal it in Finder when the session ends.
- The user inspects the files directly in Finder: `summary.txt`, versioned events, identity, and selected frames. No in-app viewer.

### Capture format and bounds
- Reuse the Phase 14 event/frame record shape and bounds (`events.json`), and add a diagnostics-session manifest with its own schema version. The literal Phase 14 report-schema-2 validator is scoped to generated replay scenarios (fixed scenario, release, consumer boundary, final advance) and cannot validate an arbitrary user session; reusing it would force fabricated evidence. — **Reversibility:** costly — the bundle format is persisted evidence a later tool or support flow may read.
- Reuse the established bounds (duration, event count, frame pairs, image size, report/bundle size) and stop automatically at any limit.
- Select at most 3 frame pairs per session (target: first frame, ~5 s, ~10 s; capped by the frame/size limits).
- Keep the bundle under `~/Library/Application Support/libfuturo/diagnostics/`, deliberately separate from the battery-save root `org.libfuturo.player` so diagnostics are not mixed with save state.
- Use the existing CMake git revision for a short build hash, with an `unknown` fallback when unavailable.

### Incremental evidence and abnormal exit
- Append events to a bounded sidecar as the session runs; finalize into the bundle on a clean stop. — **Reversibility:** costly — recovery tooling depends on the on-disk shape.
- On abnormal exit, leave the already-written sidecar readable and clearly marked incomplete; recovery is local and best effort, not a crash-dump service.

### Privacy and redaction
- Exclude ROM/save bytes, raw content paths and filenames, credentials, and unrelated machine identifiers. Identify user-selected content generically with a digest.
- Keep the bundle local; no upload, network listener, or automatic sharing. Offer only a user-directed reveal/share step.

### Automated verification
- Extend the native host test route to exercise a user-selected test file and inspect successful, failed, and interrupted output; assert opt-in, local output, cleanup, no screen-recording prompt, no network listener, and no background capture after the session ends.

### Decided autonomously
- [Capture format] Q: "Which evidence format should diagnostics reuse?" → Selected: "Phase 14 event/frame record shape and bounds, plus a diagnostics manifest schema" — the replay validator is scenario-specific; reused records avoid a second event/frame format.
- [Bounds] Q: "New limits or reuse the replay limits?" → Selected: "Reuse the Phase 14 duration/event/frame/size caps" — local constants, cheap to change.
- [Identity] Q: "How to identify user content?" → Selected: "Generic label plus SHA-256 digest; no path or filename" — reversible metadata detail.
- [Menu wiring] Q: "How to expose start/stop?" → Selected: "Game menu items toggling with the footer status line" — reversible UI wiring.
- [Tests] Q: "Where to add the controls?" → Selected: "Extend the installed-macos-host CTest suite" — reversible test wiring.

### Claude's Discretion
- Exact footer status wording, indicator styling, and the bundle directory name/timestamp format.
- The precise diagnostics event names/envelope fields, provided the bundle remains versioned and redacted.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/macos-host/LFHostApplication.m`: File/View/Game/Help menus, footer `_statusLabel`, `_muteButton`, `_openButton`, content feedback, and the Phase 14 replay event emitter.
- `tests/installed-macos-host/replay_evidence.py`: versioned event/frame validation, report schema 2, bounded publication, and failure-bundle retention.
- `scripts/check-macos-player.sh`: canonical experimental NES build/replay route and focused native tests.
- `tests/installed-macos-host/`: native AppKit tests, supervisors, and evidence oracles.

### Established Patterns
- Menu actions marked with `NSMenuItem` and validated in test mode; in-window controls in the footer.
- Bounded, fail-closed evidence writers with private directories and atomic publication.
- Native tests run outside filesystem isolation for LaunchServices/AppKit behavior.

### Integration Points
- `LFHostApplication.m` menu/footer construction and the Phase 14 replay observer.
- `replay_evidence.py` report writer and the host test CMake registration.
- `scripts/check-macos-player.sh` and the installed-host CTest suite.

</code_context>

<specifics>
## Specific Ideas

- Keep the player spartan: one menu toggle and one status line, no dashboard.
- Reuse the replay timing/frame correlations rather than inventing a second event model.

</specifics>

<deferred>
## Deferred Ideas

- ScreenCaptureKit/system screen recording — deferred; app-owned output is the default.
- Encoded video clips — deferred unless a specific reproduced issue needs them.
- Upload/sharing service — out of scope; user-directed local sharing only.
- In-app bundle browser — deferred; Finder is sufficient for now.

</deferred>
