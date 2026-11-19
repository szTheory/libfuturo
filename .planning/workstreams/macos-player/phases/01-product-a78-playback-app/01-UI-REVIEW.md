# Phase 01 — UI Review

**Audited:** 2026-11-16
**Baseline:** [01-UI-SPEC.md](./01-UI-SPEC.md)
**Screenshots:** Not captured. This is a native AppKit app; no product web UI was available. The reachable localhost:8080 service is Docker-mapped and was not used.
**Interaction captures:** off (`workflow.ui_interaction_capture` is false)

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 4/4 | The updated Phase 1 UI spec, app legend, accessibility help, and user guide agree on the current controls. |
| 2. Visuals | 3/4 | Source and geometry checks establish a large game viewport and a separate footer, but this audit did not inspect a live screenshot. |
| 3. Color | 4/4 | The host uses the native AppKit appearance and a black game viewport; game pixels are kept separate from app branding. |
| 4. Typography | 4/4 | Labels, buttons, menus, and title use standard AppKit/system typography without fixed custom font styling. |
| 5. Spacing | 4/4 | Measured insets, button spacing, display margins, and minimum geometry follow the UI contract. |
| 6. Experience Design | 4/4 | Picker, loading/error recovery, mute, reset, and normal Quit paths are explicit and accessible. |

**Overall: 23/24**

---

## Top 3 Priority Fixes

1. **Define Pause and Select behavior in follow-up planning** — The current player exposes Reset but not console Pause or Select. These were not Phase 1 requirements; give them explicit controls and menu behavior before implementation.
2. **Decide which preferences belong in a real Settings view** — No Settings window is in this Phase 1 contract. Define useful control, audio, and display preferences before adding a menu item.
3. **Plan gamepad discovery and remapping** — Physical controllers were not part of Phase 1. Decide how compatible pads are detected and how their controls are explained before adding the feature.

These follow-up items do not block the Phase 1 playback contract.

---

## Detailed Findings

### Pillar 1: Copywriting (4/4)

- The updated UI spec, current visible legend, accessible help, and user guide all agree on Z/X, the Space alias, both fire buttons on each port, Reset, and typed-letter precedence ([01-UI-SPEC.md:35](./01-UI-SPEC.md); [LFHostApplication.m:1177-1181](../../../../../../src/macos-host/LFHostApplication.m); [native-macos-host.md:67-91](../../../../../../docs/native-macos-host.md)).
- Action labels are specific: `Open…`, `Mute`/`Unmute`, `Game > Reset`, and `Quit LibFuturo`. The accessible help explains keyboard-layout precedence and the approximate palette.

### Pillar 2: Visuals (3/4)

- The initial window is 680 × 540 points. The game view receives the main area; the status/controls row sits below it ([LFHostApplication.m:1140-1227](../../../../../../src/macos-host/LFHostApplication.m)).
- The game layer is black when idle and uses nearest-neighbor filtering for the guest raster ([LFHostApplication.m:110-120](../../../../../../src/macos-host/LFHostApplication.m)). Prior phase evidence checks literal production-view pixels, scaling, and geometry, and the minimum-window check rejects overlap or clipped controls ([01-03-SUMMARY.md](./01-03-SUMMARY.md)).
- **Evidence limit:** No screenshot was captured in this audit, so the actual visual balance and live rendering were not re-scored by eye. The local 8080 listener belongs to Docker and is unrelated to this native AppKit UI.

### Pillar 3: Color (4/4)

- The idle viewport uses `NSColor.blackColor`; the rest of the interface relies on standard AppKit controls and the system window appearance ([LFHostApplication.m:107-119](../../../../../../src/macos-host/LFHostApplication.m)).
- The guest raster is rendered in its own layer and its warm palette is consistently described as an emulator approximation, not calibrated hardware output ([LFHostApplication.m:1219-1221](../../../../../../src/macos-host/LFHostApplication.m); [native-macos-host.md:101-106](../../../../../../docs/native-macos-host.md)). No custom application accent palette or decorative color treatment was found.

### Pillar 4: Typography (4/4)

- The status uses `NSTextField labelWithString`; buttons, menus, alerts, and the title bar use native AppKit controls. No custom font family, fixed pixel size, or bundled typeface is introduced ([LFHostApplication.m:1140-1189](../../../../../../src/macos-host/LFHostApplication.m); [01-UI-SPEC.md:20-27](./01-UI-SPEC.md)).
- The long control explanation is in accessibility help, not forced into the visible footer, which keeps the visual status row compact.

### Pillar 5: Spacing (4/4)

- The footer uses a 16-point leading inset and 12-point bottom inset; Mute and Open have an 8-point gap; the game view has a 12-point horizontal inset; buttons are 28 points high; the minimum content height is 302 points ([LFHostApplication.m:1192-1227](../../../../../../src/macos-host/LFHostApplication.m); [01-UI-SPEC.md:44-58](./01-UI-SPEC.md)).
- The minimum-geometry check verifies the display, footer, and buttons remain within bounds without overlap ([LFHostApplication.m:1592-1684](../../../../../../src/macos-host/LFHostApplication.m)). The chosen measurements match the contract’s native AppKit exceptions and scale.

### Pillar 6: Experience Design (4/4)

- The app starts with the native picker, exposes the same Open action through the button and File menu, disables opening during guarded states, and returns failures to a retryable state. The plan’s tests exercise initial and replacement cancellation, generic errors, and stale completion handling ([01-01-PLAN.md](./01-01-PLAN.md); [01-03-PLAN.md](./01-03-PLAN.md)).
- Mute remains available before and during playback, and its title, accessible label/value/help, and footer agree ([LFHostApplication.m:1038-1056](../../../../../../src/macos-host/LFHostApplication.m)). The app includes Game > Reset (⌘R) and Quit LibFuturo (⌘Q) ([LFHostApplication.m:1247-1287](../../../../../../src/macos-host/LFHostApplication.m)).
- Phase 1 does not include Pause, Select, controller configuration, or a Settings window. These are reasonable follow-up outcomes from the maintainer’s later player feedback, not unmet Phase 1 acceptance criteria.

---

## Files Audited

- `.planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-UI-SPEC.md`
- `.planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-CONTEXT.md`
- `.planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-01-PLAN.md` through `01-03-PLAN.md`
- `.planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-01-SUMMARY.md` through `01-03-SUMMARY.md`
- `src/macos-host/LFHostApplication.m`
- `src/macos-host/LFInputState.m`
- `src/macos-host/LFHost.h`
- `src/macos-host/LFHostSession.m`
- `docs/native-macos-host.md`
- `tests/installed-macos-host/CMakeLists.txt`
- Existing Phase 1 build and CTest evidence

Registry audit: no shadcn initialization or third-party UI registry is present.
