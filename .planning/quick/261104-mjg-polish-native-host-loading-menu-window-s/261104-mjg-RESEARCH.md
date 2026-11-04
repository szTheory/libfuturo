# Quick 261104-mjg: Native Host Loading, Menu, Window, and Startup Feedback - Research

**Researched:** 2026-11-04
**Domain:** macOS AppKit host UI and session error presentation
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Task Boundary
Improve the LibFuturo-owned macOS AppKit host's content/loading feedback, Open action behavior, minimum usable window size, and playback-start error copy. This is a candidate-independent GSD Quick on a separate worktree; Phase 9 and the Nesturbator release gate remain parked.

### Locked Decisions
- Make the no-content state and active opening state visible and accessible.
- Retain the controller legend and give a useful ready/loaded state after the first current-generation frame is presented.
- Do not let stale load or presentation callbacks overwrite the state for a newer content generation.
- Keep the Open button and File > Open / Cmd+O availability consistent with the same state predicate.
- When opening, closing, or a modal action makes Open unavailable, the keyboard equivalent must not silently invoke a guarded no-op.
- Preserve native AppKit behavior and existing retry paths.
- Set a supported minimum content size based on the existing manually positioned display, footer and Open action, and verify the smallest supported size.
- Do not add a UI/layout dependency or redesign the host.
- Distinguish playback/scheduler startup failures from content read/load failures and retain a clear recovery path.
- Do not add mute, volume or other audio controls in this task.
- Add focused regression coverage and run the relevant local macOS host checks in this worktree.
- Keep all changes in the LibFuturo host/tests/docs. Do not edit Nesturbator, change the public API/ABI, run upstream CI, or alter Phase 9 evidence.
- Do not repeat the full canonical route unless the plan shows it is required to validate this UI slice.

### Specific Ideas
Use existing AppKit controls and the existing host smoke/test infrastructure. Keep the current palette and game presentation unchanged. Expose state accessibly without announcing per-frame changes.

No separate discretion or deferred-ideas sections are recorded in CONTEXT.md.
</user_constraints>

## Summary

Keep the footer controller legend intact. Use a concise visible state in the window title (no content, opening, then loaded filename after the first current-generation presentation) and post AppKit accessibility announcements only for those meaningful transitions and errors. This avoids replacing the legend or adding a UI dependency. `[ASSUMED]` The title is an acceptable visible status surface; retain the option to add a small status label if implementation review finds the title too subtle.

Use one `canOpenContent` predicate for the Open button and the app delegate's `NSMenuItemValidation` implementation; keep the action's existing guard as a defensive check. Set `contentMinSize` from the manually positioned view/footer requirements, not from the window frame. Route scheduler-start failure to playback-specific copy and preserve the existing open/retry path. No external package is needed.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Visible/accessibility state, Open menu and button, minimum window size | macOS host (AppKit) | — | The host owns window, controls, menu, and accessibility presentation. `[CITED: tests/installed-macos-host/main.m]` |
| Content loading and playback-start errors | Host session, presented by AppKit delegate | macOS host (AppKit) | `LFHostSession` produces distinct reader/load and scheduler error codes; the application delegate chooses user-facing recovery copy. `[VERIFIED: tests/installed-macos-host/LFHost.h:36-45; tests/installed-macos-host/LFHostSession.m:639-783]` |

## Project Constraints (from AGENTS.md)

- Keep changes in the LibFuturo-owned host/tests/docs; do not operate on Nesturbator or change Phase 9 evidence. Do not change the public API/ABI for this host-only work. `[VERIFIED: AGENTS.md; CONTEXT.md]`
- Keep core semantics independent of device/UI APIs; use AppKit only at the host boundary. Preserve the accepted in-process core model and avoid implying error handling provides crash isolation. `[VERIFIED: AGENTS.md]`
- Prefer a small dependency surface; copied helpers require provenance, license, tests, and an owner. Keep docs, declarations, examples, and tests aligned; avoid tracking private paths, credentials, or protected content. `[VERIFIED: AGENTS.md]`
- Reuse the current macOS host smoke infrastructure, run focused checks after implementation, and report their exact scope. Do not repeat the full canonical route without a demonstrated need. `[VERIFIED: .planning/WORKFLOW.md; CONTEXT.md]`

## Standard Stack

| Existing technology | Use |
|---|---|
| Objective-C and AppKit | Window, menu validation, controls, and accessibility announcements |
| QuartzCore | Existing first-frame presentation completion boundary |
| CTest / current installed macOS host harness | Focused host regression checks |

No package installation is needed. AppKit and QuartzCore are already imported by the host. `[VERIFIED: tests/installed-macos-host/main.m:7-10]`

## Architecture Patterns

### Shared Open eligibility

The existing button predicate is `_opening`, `_closeRequested`, `_openPanel == nil`, and `_errorAlert == nil`; the menu item targets the same delegate action but `updateOpenAction` currently updates only the button. `[VERIFIED: tests/installed-macos-host/main.m:959-963,1023-1032]`

Verbatim current predicate:

DATA_5f8a2c1d_START
```objc
- (void)updateOpenAction {
  if (_openButton != nil) {
    _openButton.enabled = !_opening && !_closeRequested && _openPanel == nil &&
                          _errorAlert == nil;
  }
}
```
DATA_5f8a2c1d_END

Implement `validateMenuItem:` on the existing target and return the shared predicate for Open. Apple's docs say the target implements this method to enable/disable a menu item; Apple also documents that a disabled item's keyboard equivalent is disabled. This is smaller than storing and synchronizing a second menu-enabled bit, and the existing action guard should remain for direct or stale dispatch. `[CITED: [NSMenuItemValidation.validateMenuItem(_:)](https://developer.apple.com/documentation/appkit/nsmenuitemvalidation/validatemenuitem%28_%3A%29); [NSMenuItem.isEnabled](https://developer.apple.com/documentation/appkit/nsmenuitem/isenabled)]`

### Lifecycle state and generation

Publish no-content/opening/loaded state on the main thread. Set ready only from the presentation completion path after the first frame of the active generation has passed the existing checks; do not use load completion as proof that a frame was actually presented. `LFHostView` rejects obsolete frame generations/sequences before calling its presentation handler, and the delegate checks `frame.generation == _activeGeneration`. `[VERIFIED: tests/installed-macos-host/main.m:157-185,968-983]`

Keep the controller legend unchanged and include only a content basename in a loaded title. Post `NSAccessibilityAnnouncementRequestedNotification` with its required localized announcement value (and optional priority) for state transitions/errors, never per-frame updates. `[CITED: [Apple AppKit announcementRequested](https://developer.apple.com/documentation/appkit/nsaccessibility-swift.struct/notification/announcementrequested)]`

### Minimum content size

Use `NSWindow.contentMinSize`: Apple defines it in content-view coordinates and says it constrains user resizing and content-size changes. `minSize` instead measures the frame including the title bar. `[CITED: [NSWindow.contentMinSize](https://developer.apple.com/documentation/appkit/nswindow/contentminsize); [NSWindow.minSize](https://developer.apple.com/documentation/appkit/nswindow/minsize)]`

Derive the minimum from the smallest intended useful display viewport plus existing margins, the footer's measured legend width, and the Open button/gap. Keep the manual view positions and verify the actual smallest content bounds for clipping and overlap. `[ASSUMED]` The context does not set a numerical minimum display scale; make it an implementation value derived from the existing layout and record the chosen size in the focused smoke assertion.

## Local Findings and Error Flow

The session enum distinguishes content errors from first-advance and scheduler failures. `[VERIFIED: tests/installed-macos-host/LFHost.h:39-44]`

DATA_6b4e0a91_START
```objc
  LFHostSessionErrorReader = 3,
  LFHostSessionErrorCreate = 4,
  LFHostSessionErrorLoad = 5,
  LFHostSessionErrorOutputAllocation = 6,
  LFHostSessionErrorAdvance = 7,
  LFHostSessionErrorScheduler = 8,
```
DATA_6b4e0a91_END

`startSteadyUpdatesWithCompletion:` reports `LFHostSessionErrorScheduler` with “The profile scheduler could not start.” The delegate then calls `showOpenError:`, whose current alert says “Could not open content” and asks the user to check support; that copy is wrong for a playback-start failure. `[VERIFIED: tests/installed-macos-host/LFHostSession.m:764-784; tests/installed-macos-host/main.m:989-1002,1492-1495]`

DATA_8c1d7e3a_START
```objc
  alert.messageText = @"Could not open content";
  alert.informativeText =
      @"The selected content could not be opened. Check that it is supported and try again.";
```
DATA_8c1d7e3a_END

Branch on the session error code: keep read/load copy and retry behavior for content failures; use “Playback could not start” (or equivalent) for advance/scheduler failures and point to Open as recovery. Keep the filename/path out of error text.

## Don't Hand-Roll

| Problem | Use |
|---|---|
| Menu command availability and keyboard equivalent behavior | AppKit menu-item validation plus one shared availability predicate |
| Accessible announcements | AppKit accessibility announcement notification |
| Minimum window content sizing | `NSWindow.contentMinSize` |

## Common Pitfalls

- Keeping only the button disabled leaves File > Open and Cmd+O on a separate state path; keep menu validation and the button on one predicate.
- A successful load does not prove a visible frame. Ready state belongs after the active generation's first presentation completion.
- Late load/presentation callbacks can overwrite a newer title or status; retain session identity checks and generation checks at each UI update.
- Setting `minSize` uses frame dimensions. Compute the bound in content-view coordinates and test at that content size.
- Reusing content-load copy for scheduler startup obscures recovery. Branch on `LFHostSessionErrorScheduler` / `LFHostSessionErrorAdvance`; the verbatim enum values above are the source of truth.

## Focused Validation Plan

The existing native checks include the production-view window smoke, open-panel/load-error retry flow, and close/lifecycle flow. `[VERIFIED: tests/installed-macos-host/CMakeLists.txt:325-329,355-373]`

DATA_3e7a1f92_START
```cmake
add_test(NAME native_window_smoke
add_test(NAME native_open_retry
add_test(NAME native_lifecycle
```
DATA_3e7a1f92_END

Extend the smallest relevant host smoke path or add one focused AppKit smoke assertion to cover: initial no-content and selected-file opening titles/announcements; button and menu validation agree through opening, modal, error, and closing states; Cmd+O does not open a second panel while unavailable; loaded title is published only after the first active-generation frame presents; scheduler failure shows playback-specific copy and still allows retry after dismissal; minimum content size preserves the display, legend, and Open action without overlap. Existing `native_open_retry` is the natural home for error/retry assertions; the current production-view smoke is the first-frame oracle. Do not rerun the full canonical route unless a specific regression needs its installed-consumer boundary.

## Environment Availability

| Dependency | Available | Version |
|---|---:|---|
| macOS / AppKit | Yes | macOS 26.6.2 |
| Xcode / Apple Clang | Yes | Xcode 26.6; Apple Clang 21 |
| CMake | Yes | 4.4.3 |

These are version probes only; no tests were run during research. `[VERIFIED: sw_vers; xcodebuild -version; clang --version; cmake --version]`

## Security Domain

OWASP ASVS 5.0.0 is a standard for web applications and services, so this native AppKit slice should not claim ASVS qualification. No authentication, web session, role-based access, or new cryptography surface is introduced. Preserve the existing bounded content reader and native picker boundary; keep error/status messages free of full user paths. `[CITED: [OWASP ASVS](https://asvs.owasp.org/)]`

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | Window title plus lifecycle announcements is sufficient status UI while the controller legend remains visible. | Summary | If not sufficiently discoverable, a small separate status label may be needed. |
| A2 | The numeric minimum display scale can be derived during implementation from the current manual layout. | Minimum content size | Too small clips useful presentation; too large unnecessarily constrains the window. |

## Resolved Planning Choice

The supported minimum display viewport is 320 by 242 points. Derive the content width from the larger of the display plus 24 points of horizontal margins and the actual controller legend's measured fitting width plus the existing 132-point footer allowance; set content height to 302 points (242 display plus 60 points for the existing vertical layout). The attached-window smoke will force a request below that content minimum and verify the resulting display, legend, Open button, and non-overlap geometry. This is a layout-derived usability bound, not a broader display-scale or platform claim.

No user decision remains open for this task.

## Sources

- [Apple: NSMenuItemValidation.validateMenuItem(_:)](https://developer.apple.com/documentation/appkit/nsmenuitemvalidation/validatemenuitem%28_%3A%29) — target-based item validation.
- [Apple: NSMenuItem.isEnabled](https://developer.apple.com/documentation/appkit/nsmenuitem/isenabled) — disabled state and keyboard equivalent behavior.
- [Apple: NSWindow.contentMinSize](https://developer.apple.com/documentation/appkit/nswindow/contentminsize) — content-area sizing constraint.
- [Apple: NSAccessibility announcementRequested](https://developer.apple.com/documentation/appkit/nsaccessibility-swift.struct/notification/announcementrequested) — announcement payload and optional priority.
- [OWASP ASVS](https://asvs.owasp.org/) — current standard scope and stable release information.
- Project sources: `tests/installed-macos-host/main.m`, `LFHost.h`, `LFHostSession.m`, and `CMakeLists.txt`; `.planning/WORKFLOW.md`, `AGENTS.md`, and the quick-task `CONTEXT.md`.

**Confidence breakdown:** AppKit API behavior: MEDIUM (official Apple docs via web search; Context7 and `ctx7` CLI were unavailable); local host flow: HIGH (source read this session); exact minimum size: LOW until the UI size is selected and smoke-verified.

**Research date:** 2026-11-04
**Valid until:** 2026-12-04 for stable AppKit API guidance; recheck if the target macOS baseline changes.

## Runtime sizing evidence (2026-11-04)

The focused macOS run contradicted the documented direct-sizing behavior for `contentMinSize`: on the visible production window (pointer `0x8d9aa4280`, window number `289335`), the property was `408 × 302` content points and `minSize` was `408 × 334` frame points. Calling `setContentSize:` with `328 × 222` changed that same attached window's frame to `328 × 254` and content bounds to `328 × 222`. A separate plain titled `NSWindow` probe showed the same direct setter bypass (`680 × 540` before, `328 × 222` after, stored content minimum still `408 × 302`). See `task2-minimum-diagnostic.log` and `plain-window-probe.txt`.

The production delegate now also implements `windowWillResize:toSize:` and clamps proposed frame geometry against the `contentMinSize`-derived frame bound. The focused harness invokes this callback on the visible attached production window, applies the returned frame, and confirms `408 × 302` content, a `320 × 242` display, full `276`-point legend, and separated Open button. This proves the callback geometry and actual attached layout; it does not claim a pointer-driven drag was performed. Runtime and Apple-documented direct `setContentSize:` behavior remain inconsistent, so retain the regression probe when changing the target macOS baseline.
